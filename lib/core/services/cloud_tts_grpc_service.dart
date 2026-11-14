import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:grpc/grpc.dart';

import '../config/api_config.dart';
import 'cloud_tts_grpc/generated/google/cloud/texttospeech/v1/cloud_tts.pbgrpc.dart';
import 'cloud_tts_service.dart';
import 'gemini_tts_voices.dart';
import 'tts_style_prompt.dart';

/// Client-direct Google Cloud TTS via gRPC `StreamingSynthesize`.
///
/// Uses a Bearer token from [CloudTtsService] (Railway mint). Audio PCM
/// streams from `texttospeech.googleapis.com` — not through Railway.
class CloudTtsGrpcService {
  CloudTtsGrpcService(this._cloudTts);

  final CloudTtsService _cloudTts;

  static const pcmSampleRate = CloudTtsService.pcmSampleRate;
  static const _host = 'texttospeech.googleapis.com';

  ClientChannel? _channel;

  bool get isConfigured => _cloudTts.isConfigured;

  /// Yields 16-bit LE mono PCM chunks at [pcmSampleRate].
  ///
  /// [voice] overrides the session/default Gemini TTS speaker (e.g. `Aoede`).
  /// [prompt] overrides the speaking-style instruction sent with the text.
  Stream<Uint8List> synthesizePcmStream(
    String text, {
    String? voice,
    String? prompt,
  }) async* {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final session = await _cloudTts.obtainSession();
    if (!session.hasBearer) {
      throw StateError(
        'Cloud TTS gRPC requires Bearer token '
        '(GET /api/tts/cloud-token). API-key auth is REST-only.',
      );
    }

    final channel = _ensureChannel();
    final metadata = <String, String>{
      'authorization': 'Bearer ${session.accessToken}',
    };
    final projectId = session.projectId?.trim();
    if (projectId != null && projectId.isNotEmpty) {
      metadata['x-goog-user-project'] = projectId;
    }

    final client = TextToSpeechClient(
      channel,
      options: CallOptions(
        metadata: metadata,
        timeout: const Duration(milliseconds: ApiConfig.cloudTtsGrpcTimeoutMs),
      ),
    );

    final effectiveVoice = GeminiTtsVoices.normalize(
      (voice != null && voice.trim().isNotEmpty) ? voice.trim() : session.voice,
    );
    final effectivePrompt = TtsStylePrompt.orDefault(prompt);

    developer.log(
      'Cloud TTS gRPC StreamingSynthesize auth=${session.authLabel} '
      'model=${session.model} voice=$effectiveVoice chars=${trimmed.length}',
      name: 'CloudTtsGrpcService',
    );

    Stream<StreamingSynthesizeRequest> requests() async* {
      yield StreamingSynthesizeRequest(
        streamingConfig: StreamingSynthesizeConfig(
          voice: VoiceSelectionParams(
            languageCode: 'en-US',
            name: effectiveVoice,
            modelName: session.model,
          ),
          streamingAudioConfig: StreamingAudioConfig(
            audioEncoding: AudioEncoding.PCM,
            sampleRateHertz: pcmSampleRate,
          ),
        ),
      );
      yield StreamingSynthesizeRequest(
        input: StreamingSynthesisInput(
          text: trimmed,
          prompt: effectivePrompt,
        ),
      );
    }

    var playedAny = false;
    try {
      await for (final response in client.streamingSynthesize(requests())) {
        final bytes = response.audioContent;
        if (bytes.isEmpty) continue;
        playedAny = true;
        yield Uint8List.fromList(bytes);
      }
    } on GrpcError catch (e) {
      developer.log(
        'Cloud TTS gRPC failed: code=${e.code} ${e.message}',
        name: 'CloudTtsGrpcService',
      );
      rethrow;
    }

    if (!playedAny) {
      throw StateError('Cloud TTS gRPC stream returned no audio');
    }
  }

  ClientChannel _ensureChannel() {
    final existing = _channel;
    if (existing != null) return existing;
    final channel = ClientChannel(
      _host,
      port: 443,
      options: const ChannelOptions(
        credentials: ChannelCredentials.secure(),
      ),
    );
    _channel = channel;
    return channel;
  }

  Future<void> dispose() async {
    final channel = _channel;
    _channel = null;
    if (channel != null) {
      await channel.shutdown();
    }
  }

  static String describeFailure(Object error) {
    if (error is GrpcError) {
      final msg = error.message ?? error.toString();
      if (error.code == StatusCode.unauthenticated ||
          error.code == StatusCode.permissionDenied) {
        return 'Cloud TTS gRPC unauthorized (${error.code}): '
            '${_take(msg, 180)}';
      }
      if (error.code == StatusCode.resourceExhausted) {
        return 'Cloud TTS gRPC quota exceeded';
      }
      return 'Cloud TTS gRPC failed (${error.code}): ${_take(msg, 160)}';
    }
    return CloudTtsService.describeFailure(error);
  }

  static String _take(String value, int max) =>
      value.length <= max ? value : '${value.substring(0, max)}…';
}
