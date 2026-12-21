import 'dart:async';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../domain/entities/entities.dart';
import '../analytics/app_error_reporter.dart';
import 'cloud_tts_grpc_service.dart';
import 'cloud_tts_service.dart';
import 'gemini_tts_service.dart';
import 'openai_tts_service.dart';
import 'pcm_stream_player.dart';
import 'playback_clip.dart';
import 'tts_digit_expander.dart';
import 'tts_service.dart';
import 'tts_text_sanitizer.dart';
import 'tts_text_tokenizer.dart';
import '../feedback/correct_success_feedback.dart';

typedef PlaybackCompleteCallback = void Function();
typedef PlaybackPhaseCallback = void Function(AudioPlaybackPhase phase);
typedef TtsErrorCallback = void Function(String message);
typedef PcmChunkCallback = void Function(Uint8List pcm);
typedef PcmStreamEndedCallback = void Function();

enum AudioPlaybackPhase {
  idle,
  loadingTts,
  speaking,
}

class AudioPlaybackService {
  AudioPlaybackService(
    this._ttsService,
    this._openAiTts,
    this._geminiTts,
    this._cloudTts,
    this._cloudTtsGrpc, {
    required this.useMock,
    required this.ttsMode,
    required this.hybridTeacherSpeech,
    required this.geminiConfigured,
    required this.cloudTtsConfigured,
  });

  /// `cache` = banked MP3, `tts` = live synthesis, `stitch` = name-clip sequence.
  final ValueNotifier<String?> debugAudioSource = ValueNotifier<String?>(null);

  void _setDebugAudioSource(String source) {
    if (debugAudioSource.value == source) return;
    debugAudioSource.value = source;
  }

  final TtsService _ttsService;
  final OpenAiTtsService _openAiTts;
  final GeminiTtsService _geminiTts;
  final CloudTtsService _cloudTts;
  final CloudTtsGrpcService _cloudTtsGrpc;
  final bool useMock;
  final TtsMode ttsMode;
  final bool hybridTeacherSpeech;
  final bool geminiConfigured;
  final bool cloudTtsConfigured;

  final AudioPlayer _player = AudioPlayer();
  final AudioPlayer _sfxPlayer = AudioPlayer();
  final PcmStreamPlayer _pcmPlayer = PcmStreamPlayer();
  double _playbackRate = 1;

  /// Speed for banked and file clips. 1.0 is the recorded speed.
  void setPlaybackRate(double rate) {
    if (rate <= 0) return;
    _playbackRate = rate;
  }

  PlaybackCompleteCallback? _onComplete;
  PlaybackPhaseCallback? _onPhaseChanged;
  final List<PcmChunkCallback> _pcmChunkListeners = [];
  final List<PcmStreamEndedCallback> _pcmStreamEndedListeners = [];
  StreamSubscription<void>? _completeSub;
  Completer<void>? _playbackDone;
  int _playbackGeneration = 0;
  bool _speakingNotified = false;

  /// After gRPC fails [_cloudGrpcFailuresBeforeDeviceFallback] times in a
  /// row, stick to device until the chat session ends.
  static const _cloudGrpcFailuresBeforeDeviceFallback = 3;
  int _cloudGrpcFailureCount = 0;
  bool _preferDeviceAfterCloudFailure = false;

  /// Clears cloud→device TTS fallback so the next session can retry gRPC.
  void resetSessionCloudTtsFallback() {
    _preferDeviceAfterCloudFailure = false;
    _cloudGrpcFailureCount = 0;
  }

  void addPcmChunkListener(PcmChunkCallback listener) {
    if (!_pcmChunkListeners.contains(listener)) {
      _pcmChunkListeners.add(listener);
    }
  }

  void removePcmChunkListener(PcmChunkCallback listener) {
    _pcmChunkListeners.remove(listener);
  }

  void addPcmStreamEndedListener(PcmStreamEndedCallback listener) {
    if (!_pcmStreamEndedListeners.contains(listener)) {
      _pcmStreamEndedListeners.add(listener);
    }
  }

  void removePcmStreamEndedListener(PcmStreamEndedCallback listener) {
    _pcmStreamEndedListeners.remove(listener);
  }

  void _notifyPcmStreamEnded() {
    if (_pcmStreamEndedListeners.isEmpty) return;
    for (final listener
        in List<PcmStreamEndedCallback>.of(_pcmStreamEndedListeners)) {
      listener();
    }
  }

  void _feedPcm(Uint8List pcm) {
    _pcmPlayer.add(pcm);
    if (_pcmChunkListeners.isEmpty) return;
    for (final listener in List<PcmChunkCallback>.of(_pcmChunkListeners)) {
      listener(pcm);
    }
  }

  Future<void> playTurn({
    required String textEn,
    String? textTh,
    String? audioUrl,
    String? praiseAudioUrl,
    Uint8List? prefetchedAudio,
    String? audioBase64,
    PlaybackCompleteCallback? onComplete,
    PlaybackPhaseCallback? onPhaseChanged,
    TtsErrorCallback? onTtsError,
    bool preferThaiDeviceVoice = false,
    TtsMode? ttsModeOverride,
    String? ttsVoiceOverride,
    String? ttsPromptOverride,
    bool expandDigits = true,
    bool wavOnly = false,

    /// Intro turn 1: cold PCM can finish "successfully" with silence before
    /// the mic has touched AVAudioSession. Prefer audioplayers BytesSource.
    bool preferBytesSourceForWav = false,
  }) async {
    final bundledAudio =
        hybridTeacherSpeech ? null : _decodeBase64Audio(audioBase64);
    await playClipSequence(
      clips: [
        if (prefetchedAudio != null && prefetchedAudio.isNotEmpty)
          WavePlaybackClip(prefetchedAudio),
        if (bundledAudio != null && bundledAudio.isNotEmpty)
          WavePlaybackClip(bundledAudio),
      ],
      textEn: textEn,
      textTh: textTh,
      audioUrl: audioUrl,
      praiseAudioUrl: praiseAudioUrl,
      onComplete: onComplete,
      onPhaseChanged: onPhaseChanged,
      onTtsError: onTtsError,
      preferThaiDeviceVoice: preferThaiDeviceVoice,
      ttsModeOverride: ttsModeOverride,
      ttsVoiceOverride: ttsVoiceOverride,
      ttsPromptOverride: ttsPromptOverride,
      expandDigits: expandDigits,
      wavOnly: wavOnly,
      preferBytesSourceForWav: preferBytesSourceForWav,
    );
  }

