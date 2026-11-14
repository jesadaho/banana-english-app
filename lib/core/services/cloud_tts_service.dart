import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io' show Platform;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

import '../config/runtime_keys.dart';
import 'gemini_tts_voices.dart';
import 'tts_style_prompt.dart';

/// Client-direct Google Cloud Text-to-Speech (Gemini TTS).
///
/// Auth: short-lived Bearer from `GET /api/tts/cloud-token` (preferred), or
/// legacy Android-restricted API key.
///
/// Cloud's true StreamingSynthesize API is gRPC-only. This client approximates
/// low TTFB by pipelining unary `text:synthesize` requests per phrase and
/// yielding raw PCM as soon as each phrase is ready.
class CloudTtsService {
  CloudTtsService(this._keys, this._api);

  final RuntimeKeys _keys;
  final Dio _api;

  static const pcmSampleRate = 24000;

  /// Whole utterance, Thai and English. Same per-character price as WaveNet.
  static const thaiLessonVoice = 'th-TH-Standard-A';

  static const _endpoint =
      'https://texttospeech.googleapis.com/v1/text:synthesize';
  static const _defaultModel = 'gemini-2.5-flash-tts';
  static const _channel = MethodChannel('app.channel.shared.data');

  String? _cachedAccessToken;
  DateTime? _cachedTokenExpiry;
  String? _tokenModel;
  String? _tokenVoice;
  String? _mintedProjectId;

  bool get isConfigured =>
      _keys.cloudTtsTokenEnabled || _keys.isCloudTtsConfigured;

  /// Model and voice after the token is loaded, so a cached name clip stays
  /// with the same speaker as the fragments around it.
  Future<String> speechIdentity() async {
    await obtainSession();
    return '$_model|$_voice';
  }

  /// Shared auth for gRPC / REST — prefers short-lived Bearer from Railway.
  Future<CloudTtsSession> obtainSession() async {
    final auth = await _buildAuth();
    final bearer = auth.headers['Authorization']?.toString();
    final token = bearer != null && bearer.startsWith('Bearer ')
        ? bearer.substring('Bearer '.length)
        : null;
    return CloudTtsSession(
      accessToken: token,
      apiKey: auth.queryParameters?['key']?.toString(),
      projectId: _projectId,
      model: _model,
      voice: _voice,
      authLabel: auth.label,
    );
  }

  String get _model {
    final fromToken = _tokenModel?.trim();
    if (fromToken != null && fromToken.isNotEmpty) return fromToken;
    final model = _keys.cloudTtsModel?.trim();
    return (model == null || model.isEmpty) ? _defaultModel : model;
  }

  String get _voice {
    final fromToken = _tokenVoice?.trim();
    if (fromToken != null && fromToken.isNotEmpty) {
      return GeminiTtsVoices.normalize(fromToken);
    }
    final voice = _keys.cloudTtsVoice?.trim() ?? _keys.geminiTtsVoice?.trim();
    return GeminiTtsVoices.normalize(
      (voice == null || voice.isEmpty) ? null : voice,
    );
  }

  String? get _projectId {
    final minted = _mintedProjectId?.trim();
    if (minted != null && minted.isNotEmpty) return minted;
    final fromKeys = _keys.cloudTtsProjectId?.trim();
    if (fromKeys != null && fromKeys.isNotEmpty) return fromKeys;
    return null;
  }

  /// Yields 16-bit LE mono PCM chunks at [pcmSampleRate], pipelined by phrase.
  Stream<Uint8List> synthesizePcmStream(
    String text, {
    String? prompt,
  }) async* {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final phrases = splitForStreaming(trimmed);
    developer.log(
      'Cloud TTS stream phrases=${phrases.length} chars=${trimmed.length}',
      name: 'CloudTtsService',
    );

    Future<Uint8List>? inflight =
        _synthesizeRawPcm(phrases.first, prompt: prompt);

    for (var i = 0; i < phrases.length; i++) {
      final current = inflight!;
      if (i + 1 < phrases.length) {
        inflight = _synthesizeRawPcm(phrases[i + 1], prompt: prompt);
      } else {
        inflight = null;
      }

      final pcm = await current;
      if (pcm.isNotEmpty) yield pcm;
    }
  }

