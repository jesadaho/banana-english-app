import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../config/runtime_keys.dart';
import 'gemini_tts_voices.dart';
import 'tts_style_prompt.dart';

/// Talks to Gemini TTS directly from the client (bypassing the BE proxy) and
/// yields raw PCM chunks so the playback layer can apply its own jitter buffer.
///
/// Audio is 16-bit little-endian mono PCM at [pcmSampleRate].
///
/// Transport:
/// - Gemini 3.1 TTS → Interactions API with `stream: true` (preferred)
/// - Other TTS models (2.5 / lite / pro) → `generateContent` with AUDIO modality
///
/// Model order: [GEMINI_TTS_MODEL] then [GEMINI_TTS_FALLBACK_MODELS] from
/// `/api/config/app`. Older clients only read the primary field.
class GeminiTtsService {
  GeminiTtsService(this._keys);

  final RuntimeKeys _keys;

  static const pcmSampleRate = 24000;

  static const _interactionsEndpoint =
      'https://generativelanguage.googleapis.com/v1beta/interactions';
  static const _generateContentBase =
      'https://generativelanguage.googleapis.com/v1beta/models';

  static const _defaultPrimary = 'gemini-3.8-flash-tts';
  static const _defaultFallbacks = <String>[
    'gemini-3.8-flash-lite-tts',
  ];

  static String _inputFor(String text, String? prompt) =>
      '${TtsStylePrompt.orDefault(prompt)}:\n\n$text';

  bool get isConfigured => _keys.isGeminiTtsConfigured;

  /// Skip models that recently hit daily quota / hard failures.
  static final Map<String, DateTime> _cooldownUntil = {};

  List<String> get _models {
    final models = <String>[];
    final seen = <String>{};

    void add(String raw) {
      final model = _normalizeModelId(raw.trim());
      if (model.isEmpty || seen.contains(model)) return;
      seen.add(model);
      models.add(model);
    }

    final primary = _parseModelList(_keys.geminiTtsModel);
    if (primary.isEmpty) {
      add(_defaultPrimary);
    } else {
      // Primary env should be a single model; still take first if comma slipped in.
      add(primary.first);
    }

    final fallbacks = _parseModelList(_keys.geminiTtsFallbackModels);
    if (fallbacks.isEmpty) {
      for (final model in _defaultFallbacks) {
        add(model);
      }
    } else {
      for (final model in fallbacks) {
        add(model);
      }
    }

    return models;
  }

  /// Prefer models not in cooldown; if all cooling down, try the full list.
  List<String> _modelsToTry() {
    final all = _models;
    final now = DateTime.now();
    final available = all.where((model) {
      final until = _cooldownUntil[model];
      return until == null || !until.isAfter(now);
    }).toList();
    return available.isNotEmpty ? available : all;
  }

  void _markCooldown(String model, Object error) {
    final until = DateTime.now().add(_cooldownForError(error));
    _cooldownUntil[model] = until;
    developer.log(
      'Gemini TTS cooldown $model until $until (${classifyTtsFailure(error)})',
      name: 'GeminiTtsService',
    );
  }

  static Duration _cooldownForError(Object error) {
    final message = error.toString();
    final lower = message.toLowerCase();
    if (_isQuotaLikeMessage(lower)) {
      final parsed = RegExp(
        r'retry in\s+(\d+)h(?:\s*(\d+)m)?',
        caseSensitive: false,
      ).firstMatch(message);
      if (parsed != null) {
        final hours = int.tryParse(parsed.group(1) ?? '') ?? 0;
        final minutes = int.tryParse(parsed.group(2) ?? '') ?? 0;
        final duration = Duration(hours: hours, minutes: minutes);
        if (duration > Duration.zero) return duration;
      }
      return const Duration(hours: 6);
    }
    if (lower.contains('404') ||
        lower.contains('not_found') ||
        lower.contains('not found') ||
        lower.contains('is not supported')) {
      return const Duration(hours: 2);
    }
    return const Duration(minutes: 15);
  }

  static bool _isQuotaLikeError(Object error) =>
      _isQuotaLikeMessage(error.toString().toLowerCase());

  static bool _isQuotaLikeMessage(String lower) =>
      lower.contains('quota') ||
      lower.contains('too_many_requests') ||
      lower.contains('resource_exhausted') ||
      lower.contains('429');

  List<String> _parseModelList(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const [];
    return raw
        .split(RegExp(r'[,;]'))
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();
  }