  Future<void> playClipSequence({
    required List<PlaybackClip> clips,
    String? textEn,
    String? textTh,
    String? audioUrl,
    String? praiseAudioUrl,
    PlaybackCompleteCallback? onComplete,
    PlaybackPhaseCallback? onPhaseChanged,
    TtsErrorCallback? onTtsError,
    bool preferThaiDeviceVoice = false,
    TtsMode? ttsModeOverride,
    String? ttsVoiceOverride,
    String? ttsPromptOverride,
    bool expandDigits = true,
    bool wavOnly = false,
    bool preferBytesSourceForWav = false,
    bool Function()? shouldContinue,
    String? debugSource,
  }) async {
    // stop() clears _onComplete, so register callbacks *after* stopping any
    // in-flight playback — otherwise the completion callback is wiped out and
    // callers (e.g. mission-complete navigation) never fire.
    await stop();
    _onComplete = onComplete;
    _onPhaseChanged = onPhaseChanged;
    _speakingNotified = false;
    _setPhase(AudioPlaybackPhase.idle);

    if (clips.isNotEmpty) {
      try {
        var wavPlayed = true;
        var superseded = false;
        var playedTtsClip = false;
        for (final clip in clips) {
          if (shouldContinue != null && !shouldContinue()) {
            superseded = true;
            break;
          }
          if (clip is WavePlaybackClip) {
            final ok = preferBytesSourceForWav
                ? await _playWavBytesFirst(clip.bytes)
                : await _playWavPcmFirst(clip.bytes);
            if (!ok) {
              wavPlayed = false;
              break;
            }
            continue;
          }

          if (clip is TtsPlaybackClip) {
            playedTtsClip = true;
            final played = await _playTtsClip(
              clip.text,
              onTtsError: onTtsError,
              preferThaiDeviceVoice: preferThaiDeviceVoice,
              ttsModeOverride: ttsModeOverride,
              ttsVoiceOverride: clip.voice ?? ttsVoiceOverride,
              ttsPromptOverride: clip.prompt ?? ttsPromptOverride,
              expandDigits: expandDigits,
            );
            if (!played) {
              debugPrint('TTS clip failed: ${clip.text}');
            }
          }
        }

        if (superseded || wavPlayed) {
          if (!playedTtsClip && clips.isNotEmpty) {
            _setDebugAudioSource(debugSource ?? 'clip');
          }
          _finishPlayback();
          return;
        }
      } catch (e) {
        debugPrint('Clip sequence playback failed: $e');
      }
    }

    if (wavOnly) {
      _finishPlayback();
      return;
    }

    final bankedUrls = <String>[
      if (praiseAudioUrl != null && praiseAudioUrl.isNotEmpty) praiseAudioUrl,
      if (audioUrl != null && audioUrl.isNotEmpty) audioUrl,
    ];
    if (bankedUrls.isNotEmpty) {
      try {
        await _playBankedUrls(bankedUrls);
        _setDebugAudioSource('cache');
        return;
      } catch (e) {
        debugPrint('Banked clip playback failed: $e');
      }
    }

    final fallbackText = _speechTextForTts(textEn, textTh);
    if (fallbackText.isNotEmpty) {
      final played = await _playTtsClip(
        fallbackText,
        onTtsError: onTtsError,
        preferThaiDeviceVoice: preferThaiDeviceVoice,
        ttsModeOverride: ttsModeOverride,
        ttsVoiceOverride: ttsVoiceOverride,
        ttsPromptOverride: ttsPromptOverride,
        expandDigits: expandDigits,
      );
      if (!played) {
        debugPrint('TTS playback failed: $fallbackText');
      }
      _finishPlayback();
      return;
    }

    _finishPlayback();
  }

