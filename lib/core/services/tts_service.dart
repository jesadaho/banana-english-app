import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';
import 'device_tts_voice.dart';
import 'tts_text_tokenizer.dart';

typedef TtsCompleteCallback = void Function();

/// Upper bound for one device utterance. iOS can leave `speak()` waiting
/// after the audio session was used by the mic, and the lesson close waits
/// on that future.
Duration deviceSpeechTimeout(String text) {
  final chars = text.trim().length;
  final ms = 5000 + chars * 120;
  if (ms < 8000) return const Duration(seconds: 8);
  if (ms > 30000) return const Duration(seconds: 30);
  return Duration(milliseconds: ms);
}

class TtsService {
  TtsService({SharedPreferences? preferences}) : _preferences = preferences;

  final SharedPreferences? _preferences;
  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;
  int _speakGeneration = 0;
  double _speechRate = 0.45;
  DeviceTtsVoice? _preferredEnglish;
  DeviceTtsVoice? _preferredThai;

  /// Android: one voice for the whole utterance (no th/en switching).
  bool get _useSingleVoiceUtterance => !kIsWeb && Platform.isAndroid;

  void bindPreferences(SharedPreferences preferences) {
    _loadPreferredVoices(preferences);
  }

  void setPreferredVoices(DeviceTtsVoicePreferences preferences) {
    _preferredEnglish = preferences.english;
    _preferredThai = preferences.thai;
  }

  void _loadPreferredVoices(SharedPreferences prefs) {
    _preferredEnglish = DeviceTtsVoice.fromStorageId(
      prefs.getString(AppConstants.deviceTtsVoiceEnKey),
    );
    _preferredThai = DeviceTtsVoice.fromStorageId(
      prefs.getString(AppConstants.deviceTtsVoiceThKey),
    );
  }

  Future<List<DeviceTtsVoice>> listDeviceVoices({String? localePrefix}) async {
    if (kIsWeb) return const [];

    await _init();
    try {
      final voices = await _tts.getVoices as List<dynamic>?;
      if (voices == null || voices.isEmpty) return const [];

      final prefix = localePrefix?.toLowerCase();
      final result = <DeviceTtsVoice>[];
      final seen = <String>{};

      for (final raw in voices) {
        if (raw is! Map) continue;
        final name = raw['name'] as String?;
        final locale = raw['locale'] as String?;
        if (name == null || locale == null) continue;
        if (prefix != null && !locale.toLowerCase().startsWith(prefix)) {
          continue;
        }
        final voice = DeviceTtsVoice(name: name, locale: locale);
        if (seen.add(voice.storageId)) {
          result.add(voice);
        }
      }

      result.sort((a, b) => a.displayLabel.compareTo(b.displayLabel));
      return result;
    } catch (e) {
      debugPrint('TTS: listDeviceVoices failed: $e');
      return const [];
    }
  }

  Future<void> previewVoice(DeviceTtsVoice voice, {required bool thai}) async {
    await _init();
    await _tts.stop();
    await _tts.setSpeechRate(_speechRate);
    await _tts.setVoice({'name': voice.name, 'locale': voice.locale});
    await _tts.setLanguage(voice.locale);
    await _tts.speak(thai ? 'สวัสดีครับ' : 'Hello, this is a voice preview.');
  }

  Future<void> setSpeechRate(double rate) async {
    _speechRate = rate;
    if (!_initialized) return;
    await _tts.setSpeechRate(rate);
  }

  Future<void> _init() async {
    if (_initialized) return;

    await _tts.setLanguage(TtsSegment.english);
    await _tts.setSpeechRate(_speechRate);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
    await _tts.awaitSpeakCompletion(true);

    if (!kIsWeb && Platform.isIOS) {
      await _tts.setSharedInstance(true);
      await _tts.setIosAudioCategory(
        IosTextToSpeechAudioCategory.playAndRecord,
        [
          IosTextToSpeechAudioCategoryOptions.defaultToSpeaker,
          IosTextToSpeechAudioCategoryOptions.allowBluetooth,
        ],
      );
    }

    if (_useSingleVoiceUtterance) {
      await _trySetAndroidEnglishVoice();
    }

    if (_preferences != null) {
      _loadPreferredVoices(_preferences);
    }

    _initialized = true;
  }

  Future<void> _applyVoiceForLanguage(String languageCode) async {
    final preferred =
        languageCode == TtsSegment.thai ? _preferredThai : _preferredEnglish;

    if (preferred != null) {
      try {
        await _tts.setVoice({
          'name': preferred.name,
          'locale': preferred.locale,
        });
        return;
      } catch (e) {
        debugPrint('TTS: preferred voice failed, falling back: $e');
      }
    }

    if (languageCode == TtsSegment.thai) {
      await _trySetAndroidThaiVoice();
    } else {
      await _trySetAndroidEnglishVoice();
    }
  }

  Future<void> _trySetAndroidThaiVoice() async {
    try {
      final voices = await _tts.getVoices as List<dynamic>?;
      if (voices == null || voices.isEmpty) return;

      final thVoices = voices.whereType<Map>().where((v) {
        final locale = (v['locale'] as String? ?? '').toLowerCase();
        return locale.startsWith('th');
      }).toList();

      if (thVoices.isEmpty) {
        debugPrint('TTS: no Thai voice found, using setLanguage(th-TH)');
        return;
      }

      final preferredPatterns = ['male', 'local', 'th-th'];
      for (final pattern in preferredPatterns) {
        final matches = thVoices.where(
          (v) => (v['name'] as String? ?? '').toLowerCase().contains(pattern),
        );
        if (matches.isNotEmpty) {
          final match = matches.first;
          await _tts.setVoice({
            'name': match['name'] as String,
            'locale': match['locale'] as String,
          });
          debugPrint('TTS: selected Thai voice: ${match['name']}');
          return;
        }
      }

      final fallback = thVoices.first;
      await _tts.setVoice({
        'name': fallback['name'] as String,
        'locale': fallback['locale'] as String,
      });
      debugPrint('TTS: selected Thai voice: ${fallback['name']}');
    } catch (e) {
      debugPrint('TTS: failed to set Thai voice: $e');
    }
  }