  /// Full utterance as WAV (LINEAR16 includes RIFF header) — unary fallback.
  Future<Uint8List> synthesizeWav(String text, {String? prompt}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      throw StateError('Cloud TTS text is empty');
    }
    return _postSynthesizeAudio(
      text: trimmed,
      encoding: 'LINEAR16',
      asWav: true,
      prompt: prompt,
    );
  }

  Future<Uint8List> _synthesizeRawPcm(
    String text, {
    String? prompt,
  }) async {
    try {
      return await _postSynthesizeAudio(
        text: text,
        encoding: 'PCM',
        asWav: false,
        prompt: prompt,
      );
    } catch (e) {
      developer.log(
        'Cloud TTS PCM encoding failed, trying LINEAR16: $e',
        name: 'CloudTtsService',
      );
      final wav = await _postSynthesizeAudio(
        text: text,
        encoding: 'LINEAR16',
        asWav: true,
        prompt: prompt,
      );
      return pcmFromWavOrPcm(wav);
    }
  }

  /// One clip for the whole line, Thai and English, on [thaiLessonVoice].
  Future<Uint8List> synthesizeWaveNetWav(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      throw StateError('WaveNet text is empty');
    }
    return _synthesizeLegacyWav(
      trimmed,
      voiceName: thaiLessonVoice,
      languageCode: 'th-TH',
    );
  }

  Future<Uint8List> _synthesizeLegacyWav(
    String text, {
    required String voiceName,
    required String languageCode,
  }) async {
    final auth = await _buildAuth();
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 60),
        headers: auth.headers,
      ),
    );

    developer.log(
      'Cloud TTS legacy auth=${auth.label} voice=$voiceName '
      'lang=$languageCode chars=${text.length}',
      name: 'CloudTtsService',
    );

    final response = await dio.post<Map<String, dynamic>>(
      _endpoint,
      queryParameters: auth.queryParameters,
      data: {
        'input': {'text': text},
        'voice': {
          'languageCode': languageCode,
          'name': voiceName,
        },
        'audioConfig': {
          'audioEncoding': 'LINEAR16',
          'sampleRateHertz': pcmSampleRate,
        },
      },
    );

    final audioContent = response.data?['audioContent'] as String?;
    if (audioContent == null || audioContent.isEmpty) {
      throw StateError('WaveNet returned no audio');
    }
    try {
      return base64Decode(audioContent);
    } catch (e) {
      throw StateError('WaveNet audio decode failed: $e');
    }
  }

  Future<Uint8List> _postSynthesizeAudio({
    required String text,
    required String encoding,
    required bool asWav,
    String? prompt,
  }) async {
    final auth = await _buildAuth();
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 60),
        headers: auth.headers,
      ),
    );

    developer.log(
      'Cloud TTS synthesize auth=${auth.label} encoding=$encoding '
      'model=$_model voice=$_voice chars=${text.length}',
      name: 'CloudTtsService',
    );

    final response = await dio.post<Map<String, dynamic>>(
      _endpoint,
      queryParameters: auth.queryParameters,
      data: {
        'input': {
          'prompt': TtsStylePrompt.orDefault(prompt),
          'text': text,
        },
        'voice': {
          'languageCode': 'en-US',
          'name': _voice,
          'model_name': _model,
        },
        'audioConfig': {
          'audioEncoding': encoding,
          'sampleRateHertz': pcmSampleRate,
        },
      },
    );

    final audioContent = response.data?['audioContent'] as String?;
    if (audioContent == null || audioContent.isEmpty) {
      throw StateError('Cloud TTS returned no audio');
    }

    try {
      final bytes = base64Decode(audioContent);
      return asWav ? bytes : bytes;
    } catch (e) {
      throw StateError('Cloud TTS audio decode failed: $e');
    }
  }

  Future<_CloudAuth> _buildAuth() async {
    if (_keys.cloudTtsTokenEnabled) {
      try {
        final accessToken = await _accessToken();
        final headers = <String, dynamic>{
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        };
        final projectId = _projectId;
        if (projectId != null) {
          headers['x-goog-user-project'] = projectId;
        }
        return _CloudAuth(headers: headers, label: 'bearer');
      } catch (e) {
        developer.log(
          'Cloud TTS bearer auth failed: $e',
          name: 'CloudTtsService',
        );
        if (!_keys.isCloudTtsKeyOnlyConfigured) rethrow;
      }
    }

    final apiKey = _keys.cloudTtsKey?.reveal();
    if (apiKey == null || apiKey.isEmpty) {
      throw StateError('Cloud TTS is not configured');
    }

    final headers = <String, dynamic>{
      'Content-Type': 'application/json',
      'x-goog-api-key': apiKey,
    };
    final androidAttestation = await _androidApiKeyAttestation();
    if (androidAttestation != null) {
      headers['X-Android-Package'] = androidAttestation.packageName;
      headers['X-Android-Cert'] = androidAttestation.sha1Hex;
    }
    return _CloudAuth(
      headers: headers,
      queryParameters: {'key': apiKey},
      label: 'apiKey',
    );
  }

  Future<String> _accessToken() async {
    final cached = _cachedAccessToken;
    final expiry = _cachedTokenExpiry;
    if (cached != null &&
        expiry != null &&
        expiry.isAfter(DateTime.now().add(const Duration(minutes: 1)))) {
      return cached;
    }

    final response =
        await _api.get<Map<String, dynamic>>('/api/v2/tts/cloud-token');
    final data = response.data;
    final token = data?['accessToken'] as String?;
    if (token == null || token.isEmpty) {
      throw StateError('Cloud TTS token endpoint returned no accessToken');
    }

    final expiresRaw = data?['expiresAt'] as String?;
    _cachedAccessToken = token;
    _cachedTokenExpiry = expiresRaw != null
        ? DateTime.tryParse(expiresRaw) ??
            DateTime.now().add(const Duration(minutes: 45))
        : DateTime.now().add(const Duration(minutes: 45));
    _tokenModel = data?['model'] as String?;
    _tokenVoice = data?['voice'] as String?;
    final projectFromToken = data?['projectId'] as String?;
    if (projectFromToken != null && projectFromToken.isNotEmpty) {
      _mintedProjectId = projectFromToken;
    }

    return token;
  }

  Future<_AndroidAttestation?> _androidApiKeyAttestation() async {
    if (kIsWeb || !Platform.isAndroid) return null;
    try {
      final raw = await _channel.invokeMethod<dynamic>(
        'getAndroidApiKeyAttestation',
      );
      if (raw is! Map) return null;
      final packageName = raw['packageName']?.toString();
      final sha1 = raw['sha1']?.toString();
      if (packageName == null ||
          packageName.isEmpty ||
          sha1 == null ||
          sha1.isEmpty) {
        return null;
      }
      return _AndroidAttestation(
        packageName: packageName,
        sha1Hex: sha1.toLowerCase().replaceAll(':', ''),
      );
    } catch (e) {
      developer.log(
        'Cloud TTS Android attestation unavailable: $e',
        name: 'CloudTtsService',
      );
      return null;
    }
  }

  /// Splits mixed Thai/English tutor text into speakable phrases for pipelining.
  static List<String> splitForStreaming(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return const [];

    final parts = <String>[];
    final buffer = StringBuffer();

    void flush() {
      final part = buffer.toString().trim();
      buffer.clear();
      if (part.isNotEmpty) parts.add(part);
    }

    for (final rune in trimmed.runes) {
      final ch = String.fromCharCode(rune);
      buffer.write(ch);
      if (_isStrongBreak(ch)) flush();
    }
    flush();

    if (parts.isEmpty) return [trimmed];

    // Merge tiny fragments; split oversized ones on commas/spaces.
    final normalized = <String>[];
    for (final part in parts) {
      if (part.length <= 140) {
        if (normalized.isNotEmpty &&
            normalized.last.length + part.length < 90) {
          normalized[normalized.length - 1] = '${normalized.last} $part';
        } else {
          normalized.add(part);
        }
        continue;
      }
      normalized.addAll(_splitLongPhrase(part));
    }
    return normalized.isEmpty ? [trimmed] : normalized;
  }

  static bool _isStrongBreak(String ch) =>
      ch == '.' ||
      ch == '!' ||
      ch == '?' ||
      ch == '。' ||
      ch == '！' ||
      ch == '？' ||
      ch == '\n';

  static List<String> _splitLongPhrase(String phrase) {
    final out = <String>[];
    var rest = phrase.trim();
    while (rest.length > 140) {
      var cut = rest.lastIndexOf(RegExp(r'[,;:、]'), 140);
      if (cut < 40) {
        cut = rest.lastIndexOf(' ', 140);
      }
      if (cut < 40) cut = 140;
      out.add(rest.substring(0, cut + 1).trim());
      rest = rest.substring(cut + 1).trim();
    }
    if (rest.isNotEmpty) out.add(rest);
    return out;
  }

  /// Strips a RIFF/WAV header when present; otherwise returns [bytes] as-is.
  static Uint8List pcmFromWavOrPcm(Uint8List bytes) {
    if (bytes.length < 44) return bytes;
    // RIFF....WAVE
    if (bytes[0] != 0x52 ||
        bytes[1] != 0x49 ||
        bytes[2] != 0x46 ||
        bytes[3] != 0x46) {
      return bytes;
    }

    var offset = 12;
    while (offset + 8 <= bytes.length) {
      final id = String.fromCharCodes(bytes.sublist(offset, offset + 4));
      final size = bytes[offset + 4] |
          (bytes[offset + 5] << 8) |
          (bytes[offset + 6] << 16) |
          (bytes[offset + 7] << 24);
      offset += 8;
      if (id == 'data') {
        final end =
            (offset + size <= bytes.length) ? offset + size : bytes.length;
        return Uint8List.sublistView(bytes, offset, end);
      }
      offset += size.isOdd ? size + 1 : size;
    }
    // Fallback: classic 44-byte header.
    return Uint8List.sublistView(bytes, 44);
  }

  static String describeFailure(Object error) {
    if (error is DioException) {
      final status = error.response?.statusCode;
      final body = error.response?.data;
      final detail = body is Map
          ? (body['error'] is Map
              ? (body['error']['message']?.toString() ?? body.toString())
              : body.toString())
          : (body?.toString() ?? error.message ?? error.toString());
      if (status == 403 || status == 401) {
        return 'Cloud TTS unauthorized ($status): '
            '${detail.toString().charactersTake(180)}';
      }
      if (status == 429) {
        return 'Cloud TTS quota exceeded';
      }
      return 'Cloud TTS failed${status != null ? ' ($status)' : ''}: '
          '${detail.toString().charactersTake(160)}';
    }
    final raw = error.toString().replaceFirst(RegExp(r'^Bad state:\s*'), '');
    return raw.charactersTake(200);
  }
}

extension on RuntimeKeys {
  bool get isCloudTtsKeyOnlyConfigured =>
      cloudTtsKey != null && !cloudTtsKey!.isEmpty;
}

/// Auth + voice params shared by REST and gRPC Cloud TTS clients.
class CloudTtsSession {
  const CloudTtsSession({
    required this.accessToken,
    required this.apiKey,
    required this.projectId,
    required this.model,
    required this.voice,
    required this.authLabel,
  });

  final String? accessToken;
  final String? apiKey;
  final String? projectId;
  final String model;
  final String voice;
  final String authLabel;

  bool get hasBearer => accessToken != null && accessToken!.isNotEmpty;
}

class _CloudAuth {
  const _CloudAuth({
    required this.headers,
    this.queryParameters,
    required this.label,
  });

  final Map<String, dynamic> headers;
  final Map<String, dynamic>? queryParameters;
  final String label;
}

class _AndroidAttestation {
  const _AndroidAttestation({
    required this.packageName,
    required this.sha1Hex,
  });

  final String packageName;
  final String sha1Hex;
}

extension on String {
  String charactersTake(int max) =>
      length <= max ? this : '${substring(0, max)}…';
}