  /// Synthesizes and plays [text] via the active TTS engine, falling back
  /// gracefully. Never calls `_finishPlayback` — callers own the phase.
  Future<bool> _playTtsClip(
    String text, {
    TtsErrorCallback? onTtsError,
    bool preferThaiDeviceVoice = false,
    TtsMode? ttsModeOverride,
    String? ttsVoiceOverride,
    String? ttsPromptOverride,
    bool expandDigits = true,
  }) async {
    // Gemini 2.5 TTS often mis-reads Arabic digits in Thai, and reads ❌ / ✅
    // aloud as "cross mark" / "check mark". UI/chat bubbles keep both.
    // Backend ttsText is already spoken copy — pass it through after sanitizing.
    final cleaned = TtsTextSanitizer.clean(text);
    final speechText =
        expandDigits ? TtsDigitExpander.expand(cleaned) : cleaned;
    if (speechText.trim().isEmpty) return true;
    _setDebugAudioSource('tts');

    final effectiveMode = ttsModeOverride ?? ttsMode;
    final useServerTts = !useMock && effectiveMode == TtsMode.server;

    final useDevice = effectiveMode == TtsMode.device ||
        effectiveMode == TtsMode.deviceAuto ||
        (_preferDeviceAfterCloudFailure &&
            (effectiveMode == TtsMode.cloudGrpc ||
                effectiveMode == TtsMode.cloud ||
                effectiveMode == TtsMode.client));

    if (useDevice) {
      return _playWithDeviceTts(
        speechText,
        preferThaiDeviceVoice: preferThaiDeviceVoice,
        switchLanguages: effectiveMode == TtsMode.deviceAuto,
      );
    }

    // Gemini (client/server) handles mixed Thai/English in one request, so send
    // the whole text through the user's selected AI voice.
    if (effectiveMode == TtsMode.cloudGrpc) {
      if (useMock) {
        return _playWithDeviceTts(
          speechText,
          preferThaiDeviceVoice: preferThaiDeviceVoice,
        );
      }
      if (kIsWeb) {
        onTtsError?.call(
          'Cloud TTS gRPC ใช้บนเว็บไม่ได้ กำลังใช้เสียงเครื่องแทน',
        );
        return _playWithDeviceTts(
          speechText,
          preferThaiDeviceVoice: preferThaiDeviceVoice,
        );
      }
      if (!cloudTtsConfigured) {
        onTtsError?.call(
          'Cloud TTS ยังไม่พร้อม: ยังไม่ได้รับ token จาก backend '
          'กำลังใช้เสียงเครื่องแทน',
        );
        return _playWithDeviceTts(
          speechText,
          preferThaiDeviceVoice: preferThaiDeviceVoice,
        );
      }

      try {
        await _playWithCloudTtsGrpc(
          speechText,
          voice: ttsVoiceOverride,
          prompt: ttsPromptOverride,
        );
        _cloudGrpcFailureCount = 0;
        return true;
      } catch (e, st) {
        _cloudGrpcFailureCount++;
        final detail = CloudTtsGrpcService.describeFailure(e);
        AppErrorReporter.report('tts_cloud_grpc', e, stack: st, detail: detail);
        debugPrint(
          'Cloud TTS gRPC failed '
          '($_cloudGrpcFailureCount/$_cloudGrpcFailuresBeforeDeviceFallback): '
          '$detail',
        );
        await _pcmPlayer.stop();
        if (_cloudGrpcFailureCount < _cloudGrpcFailuresBeforeDeviceFallback) {
          onTtsError?.call('เล่นเสียงไม่สำเร็จ');
          return false;
        }
        onTtsError?.call('เล่นเสียงไม่สำเร็จ กำลังใช้เสียงเครื่องแทน');
        _preferDeviceAfterCloudFailure = true;
      }
      return _playWithDeviceTts(
        speechText,
        preferThaiDeviceVoice: preferThaiDeviceVoice,
      );
    }

    if (effectiveMode == TtsMode.waveNet) {
      if (useMock) {
        return _playWithDeviceTts(
          speechText,
          preferThaiDeviceVoice: preferThaiDeviceVoice,
        );
      }
      if (kIsWeb) {
        onTtsError?.call(
          'WaveNet ใช้บนเว็บไม่ได้ กำลังใช้เสียงเครื่องแทน',
        );
        return _playWithDeviceTts(
          speechText,
          preferThaiDeviceVoice: preferThaiDeviceVoice,
        );
      }
      if (!cloudTtsConfigured) {
        onTtsError?.call(
          'WaveNet ยังไม่พร้อม: ยังไม่ได้รับ token จาก backend '
          'กำลังใช้เสียงเครื่องแทน',
        );
        return _playWithDeviceTts(
          speechText,
          preferThaiDeviceVoice: preferThaiDeviceVoice,
        );
      }

      try {
        await _playWithWaveNet(speechText);
        return true;
      } catch (e, st) {
        final detail = CloudTtsService.describeFailure(e);
        AppErrorReporter.report('tts_wavenet', e, stack: st, detail: detail);
        debugPrint('WaveNet failed, falling back to device: $detail');
        onTtsError?.call('$detail — falling back to device TTS');
        await _pcmPlayer.stop();
      }
      return _playWithDeviceTts(
        speechText,
        preferThaiDeviceVoice: preferThaiDeviceVoice,
      );
    }

    if (effectiveMode == TtsMode.cloud) {
      if (useMock) {
        return _playWithDeviceTts(
          speechText,
          preferThaiDeviceVoice: preferThaiDeviceVoice,
        );
      }
      if (kIsWeb) {
        onTtsError?.call(
          'Cloud TTS ใช้บนเว็บไม่ได้ กำลังใช้เสียงเครื่องแทน',
        );
        return _playWithDeviceTts(
          speechText,
          preferThaiDeviceVoice: preferThaiDeviceVoice,
        );
      }
      if (!cloudTtsConfigured) {
        onTtsError?.call(
          'Cloud TTS ยังไม่พร้อม: ยังไม่ได้รับ API key จาก backend '
          'กำลังใช้เสียงเครื่องแทน',
        );
        return _playWithDeviceTts(
          speechText,
          preferThaiDeviceVoice: preferThaiDeviceVoice,
        );
      }

      try {
        await _playWithCloudTts(speechText, prompt: ttsPromptOverride);
        return true;
      } catch (e, st) {
        final detail = CloudTtsService.describeFailure(e);
        AppErrorReporter.report('tts_cloud', e, stack: st, detail: detail);
        debugPrint('Cloud TTS failed, falling back to device: $detail');
        onTtsError?.call('$detail — falling back to device TTS');
        _preferDeviceAfterCloudFailure = true;
        await _pcmPlayer.stop();
      }
      return _playWithDeviceTts(
        speechText,
        preferThaiDeviceVoice: preferThaiDeviceVoice,
      );
    }

    if (effectiveMode == TtsMode.client) {
      if (useMock) {
        return _playWithDeviceTts(
          speechText,
          preferThaiDeviceVoice: preferThaiDeviceVoice,
        );
      }
      if (kIsWeb) {
        onTtsError?.call(
          'Gemini Direct ใช้บนเว็บไม่ได้ กำลังใช้เสียงเครื่องแทน',
        );
        return _playWithDeviceTts(
          speechText,
          preferThaiDeviceVoice: preferThaiDeviceVoice,
        );
      }
      if (!geminiConfigured) {
        onTtsError?.call(
          'Gemini Direct ยังไม่พร้อม: ยังไม่ได้รับ API key จาก backend '
          'กำลังใช้เสียงเครื่องแทน',
        );
        return _playWithDeviceTts(
          speechText,
          preferThaiDeviceVoice: preferThaiDeviceVoice,
        );
      }

      try {
        await _playWithClientGeminiStream(
          speechText,
          prompt: ttsPromptOverride,
          onTtsError: onTtsError,
        );
        return true;
      } catch (e, st) {
        final detail = _formatClientGeminiFailure(e);
        AppErrorReporter.report('tts_gemini_direct', e,
            stack: st, detail: detail);
        debugPrint('Client Gemini TTS failed, falling back to device: $detail');
        onTtsError?.call('$detail — falling back to device TTS');
        _preferDeviceAfterCloudFailure = true;
        await _pcmPlayer.stop();
      }
      return _playWithDeviceTts(
        speechText,
        preferThaiDeviceVoice: preferThaiDeviceVoice,
      );
    }

    if (useServerTts) {
      String? streamError;
      String? batchError;

      try {
        await _playWithStreamingTts(speechText, finishOnComplete: false);
        return true;
      } catch (e) {
        streamError = _formatTtsError(e);
        debugPrint('Streaming TTS clip failed, trying batch TTS: $streamError');
      }

      try {
        await _playWithBatchTts(speechText, finishOnComplete: false);
        return true;
      } catch (e, st) {
        batchError = _formatTtsError(e);
        debugPrint('Gemini TTS clip failed: $batchError');
        AppErrorReporter.report('tts_server', e, stack: st, detail: batchError);
      }

      onTtsError?.call(_buildServerTtsErrorMessage(streamError, batchError));
      return false;
    }

    return _playWithDeviceTts(
      speechText,
      preferThaiDeviceVoice: preferThaiDeviceVoice,
    );
  }