  Future<void> _trySetAndroidEnglishVoice() async {
    try {
      final voices = await _tts.getVoices as List<dynamic>?;
      if (voices == null || voices.isEmpty) return;

      final enVoices = voices
          .whereType<Map>()
          .where((v) =>
              (v['locale'] as String? ?? '').startsWith('en-') &&
              (v['name'] as String? ?? '').contains('local'))
          .toList();

      if (enVoices.isEmpty) return;

      final malePatterns = ['iol-local', 'iom-local', 'iob-local', 'male'];
      for (final pattern in malePatterns) {
        final matches = enVoices.where(
          (v) => (v['name'] as String? ?? '').contains(pattern),
        );
        if (matches.isNotEmpty) {
          final match = matches.first;
          await _tts.setVoice({
            'name': match['name'] as String,
            'locale': match['locale'] as String,
          });
          debugPrint('TTS: selected English voice: ${match['name']}');
          return;
        }
      }
    } catch (e) {
      debugPrint('TTS: failed to set English voice: $e');
    }
  }

  Future<void> _prepareAndroidSingleVoice(String languageCode) async {
    await _applyVoiceForLanguage(languageCode);
    await _tts.setLanguage(languageCode);
  }

  /// Speaks plain text. On Android, defaults to English single voice.
  Future<void> speak(
    String text, {
    TtsCompleteCallback? onComplete,
    bool preferThaiDeviceVoice = false,
    bool switchLanguages = false,
  }) async {
    await speakHybrid(
      text,
      onComplete: onComplete,
      preferThaiDeviceVoice: preferThaiDeviceVoice,
      switchLanguages: switchLanguages,
    );
  }

  /// Speaks mixed Thai/English text.
  ///
  /// When [switchLanguages] is true (or on iOS/web), tokenizes and switches
  /// th-TH / en-US voices per segment.
  ///
  /// Otherwise on Android, speaks the full string with one voice:
  /// - [preferThaiDeviceVoice] true → th-TH (lessons)
  /// - false → en-US (missions / default)
  Future<void> speakHybrid(
    String text, {
    TtsCompleteCallback? onComplete,
    bool preferThaiDeviceVoice = false,
    bool switchLanguages = false,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      onComplete?.call();
      return;
    }

    final generation = ++_speakGeneration;
    await _init();
    await _tts.stop();

    final useSingleVoice = _useSingleVoiceUtterance && !switchLanguages;
    if (useSingleVoice) {
      final languageCode =
          preferThaiDeviceVoice ? TtsSegment.thai : TtsSegment.english;
      await _prepareAndroidSingleVoice(languageCode);

      final completer = Completer<void>();
      await _speakSegment(
        TtsSegment(text: trimmed, languageCode: languageCode),
        generation: generation,
        skipLanguageSetup: true,
        onComplete: () {
          if (generation != _speakGeneration) return;
          if (!completer.isCompleted) completer.complete();
          onComplete?.call();
        },
      );
      if (generation != _speakGeneration) return;
      await _awaitSpeech(completer, trimmed);
      return;
    }

    final segments = TtsTextTokenizer.tokenize(trimmed);
    if (segments.isEmpty) {
      onComplete?.call();
      return;
    }

    for (var i = 0; i < segments.length; i++) {
      if (generation != _speakGeneration) return;

      final isLast = i == segments.length - 1;
      final completer = Completer<void>();

      await _speakSegment(
        segments[i],
        generation: generation,
        onComplete: isLast
            ? () {
                if (generation != _speakGeneration) return;
                if (!completer.isCompleted) completer.complete();
                onComplete?.call();
              }
            : () {
                if (generation != _speakGeneration) return;
                if (!completer.isCompleted) completer.complete();
              },
      );

      if (generation != _speakGeneration) return;
      await _awaitSpeech(completer, segments[i].text);
    }
  }

  Future<void> _awaitSpeech(Completer<void> completer, String text) async {
    try {
      await completer.future.timeout(deviceSpeechTimeout(text));
    } on TimeoutException {
      debugPrint('Device TTS completion timed out');
      await stop();
    }
  }

  Future<void> _speakSegment(
    TtsSegment segment, {
    required int generation,
    TtsCompleteCallback? onComplete,
    bool skipLanguageSetup = false,
  }) async {
    if (segment.text.trim().isEmpty) {
      if (generation == _speakGeneration) onComplete?.call();
      return;
    }

    if (generation != _speakGeneration) return;

    await _init();
    if (generation != _speakGeneration) return;

    await _tts.setSpeechRate(_speechRate);
    if (generation != _speakGeneration) return;

    if (!skipLanguageSetup) {
      await _applyVoiceForLanguage(segment.languageCode);
      await _tts.setLanguage(segment.languageCode);
      if (generation != _speakGeneration) return;
    }

    try {
      await _tts.speak(segment.text);
    } finally {
      if (generation == _speakGeneration) {
        onComplete?.call();
      }
    }
  }

  Future<void> stop() async {
    _speakGeneration++;
    await _tts.stop();
  }

  Future<void> dispose() async {
    await stop();
  }
}