  /// Map Cloud TTS ids and Gemini API ids retired on 2026-12-18 to live ones.
  String _normalizeModelId(String model) {
    switch (model) {
      case 'gemini-3.1-flash-tts-preview':
      case 'gemini-2.5-pro-preview-tts':
      case 'gemini-2.5-pro-tts':
        return 'gemini-3.8-flash-tts';
      case 'gemini-2.5-flash-preview-tts':
      case 'gemini-2.5-flash-lite-preview-tts':
      case 'gemini-2.5-flash-tts':
        return 'gemini-3.8-flash-lite-tts';
      default:
        return model;
    }
  }

  String get _voice {
    return GeminiTtsVoices.normalize(_keys.geminiTtsVoice?.trim());
  }

  Dio _newDio() => Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 20),
          receiveTimeout: const Duration(seconds: 120),
        ),
      );

  /// Interactions streaming TTS is supported starting with Gemini 3.1 TTS.
  static bool usesInteractionsStreaming(String model) {
    final lower = model.toLowerCase();
    return lower.contains('3.1') && lower.contains('tts');
  }

  Stream<Uint8List> synthesizePcmStream(
    String text, {
    void Function(String message)? onStatus,
    String? prompt,
  }) async* {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final apiKey = _keys.geminiTtsKey?.reveal();
    if (apiKey == null || apiKey.isEmpty) {
      throw StateError('Gemini API key is not configured on the client');
    }

    final models = _modelsToTry();
    Object? lastError;
    developer.log(
      'Gemini TTS model pool: ${models.join(' → ')}',
      name: 'GeminiTtsService',
    );

    for (var i = 0; i < models.length; i++) {
      final model = models[i];
      try {
        if (usesInteractionsStreaming(model)) {
          try {
            var gotAudio = false;
            await for (final pcm in _synthesizeInteractionsStream(
              apiKey: apiKey,
              model: model,
              text: trimmed,
              prompt: prompt,
            )) {
              if (pcm.isEmpty) continue;
              gotAudio = true;
              yield pcm;
            }
            if (!gotAudio) {
              throw StateError(
                'Gemini Interactions TTS returned no audio ($model)',
              );
            }
            return;
          } catch (e) {
            if (!_isRetryableTtsError(e)) rethrow;
            // Quota on 3.1 → skip unary retry on the same model (also quota)
            // so 2.5 starts sooner.
            if (_isQuotaLikeError(e)) {
              rethrow;
            }
            developer.log(
              'Interactions TTS failed for $model; trying generateContent: $e',
              name: 'GeminiTtsService',
            );
          }
        }

        var gotAudio = false;
        await for (final pcm in _synthesizeGenerateContent(
          apiKey: apiKey,
          model: model,
          text: trimmed,
          prompt: prompt,
        )) {
          if (pcm.isEmpty) continue;
          gotAudio = true;
          yield pcm;
        }
        if (!gotAudio) {
          throw StateError(
            'Gemini generateContent TTS returned no audio ($model)',
          );
        }
        return;
      } catch (e) {
        lastError = e;
        final hasAnother = i < models.length - 1;
        if (_isRetryableTtsError(e)) {
          _markCooldown(model, e);
        }
        if (!hasAnother || !_isRetryableTtsError(e)) {
          throw StateError(describeTtsFailure(e, model: model));
        }
        final next = models[i + 1];
        final status = fallbackStatusMessage(
          fromModel: model,
          toModel: next,
          error: e,
        );
        onStatus?.call(status);
        developer.log(status, name: 'GeminiTtsService');
      }
    }

    throw StateError(
      describeTtsFailure(
        lastError ?? StateError('Gemini TTS failed'),
        model: models.isNotEmpty ? models.last : null,
      ),
    );
  }

  /// Short label for snackbars, e.g. `Gemini 3.8 Flash`, `Gemini 2.5 Pro`.
  static String displayModelName(String model) {
    final lower = model.toLowerCase();
    if (lower.contains('3.8-flash-lite')) return 'Gemini 3.8 Flash Lite';
    if (lower.contains('3.8')) return 'Gemini 3.8 Flash';
    if (lower.contains('3.1')) return 'Gemini 3.1';
    if (lower.contains('2.5-pro') || lower.contains('pro-preview-tts')) {
      return 'Gemini 2.5 Pro';
    }
    if (lower.contains('flash-lite') || lower.contains('lite-preview')) {
      return 'Gemini 2.5 Flash Lite';
    }
    if (lower.contains('2.5-flash') || lower.contains('flash-preview-tts')) {
      return 'Gemini 2.5 Flash';
    }
    return model;
  }

  /// Human-readable failure cause, e.g. `Gemini 3.1 quota exceeded`.
  static String describeTtsFailure(Object error, {String? model}) {
    final label = model == null ? 'Gemini TTS' : displayModelName(model);
    final reason = classifyTtsFailure(error);
    return '$label $reason';
  }

  static String classifyTtsFailure(Object error) {
    final message = error.toString().toLowerCase();
    if (message.contains('quota') ||
        message.contains('too_many_requests') ||
        message.contains('resource_exhausted') ||
        message.contains('429')) {
      return 'quota exceeded';
    }
    if (message.contains('404') ||
        message.contains('not_found') ||
        message.contains('not found') ||
        message.contains('is not supported')) {
      return 'model unavailable';
    }
    if (message.contains('empty stream')) {
      return 'returned empty stream';
    }
    if (message.contains('no audio')) {
      return 'returned no audio';
    }
    if (message.contains('timeout') || message.contains('timed out')) {
      return 'timed out';
    }
    // Keep a short snippet of the original error when unknown.
    final raw = error.toString().replaceFirst(RegExp(r'^[^:]+:\s*'), '');
    final clipped = raw.length > 120 ? '${raw.substring(0, 120)}…' : raw;
    return clipped.isEmpty ? 'failed' : clipped;
  }

  static String fallbackStatusMessage({
    required String fromModel,
    required String toModel,
    required Object error,
  }) {
    return '${describeTtsFailure(error, model: fromModel)} — '
        'falling back to ${displayModelName(toModel)}';
  }

  Stream<Uint8List> _synthesizeInteractionsStream({
    required String apiKey,
    required String model,
    required String text,
    String? prompt,
  }) async* {
    final dio = _newDio();

    final response = await dio.post<ResponseBody>(
      _interactionsEndpoint,
      data: {
        'model': model,
        'input': _inputFor(text, prompt),
        'response_format': {'type': 'audio'},
        'generation_config': {
          'speech_config': [
            {'voice': _voice},
          ],
        },
        'stream': true,
      },
      options: Options(
        responseType: ResponseType.stream,
        headers: {
          'Content-Type': 'application/json',
          'x-goog-api-key': apiKey,
          'Api-Revision': '2026-05-20',
        },
      ),
    );

    final stream = response.data?.stream;
    if (stream == null) {
      throw StateError(
        'Gemini Interactions TTS returned empty stream ($model)',
      );
    }

    var buffer = '';
    await for (final chunk in utf8.decoder.bind(stream)) {
      buffer += chunk;
      // SSE events are separated by blank lines (\n\n), not just single \n.
      while (true) {
        final sep = buffer.indexOf('\n\n');
        if (sep < 0) break;
        final eventBlock = buffer.substring(0, sep);
        buffer = buffer.substring(sep + 2);
        final pcm = _parseSseEventBlock(eventBlock);
        if (pcm != null && pcm.isNotEmpty) {
          yield pcm;
        }
      }
    }

    final trailing = buffer.trim();
    if (trailing.isNotEmpty) {
      final pcm = _parseSseEventBlock(trailing);
      if (pcm != null && pcm.isNotEmpty) {
        yield pcm;
      }
    }
  }

  /// generateContent TTS path — works for 2.5 / lite / pro without Interactions.
  Stream<Uint8List> _synthesizeGenerateContent({
    required String apiKey,
    required String model,
    required String text,
    String? prompt,
  }) async* {
    final dio = _newDio();
    final url = '$_generateContentBase/$model:generateContent';

    final response = await dio.post<Map<String, dynamic>>(
      url,
      data: {
        'contents': [
          {
            'parts': [
              {'text': _inputFor(text, prompt)},
            ],
          },
        ],
        'generationConfig': {
          'responseModalities': ['AUDIO'],
          'speechConfig': {
            'voiceConfig': {
              'prebuiltVoiceConfig': {
                'voiceName': _voice,
              },
            },
          },
        },
      },
      options: Options(
        responseType: ResponseType.json,
        headers: {
          'Content-Type': 'application/json',
          'x-goog-api-key': apiKey,
        },
      ),
    );

    final pcm = _extractPcmFromGenerateContent(response.data);
    if (pcm == null || pcm.isEmpty) {
      throw StateError('Gemini generateContent TTS returned no audio ($model)');
    }
    yield pcm;
  }

  Uint8List? _extractPcmFromGenerateContent(Map<String, dynamic>? data) {
    if (data == null) return null;

    final candidates = data['candidates'];
    if (candidates is! List || candidates.isEmpty) return null;

    final first = candidates.first;
    if (first is! Map) return null;
    final content = first['content'];
    if (content is! Map) return null;
    final parts = content['parts'];
    if (parts is! List) return null;

    for (final part in parts) {
      if (part is! Map) continue;
      final inline = part['inlineData'] ?? part['inline_data'];
      final inlineMap = _asStringKeyedMap(inline);
      if (inlineMap == null) continue;

      final raw = inlineMap['data'];
      if (raw is! String || raw.isEmpty) continue;

      final bytes = base64Decode(raw);
      final mime = (inlineMap['mimeType'] ?? inlineMap['mime_type'] ?? '')
          .toString()
          .toLowerCase();
      if (mime.contains('wav')) {
        return _pcmFromWav(Uint8List.fromList(bytes)) ??
            Uint8List.fromList(bytes);
      }
      // audio/L16;codec=pcm;rate=24000 — raw PCM
      return Uint8List.fromList(bytes);
    }

    return null;
  }

  Map<String, dynamic>? _asStringKeyedMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((key, val) => MapEntry(key.toString(), val));
    }
    return null;
  }

  /// Strip a simple PCM WAV header so the stream player gets raw PCM.
  Uint8List? _pcmFromWav(Uint8List wav) {
    if (wav.length < 44) return null;
    for (var i = 12; i + 8 < wav.length; i++) {
      if (wav[i] == 0x64 &&
          wav[i + 1] == 0x61 &&
          wav[i + 2] == 0x74 &&
          wav[i + 3] == 0x61) {
        final size = wav[i + 4] |
            (wav[i + 5] << 8) |
            (wav[i + 6] << 16) |
            (wav[i + 7] << 24);
        final start = i + 8;
        final end = (start + size).clamp(start, wav.length);
        return wav.sublist(start, end);
      }
    }
    return wav.sublist(44);
  }

  bool _isRetryableTtsError(Object error) {
    if (error is DioException) {
      final status = error.response?.statusCode;
      if (status == 404 ||
          status == 429 ||
          status == 500 ||
          status == 502 ||
          status == 503 ||
          status == 504) {
        return true;
      }
      final body = error.response?.data?.toString() ?? error.message ?? '';
      return body.contains('UNAVAILABLE') ||
          body.contains('high demand') ||
          body.contains('RESOURCE_EXHAUSTED') ||
          body.contains('NOT_FOUND') ||
          body.contains('too_many_requests') ||
          body.contains('quota');
    }
    final message = error.toString();
    return message.contains('UNAVAILABLE') ||
        message.contains('high demand') ||
        message.contains('RESOURCE_EXHAUSTED') ||
        message.contains('NOT_FOUND') ||
        message.contains('404') ||
        message.contains('429') ||
        message.contains('too_many_requests') ||
        message.contains('quota') ||
        message.contains('no audio') ||
        message.contains('empty stream');
  }

  /// Parses one SSE event block (may include `event:` + `data:` lines).
  Uint8List? _parseSseEventBlock(String block) {
    String? sseEventName;
    final dataLines = <String>[];

    for (final rawLine in block.split('\n')) {
      final line = rawLine.trimRight();
      if (line.isEmpty || line.startsWith(':')) continue;
      if (line.startsWith('event:')) {
        sseEventName = line.substring(6).trim();
        continue;
      }
      if (line.startsWith('data:')) {
        dataLines.add(line.substring(5).trim());
        continue;
      }
      // Some gateways send bare JSON lines without a `data:` prefix.
      dataLines.add(line.trim());
    }

    if (dataLines.isEmpty) return null;
    final jsonText = dataLines.join('\n').trim();
    if (jsonText.isEmpty || jsonText == '[DONE]') return null;

    late final Map<String, dynamic> event;
    try {
      final decoded = jsonDecode(jsonText);
      if (decoded is! Map) return null;
      event = decoded.map((key, val) => MapEntry(key.toString(), val));
    } catch (e) {
      developer.log(
        'Gemini TTS SSE JSON parse failed: $e',
        name: 'GeminiTtsService',
      );
      return null;
    }

    final eventType =
        (event['event_type'] ?? event['eventType'] ?? sseEventName)?.toString();

    if (eventType == 'error' || event['error'] != null) {
      final err = event['error'];
      final message = err is Map
          ? (err['message'] ?? err['status'] ?? err).toString()
          : (err ?? event['message'] ?? 'Gemini Interactions TTS error')
              .toString();
      throw StateError('Gemini Interactions TTS error: $message');
    }

    if (eventType != null &&
        eventType != 'step.delta' &&
        eventType != 'content.delta') {
      // lifecycle events (interaction.created, status_update, …)
      return null;
    }

    final delta = event['delta'];
    if (delta is! Map) return null;
    if (delta['type']?.toString() != 'audio') return null;

    final data = delta['data'];
    if (data is! String || data.isEmpty) return null;

    developer.log(
      'SSE audio event=${eventType ?? sseEventName} chars=${data.length}',
      name: 'GeminiTtsService',
    );
    return base64Decode(data);
  }
}