  Future<bool> _playWithDeviceTts(
    String text, {
    bool preferThaiDeviceVoice = false,
    bool switchLanguages = false,
  }) async {
    _speakingNotified = false;
    _markSpeaking();
    try {
      await _ttsService.speakHybrid(
        text,
        preferThaiDeviceVoice: preferThaiDeviceVoice,
        switchLanguages: switchLanguages,
      );
      return true;
    } catch (e, st) {
      debugPrint('Device TTS clip failed: $e');
      AppErrorReporter.report('tts_device', e, stack: st);
      return false;
    }
  }

  Future<void> _playWithWaveNet(String text) async {
    if (text.trim().isEmpty) return;

    final generation = ++_playbackGeneration;
    _speakingNotified = false;
    _markLoadingTts();

    final wav = await _cloudTts.synthesizeWaveNetWav(text);
    if (generation != _playbackGeneration) return;
    if (wav.isEmpty) {
      throw StateError('WaveNet returned no audio');
    }

    _markSpeaking();
    await _playBytes(wav);
  }

  /// Streams Cloud TTS PCM (pipelined phrase unary) into [PcmStreamPlayer].
  /// Falls back to full-utterance WAV if the stream path fails.
  Future<void> _playWithCloudTts(String text, {String? prompt}) async {
    if (text.trim().isEmpty) return;

    try {
      await _playWithCloudTtsStream(text, prompt: prompt);
      return;
    } catch (e) {
      debugPrint('Cloud TTS stream failed, trying unary WAV: $e');
    }

    final generation = ++_playbackGeneration;
    _speakingNotified = false;
    _markLoadingTts();

    final wav = await _cloudTts.synthesizeWav(text, prompt: prompt);
    if (generation != _playbackGeneration) return;
    if (wav.isEmpty) {
      throw StateError('Cloud TTS returned no audio');
    }

    _markSpeaking();
    await _playBytes(wav);
  }

  Future<void> _playWithCloudTtsGrpc(
    String text, {
    String? voice,
    String? prompt,
  }) async {
    if (text.trim().isEmpty) return;

    final generation = ++_playbackGeneration;
    _speakingNotified = false;
    _markLoadingTts();

    await _pcmPlayer.begin(
      sampleRate: CloudTtsGrpcService.pcmSampleRate,
      playbackRate: _playbackRate,
      onStart: () {
        if (generation != _playbackGeneration) return;
        _markSpeaking();
      },
    );

    var playedAny = false;
    try {
      await for (final pcmChunk in _cloudTtsGrpc.synthesizePcmStream(
        text,
        voice: voice,
        prompt: prompt,
      )) {
        if (generation != _playbackGeneration) {
          await _pcmPlayer.stop();
          return;
        }
        if (pcmChunk.isEmpty) continue;
        playedAny = true;
        _feedPcm(pcmChunk);
      }
    } catch (e) {
      await _pcmPlayer.stop();
      rethrow;
    }

    if (generation != _playbackGeneration) {
      await _pcmPlayer.stop();
      return;
    }

    if (!playedAny) {
      await _pcmPlayer.stop();
      throw StateError('Cloud TTS gRPC stream returned no audio');
    }

    _notifyPcmStreamEnded();
    await _pcmPlayer.end();
  }

  Future<void> _playWithCloudTtsStream(String text, {String? prompt}) async {
    final generation = ++_playbackGeneration;
    _speakingNotified = false;
    _markLoadingTts();

    await _pcmPlayer.begin(
      sampleRate: CloudTtsService.pcmSampleRate,
      playbackRate: _playbackRate,
      onStart: () {
        if (generation != _playbackGeneration) return;
        _markSpeaking();
      },
    );

    var playedAny = false;
    try {
      await for (final pcmChunk in _cloudTts.synthesizePcmStream(
        text,
        prompt: prompt,
      )) {
        if (generation != _playbackGeneration) {
          await _pcmPlayer.stop();
          return;
        }
        if (pcmChunk.isEmpty) continue;
        playedAny = true;
        _feedPcm(pcmChunk);
      }
    } catch (e) {
      await _pcmPlayer.stop();
      rethrow;
    }

    if (generation != _playbackGeneration) {
      await _pcmPlayer.stop();
      return;
    }

    if (!playedAny) {
      await _pcmPlayer.stop();
      throw StateError('Cloud TTS stream returned no audio');
    }

    _notifyPcmStreamEnded();
    await _pcmPlayer.end();
  }

  /// Streams PCM from Gemini directly into a single continuous native audio
  /// track (via [PcmStreamPlayer]). Feeding raw PCM gaplessly — instead of
  /// playing back-to-back WAV clips through audioplayers — removes the
  /// micro-stutters caused by reloading a new source between clips.
  Future<void> _playWithClientGeminiStream(
    String text, {
    TtsErrorCallback? onTtsError,
    String? prompt,
  }) async {
    if (text.trim().isEmpty) return;

    final generation = ++_playbackGeneration;
    _speakingNotified = false;
    _markLoadingTts();

    await _pcmPlayer.begin(
      sampleRate: GeminiTtsService.pcmSampleRate,
      playbackRate: _playbackRate,
      onStart: () {
        if (generation != _playbackGeneration) return;
        _markSpeaking();
      },
    );

    var playedAny = false;
    try {
      await for (final pcmChunk in _geminiTts.synthesizePcmStream(
        text,
        onStatus: onTtsError,
        prompt: prompt,
      )) {
        if (generation != _playbackGeneration) {
          await _pcmPlayer.stop();
          return;
        }
        if (pcmChunk.isEmpty) continue;
        playedAny = true;
        _feedPcm(pcmChunk);
      }
    } catch (e) {
      await _pcmPlayer.stop();
      rethrow;
    }

    if (generation != _playbackGeneration) {
      await _pcmPlayer.stop();
      return;
    }

    if (!playedAny) {
      await _pcmPlayer.stop();
      throw StateError('Gemini TTS returned no audio');
    }

    _notifyPcmStreamEnded();
    await _pcmPlayer.end();
  }

  String _formatClientGeminiFailure(Object error) {
    final raw = error.toString();
    // Already formatted by GeminiTtsService.describeTtsFailure / StateError.
    if (raw.contains('quota exceeded') ||
        raw.contains('model unavailable') ||
        raw.contains('returned no audio') ||
        raw.contains('returned empty stream') ||
        raw.contains('falling back to')) {
      return raw.replaceFirst(RegExp(r'^Bad state:\s*'), '');
    }
    return GeminiTtsService.describeTtsFailure(error);
  }

  void _setPhase(AudioPlaybackPhase phase) {
    _onPhaseChanged?.call(phase);
  }

  void _markLoadingTts() {
    _setPhase(AudioPlaybackPhase.loadingTts);
  }

  void _markSpeaking() {
    if (_speakingNotified) return;
    _speakingNotified = true;
    _setPhase(AudioPlaybackPhase.speaking);
  }

  Future<void> _playWithStreamingTts(
    String text, {
    bool finishOnComplete = true,
  }) async {
    if (text.trim().isEmpty) {
      if (finishOnComplete) _finishPlayback();
      return;
    }

    final generation = ++_playbackGeneration;
    var playedAny = false;

    _speakingNotified = false;
    _markLoadingTts();
    await for (final clip in _openAiTts.synthesizeTextStream(text)) {
      if (generation != _playbackGeneration) return;
      _markSpeaking();
      playedAny = true;
      await _playBytes(clip);
    }

    if (!playedAny) {
      throw StateError('Streaming TTS returned no audio chunks');
    }

    if (finishOnComplete) {
      _finishPlayback();
    }
  }

  Future<void> _playWithBatchTts(
    String text, {
    bool finishOnComplete = true,
  }) async {
    if (text.trim().isEmpty) {
      if (finishOnComplete) _finishPlayback();
      return;
    }

    _speakingNotified = false;
    _markLoadingTts();
    final clips = await _openAiTts.synthesizeText(text);
    if (clips.isEmpty) {
      if (finishOnComplete) _finishPlayback();
      return;
    }

    final generation = ++_playbackGeneration;
    for (var i = 0; i < clips.length; i++) {
      if (generation != _playbackGeneration) return;
      _markSpeaking();
      await _playBytes(clips[i]);
    }

    if (finishOnComplete) {
      _finishPlayback();
    }
  }

  /// Downloads every banked clip while the UI stays on "preparing", then
  /// plays them in order. Praise stays its own file so the closing sentence
  /// is not cut off when that short clip ends — the lesson result waits
  /// until the last clip finishes.
  ///
  /// On web, fetch+BytesSource needs Storage CORS and often fails in Chrome,
  /// so play the public MP3 URL in an audio element instead.
  Future<void> _playBankedUrls(List<String> urls) async {
    final generation = ++_playbackGeneration;
    _speakingNotified = false;
    _markLoadingTts();

    if (kIsWeb) {
      for (final url in urls) {
        if (generation != _playbackGeneration) return;
        await _playRemoteUrlClip(url, generation);
      }
      if (generation != _playbackGeneration) return;
      _finishPlayback();
      return;
    }

    final clips = await Future.wait(urls.map(_downloadAudio));
    if (generation != _playbackGeneration) return;

    final pieces = clips.map(_withoutId3v2).toList();
    for (final bytes in pieces) {
      if (generation != _playbackGeneration) return;
      await _playMpegClip(bytes, generation);
    }

    if (generation != _playbackGeneration) return;
    _finishPlayback();
  }

  Future<void> _playRemoteUrlClip(String url, int generation) async {
    final done = Completer<void>();
    _playbackDone = done;
    final started = DateTime.now();
    var playedRate = 1.0;
    final sub = _player.onPlayerComplete.listen((_) {
      if (DateTime.now().difference(started) <
          const Duration(milliseconds: 200)) {
        return;
      }
      if (!done.isCompleted) done.complete();
    });
    _completeSub = sub;

    try {
      await _applyPlaybackRate();
      await _player
          .play(UrlSource(url, mimeType: 'audio/mpeg'))
          .timeout(const Duration(seconds: 8));
      playedRate = await _applyPlaybackRate();
      if (generation != _playbackGeneration) return;
      _markSpeaking();
      Duration? duration;
      try {
        duration = await _player.getDuration().timeout(
          const Duration(seconds: 2),
        );
      } on TimeoutException {
        debugPrint('Banked URL duration timed out');
      }
      duration ??= const Duration(seconds: 12);
      final safety =
          _atPlaybackRate(duration, playedRate) + const Duration(seconds: 3);
      try {
        await done.future.timeout(safety);
      } on TimeoutException {
        debugPrint('Banked URL clip timed out');
        await _stopPlayerQuietly();
      }
    } finally {
      if (identical(_playbackDone, done)) _playbackDone = null;
      if (identical(_completeSub, sub)) {
        await sub.cancel();
        _completeSub = null;
      }
    }
  }

  Future<void> _playMpegClip(Uint8List bytes, int generation) async {
    final done = Completer<void>();
    _playbackDone = done;
    final started = DateTime.now();
    final length = _mpegDuration(bytes);
    var playedRate = 1.0;
    final sub = _player.onPlayerComplete.listen((_) {
      // Replacing the previous clip can emit a completion immediately.
      // Ignore that so the sentence after "Good!" still plays.
      final expected = _atPlaybackRate(length, playedRate);
      if (DateTime.now().difference(started) +
              const Duration(milliseconds: 250) <
          expected) {
        return;
      }
      if (!done.isCompleted) done.complete();
    });
    _completeSub = sub;

    try {
      await _applyPlaybackRate();
      await _player
          .play(BytesSource(bytes, mimeType: 'audio/mpeg'))
          .timeout(const Duration(seconds: 8));
      playedRate = await _applyPlaybackRate();
      if (generation != _playbackGeneration) return;
      _markSpeaking();
      final safety =
          _atPlaybackRate(length, playedRate) + const Duration(seconds: 3);
      try {
        await done.future.timeout(safety);
      } on TimeoutException {
        debugPrint('Banked clip completion timed out');
        await _stopPlayerQuietly();
      }
    } finally {
      if (identical(_playbackDone, done)) _playbackDone = null;
      if (identical(_completeSub, sub)) {
        await sub.cancel();
        _completeSub = null;
      }
    }
  }

  Duration _atPlaybackRate(Duration length, double rate) {
    if (rate <= 0 || rate == 1) return length;
    return Duration(microseconds: (length.inMicroseconds / rate).round());
  }

  /// Returns the rate actually applied. Falls back to 1.0 so a failed
  /// speed change cannot end the clip before the audio finishes.
  Future<double> _applyPlaybackRate() async {
    try {
      await _player.setPlaybackRate(_playbackRate);
      return _playbackRate;
    } catch (e) {
      debugPrint('Playback rate failed: $e');
      return 1;
    }
  }

  /// Playback length of a CBR MPEG frame stream. Used so a stale completion
  /// event cannot skip a clip that has not had time to finish.
  Duration _mpegDuration(Uint8List bytes) {
    var frames = 0;
    var samples = 0;
    var rate = 24000;
    var i = 0;
    while (i + 4 <= bytes.length) {
      if (bytes[i] != 0xFF || (bytes[i + 1] & 0xE0) != 0xE0) {
        i++;
        continue;
      }
      final header = _mpegHeader(bytes, i);
      if (header == null) break;
      frames++;
      samples += header.samplesPerFrame;
      rate = header.sampleRate;
      i += header.frameBytes;
    }
    if (frames == 0) {
      return Duration(milliseconds: (bytes.length * 1000 / 4000).ceil());
    }
    return Duration(milliseconds: (samples * 1000 / rate).ceil());
  }

  _MpegHeader? _mpegHeader(Uint8List bytes, int offset) {
    final b1 = bytes[offset + 1];
    final b2 = bytes[offset + 2];
    final version = (b1 >> 3) & 0x3;
    final layer = (b1 >> 1) & 0x3;
    final bitrateIndex = (b2 >> 4) & 0xF;
    final sampleIndex = (b2 >> 2) & 0x3;
    final padding = (b2 >> 1) & 0x1;
    // Layer bits 01 mean Layer III. Reserved version (01) is rejected above.
    if (version == 1 || layer != 1 || bitrateIndex == 0 || bitrateIndex == 15) {
      return null;
    }
    if (sampleIndex == 3) return null;
    const mpeg1Rates = [44100, 48000, 32000];
    const mpeg2Rates = [22050, 24000, 16000];
    const mpeg25Rates = [11025, 12000, 8000];
    final sampleRate = switch (version) {
      3 => mpeg1Rates[sampleIndex],
      2 => mpeg2Rates[sampleIndex],
      _ => mpeg25Rates[sampleIndex],
    };
    const mpeg1L3 = [
      0,
      32,
      40,
      48,
      56,
      64,
      80,
      96,
      112,
      128,
      160,
      192,
      224,
      256,
      320,
      0,
    ];
    const mpeg2L3 = [
      0,
      8,
      16,
      24,
      32,
      40,
      48,
      56,
      64,
      80,
      96,
      112,
      128,
      144,
      160,
      0,
    ];
    final bitrate = (version == 3 ? mpeg1L3 : mpeg2L3)[bitrateIndex] * 1000;
    if (bitrate == 0) return null;
    final samplesPerFrame = version == 3 ? 1152 : 576;
    final frameBytes = version == 3
        ? (144 * bitrate ~/ sampleRate) + padding
        : (72 * bitrate ~/ sampleRate) + padding;
    if (frameBytes < 4 || offset + frameBytes > bytes.length) return null;
    return _MpegHeader(frameBytes, sampleRate, samplesPerFrame);
  }

  Future<Uint8List> _downloadAudio(String url) async {
    final response = await Dio().get<List<int>>(
      url,
      options: Options(
        responseType: ResponseType.bytes,
        connectTimeout: const Duration(seconds: 10),
        sendTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 20),
      ),
    );
    final data = response.data;
    if (data == null || data.isEmpty) {
      throw StateError('Empty audio from $url');
    }
    return Uint8List.fromList(data);
  }

  /// Drops a leading ID3v2 tag so playback starts at the audio frames.
  Uint8List _withoutId3v2(Uint8List bytes) {
    if (bytes.length < 10 ||
        bytes[0] != 0x49 ||
        bytes[1] != 0x44 ||
        bytes[2] != 0x33) {
      return bytes;
    }
    final size = ((bytes[6] & 0x7f) << 21) |
        ((bytes[7] & 0x7f) << 14) |
        ((bytes[8] & 0x7f) << 7) |
        (bytes[9] & 0x7f);
    var start = 10 + size;
    if ((bytes[5] & 0x10) != 0) start += 10;
    if (start <= 0 || start >= bytes.length) return bytes;
    return Uint8List.sublistView(bytes, start);
  }

  /// Intro / pre-mic: BytesSource + focus first, then PCM. Avoids cold PCM
  /// "success with silence" on the first onboard line.
  Future<bool> _playWavBytesFirst(Uint8List wavBytes) async {
    try {
      await _claimPlaybackAudioFocus();
      _markSpeaking();
      await _playBytes(wavBytes);
      return true;
    } catch (e) {
      debugPrint('WAV BytesSource (preferred) failed: $e');
    }
    return _playWavViaPcm(wavBytes);
  }

  /// Post-mic default: PCM first — BytesSource often stays silent right after
  /// the recorder releases the audio session.
  Future<bool> _playWavPcmFirst(Uint8List wavBytes) async {
    final playedViaPcm = await _playWavViaPcm(wavBytes);
    if (playedViaPcm) return true;
    try {
      await _claimPlaybackAudioFocus();
      _markSpeaking();
      await _playBytes(wavBytes);
      return true;
    } catch (e) {
      debugPrint('WAV BytesSource fallback failed: $e');
      return false;
    }
  }

  /// Plays a bundled/prefetched WAV through [PcmStreamPlayer] (same native
  /// path as Cloud TTS). Returns false when the buffer isn't a usable WAV.
  Future<bool> _playWavViaPcm(Uint8List wavBytes) async {
    if (wavBytes.length < 44) return false;
    if (wavBytes[0] != 0x52 ||
        wavBytes[1] != 0x49 ||
        wavBytes[2] != 0x46 ||
        wavBytes[3] != 0x46) {
      return false;
    }

    final sampleRate =
        _wavSampleRate(wavBytes) ?? CloudTtsService.pcmSampleRate;
    final pcm = CloudTtsService.pcmFromWavOrPcm(wavBytes);
    if (pcm.isEmpty) return false;

    final generation = ++_playbackGeneration;
    _speakingNotified = false;
    _markLoadingTts();

    try {
      await _pcmPlayer.begin(
        sampleRate: sampleRate,
        playbackRate: _playbackRate,
        onStart: () {
          if (generation != _playbackGeneration) return;
          _markSpeaking();
        },
      );
      if (generation != _playbackGeneration) {
        await _pcmPlayer.stop();
        return true;
      }
      _feedPcm(pcm);
      _notifyPcmStreamEnded();
      await _pcmPlayer.end();
    } catch (e) {
      debugPrint('WAV→PCM playback failed: $e');
      await _pcmPlayer.stop();
      return false;
    }

    return generation == _playbackGeneration;
  }

  Future<void> _claimPlaybackAudioFocus() async {
    if (kIsWeb) return;
    try {
      await _player.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.gain).build(),
      );
    } catch (e) {
      debugPrint('Playback audio focus claim failed: $e');
    }
  }

  Future<void> _playBytes(Uint8List bytes) async {
    final generation = _playbackGeneration;
    final completer = Completer<void>();

    _completeSub = _player.onPlayerComplete.listen((_) {
      if (generation != _playbackGeneration) return;
      if (!completer.isCompleted) completer.complete();
    });

    var playedRate = 1.0;
    try {
      await _applyPlaybackRate();
      await _player
          .play(
            BytesSource(bytes, mimeType: _mimeTypeForAudioBytes(bytes)),
          )
          .timeout(const Duration(seconds: 8));
      playedRate = await _applyPlaybackRate();
      _scheduleBytesDurationFallback(bytes, generation, completer, playedRate);
    } catch (e) {
      await _completeSub?.cancel();
      _completeSub = null;
      rethrow;
    }

    final length = _mimeTypeForAudioBytes(bytes) == 'audio/mpeg'
        ? _mpegDuration(bytes)
        : _estimateWavDuration(bytes);
    final safety =
        _atPlaybackRate(length, playedRate) + const Duration(seconds: 3);
    try {
      await completer.future.timeout(safety);
    } on TimeoutException {
      debugPrint('Byte clip completion timed out');
      await _stopPlayerQuietly();
    }
    await _completeSub?.cancel();
    _completeSub = null;
  }

  Future<void> _stopPlayerQuietly() async {
    try {
      await _player.stop();
    } catch (e) {
      debugPrint('Player stop after timeout failed: $e');
    }
  }

  /// Web may not emit onPlayerComplete for BytesSource.
  void _scheduleBytesDurationFallback(
    Uint8List bytes,
    int generation,
    Completer<void> completer,
    double playedRate,
  ) {
    unawaited(() async {
      try {
        var duration = await _player.getDuration();
        duration ??= _estimateWavDuration(bytes);
        await Future<void>.delayed(
          _atPlaybackRate(duration, playedRate) +
              const Duration(milliseconds: 250),
        );
        if (generation != _playbackGeneration) return;
        if (!completer.isCompleted) {
          debugPrint('Audio playback completed via duration fallback');
          completer.complete();
        }
      } catch (e) {
        debugPrint('Audio duration fallback failed: $e');
        if (generation != _playbackGeneration) return;
        if (!completer.isCompleted) completer.complete();
      }
    }());
  }

  /// iOS/macOS write [BytesSource] to a temp file without an extension; AVPlayer
  /// needs a MIME type to decode bundled WAV/MP3 bytes.
  static String _mimeTypeForAudioBytes(Uint8List bytes) {
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46) {
      return 'audio/wav';
    }
    if (bytes.length >= 3 &&
        bytes[0] == 0x49 &&
        bytes[1] == 0x44 &&
        bytes[2] == 0x33) {
      return 'audio/mpeg';
    }
    if (bytes.length >= 2 && bytes[0] == 0xFF && (bytes[1] & 0xE0) == 0xE0) {
      return 'audio/mpeg';
    }
    return 'audio/wav';
  }

  int? _wavSampleRate(Uint8List bytes) {
    if (bytes.length < 28) return null;
    final sampleRate =
        bytes[24] | (bytes[25] << 8) | (bytes[26] << 16) | (bytes[27] << 24);
    return sampleRate > 0 ? sampleRate : null;
  }

  Duration _estimateWavDuration(Uint8List bytes) {
    if (bytes.length < 44) return const Duration(seconds: 5);

    final sampleRate = _wavSampleRate(bytes) ?? 0;
    final byteRate =
        bytes[28] | (bytes[29] << 8) | (bytes[30] << 16) | (bytes[31] << 24);

    if (byteRate > 0) {
      final dataSize = bytes.length - 44;
      final seconds = dataSize / byteRate;
      return Duration(milliseconds: (seconds * 1000).ceil());
    }

    if (sampleRate > 0) {
      final seconds = (bytes.length - 44) / (sampleRate * 2);
      return Duration(milliseconds: (seconds * 1000).ceil());
    }

    return const Duration(seconds: 10);
  }

  String _formatTtsError(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map) {
        final detail = data['detail'] ?? data['message'] ?? data['error'];
        if (detail != null) return detail.toString();
      }
      return error.message ?? error.toString();
    }
    return error.toString();
  }

  String _buildServerTtsErrorMessage(String? streamError, String? batchError) {
    final parts = <String>['Gemini TTS ล้มเหลว'];
    if (streamError != null) {
      parts.add('Stream: $streamError');
    }
    if (batchError != null) {
      parts.add('Batch: $batchError');
    }
    return parts.join('\n');
  }

  /// Builds TTS input: when hybrid mode is on, appends Thai translation after
  /// English (unless the text is already mixed like onboarding scripts).
  String _speechTextForTts(String? textEn, String? textTh) {
    final en = textEn?.trim() ?? '';
    if (!hybridTeacherSpeech) return en;
    if (en.isEmpty) return textTh?.trim() ?? '';
    if (_isAlreadyMixed(en)) return en;

    final th = textTh?.trim();
    if (th == null || th.isEmpty) return en;
    return '$en $th';
  }

  bool _isAlreadyMixed(String text) {
    final langs = TtsTextTokenizer.tokenize(text)
        .map((segment) => segment.languageCode)
        .toSet();
    return langs.length > 1;
  }

  Uint8List? _decodeBase64Audio(String? audioBase64) {
    if (audioBase64 == null || audioBase64.isEmpty) return null;
    try {
      return base64Decode(audioBase64);
    } catch (e) {
      debugPrint('Failed to decode audioBase64: $e');
      return null;
    }
  }

  void _finishPlayback() {
    _setPhase(AudioPlaybackPhase.idle);
    _onComplete?.call();
    _onComplete = null;
  }

  Future<void> stop({bool resetCloudTtsFallback = false}) async {
    _playbackGeneration++;
    _onComplete = null;
    _speakingNotified = false;
    final pending = _playbackDone;
    if (pending != null && !pending.isCompleted) pending.complete();
    _setPhase(AudioPlaybackPhase.idle);
    if (resetCloudTtsFallback) {
      resetSessionCloudTtsFallback();
    }
    await _completeSub?.cancel();
    _completeSub = null;
    await _player.stop();
    await _ttsService.stop();
    await _pcmPlayer.stop();
  }

  /// Short correct-answer chime (Emoji Speak / drills). Does not interrupt TTS.
  Future<void> playSuccessSfx() => playCorrectSuccessSfx(_sfxPlayer);

  /// Soft wrong-answer haptic (no sound).
  void playWrongWarningHapticCue() => playWrongWarningHaptic();

  Future<void> dispose() async {
    debugAudioSource.dispose();
    await stop();
    await _player.dispose();
    await _sfxPlayer.dispose();
  }
}

class _MpegHeader {
  const _MpegHeader(this.frameBytes, this.sampleRate, this.samplesPerFrame);

  final int frameBytes;
  final int sampleRate;
  final int samplesPerFrame;
}
