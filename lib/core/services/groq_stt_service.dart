import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../analytics/analytics_events.dart';
import '../analytics/analytics_service.dart';
import '../config/api_config.dart';
import '../config/runtime_keys.dart';
import 'audio_recording_service.dart';

/// Hybrid STT: records locally, transcribes via Groq Whisper API.
class GroqSttService {
  GroqSttService(
    this._recordingService, {
    required RuntimeKeys Function() keys,
    required Future<RuntimeKeys> Function() refreshKeys,
    required void Function(RuntimeKeys) persistKeys,
    required Dio bananaDio,
    required AnalyticsService analytics,
    required bool Function() forceGcpStt,
  })  : _keys = keys,
        _refreshKeys = refreshKeys,
        _persistKeys = persistKeys,
        _bananaDio = bananaDio,
        _analytics = analytics,
        _forceGcpStt = forceGcpStt;

  final AudioRecordingService _recordingService;
  final RuntimeKeys Function() _keys;
  final Future<RuntimeKeys> Function() _refreshKeys;
  final void Function(RuntimeKeys) _persistKeys;
  final Dio _bananaDio;
  final AnalyticsService _analytics;
  final bool Function() _forceGcpStt;

  static const _groqBaseUrl = 'https://api.groq.com/openai/v1';
  static const _whisperModel = 'whisper-large-v3-turbo';

  /// Base context that steers Whisper toward Thai-accented English.
  /// Avoid "Expect …" openers — Whisper often leaks them when audio is unclear.
  static const thaiAccentContext =
      'Thai learner practicing spoken English with a Thai accent.';

  /// Free Talk Easy/Balanced: do not lock Whisper to English — learner may
  /// code-switch. Keep short so it does not leak into the transcript.
  static const thaiEnglishMixContext =
      'Casual Thai and English mixed speech. Transcribe both languages as spoken.';

  /// Distinctive fragments from [buildPrompt] that Whisper may hallucinate.
  static final _promptLeakMarkers = <String>[
    'thai learner practicing',
    'thai accent',
    'thai-accented',
    'thai accented',
    'thai student practicing',
    'casual thai and english',
    'transcribe both languages',
    'expect thai',
    'expected words',
    'vocab hints',
    'likely phrase',
    'the learner will say',
    'target utterance',
    'practicing spoken english',
    'thai learner answering',
    'in thai or english',
    'spelling a name',
    'letter by letter',
  ];

  static const _englishStopWords = {
    'a',
    'an',
    'the',
    'is',
    'am',
    'are',
    'was',
    'were',
    'be',
    'been',
    'to',
    'of',
    'in',
    'on',
    'at',
    'it',
    'my',
    'me',
    'we',
    'you',
    'he',
    'she',
    'they',
    'this',
    'that',
    'and',
    'or',
    'but',
    'so',
    'for',
    'i',
    'im',
    "i'm",
  };

  /// Lighter Whisper bias for full-sentence recall (Daily Speak, etc.).
  static String minimalSentencePrompt(String targetEn) {
    final hints = _contentWordHints(targetEn);
    if (hints.isEmpty) return thaiAccentContext;
    return '$thaiAccentContext Key words: ${hints.join(', ')}.';
  }

  /// True when [text] looks like Whisper echoed the bias prompt, not speech.
  static bool looksLikePromptLeakage(String text) {
    final t = text.trim().toLowerCase();
    if (t.isEmpty) return false;
    for (final marker in _promptLeakMarkers) {
      if (t.contains(marker)) return true;
    }
    // Short scraps of the old/new bias opener ("Expect T", "Expect Thai").
    if (RegExp(r'^expect(\s+t(hai)?)?\.?$').hasMatch(t)) return true;
    return false;
  }

  /// Removes Whisper prompt-echo and low-confidence leading words.
  static String cleanTranscript(
    String raw, {
    List<SttWordResult> words = const [],
    String? likelyPhrase,
  }) {
    var text = stripLeadingPromptArtifacts(raw);
    if (words.isNotEmpty) {
      final trimmedWords = _trimLeadingHallucinatedWords(words);
      if (trimmedWords.length != words.length && trimmedWords.isNotEmpty) {
        text = trimmedWords.map((w) => w.word).join(' ');
      }
    }
    text = _stripDuplicateTargetPrefix(text, likelyPhrase);
    return text.trim();
  }

  /// Strips known prompt fragments Whisper often prepends on quiet recordings.
  static String stripLeadingPromptArtifacts(String text) {
    var result = text.trim();
    if (result.isEmpty) return result;

    var changed = true;
    while (changed) {
      changed = false;
      final lower = result.toLowerCase();

      for (final marker in _promptLeakMarkers) {
        if (lower.startsWith(marker)) {
          result = result.substring(marker.length).trimLeft();
          result = result.replaceFirst(RegExp(r'^[,.:\-–—\s]+'), '');
          changed = true;
          break;
        }
      }
      if (changed) continue;

      for (final fragment in _accentContextFragments) {
        if (lower.startsWith(fragment)) {
          result = result.substring(fragment.length).trimLeft();
          result = result.replaceFirst(RegExp(r'^[,.:\-–—\s]+'), '');
          changed = true;
          break;
        }
      }
      if (changed) continue;

      final labelMatch = RegExp(
        r'^(vocab hints|target utterance|key words|likely phrase)\s*:?\s*',
        caseSensitive: false,
      ).firstMatch(result);
      if (labelMatch != null) {
        result = result.substring(labelMatch.end).trimLeft();
        changed = true;
        continue;
      }

      final hintListMatch = RegExp(
        r"^[\w\s,'\-]+\.\s+",
        caseSensitive: false,
      ).firstMatch(result);
      if (hintListMatch != null &&
          hintListMatch.group(0)!.contains(',') &&
          hintListMatch.end < result.length) {
        result = result.substring(hintListMatch.end).trimLeft();
        changed = true;
      }
    }

    return result.trim();
  }

  static const _accentContextFragments = [
    'thai learner practicing spoken english with a thai accent',
    'practicing spoken english with a thai accent',
    'spoken english with a thai accent',
    'with a thai accent',
    'spoken english',
  ];

  static List<String> _contentWordHints(String phrase) {
    final seen = <String>{};
    final hints = <String>[];
    for (final raw
        in phrase.replaceAll(RegExp(r'[^\w\s-]'), ' ').split(RegExp(r'\s+'))) {
      final w = raw.trim();
      if (w.length < 3) continue;
      final key = w.toLowerCase();
      if (_englishStopWords.contains(key)) continue;
      if (!seen.add(key)) continue;
      hints.add(w);
      if (hints.length >= 5) break;
    }
    return hints;
  }

  static List<SttWordResult> _trimLeadingHallucinatedWords(
    List<SttWordResult> words,
  ) {
    if (words.length <= 1) return words;

    var start = 0;
    while (start < words.length - 1) {
      final w = words[start];
      final token = w.word.trim();
      final lower = token.toLowerCase();
      final atRecordingStart = (w.start ?? 0) < 0.25;
      final lowConfidence =
          w.segmentAvgLogprob != null && w.segmentAvgLogprob! < -0.55;
      final leakWord = _promptLeakMarkers.any(
        (m) => lower == m || lower.startsWith('$m '),
      );

      if (leakWord || (atRecordingStart && lowConfidence)) {
        start++;
        continue;
      }
      break;
    }

    return words.sublist(start);
  }

  static String _stripDuplicateTargetPrefix(String text, String? likelyPhrase) {
    final phrase = likelyPhrase?.trim();
    if (phrase == null || phrase.isEmpty) return text;

    final normalizedPhrase = _normalizeForPrefixCompare(phrase);
    final normalizedText = _normalizeForPrefixCompare(text);
    if (normalizedPhrase.isEmpty ||
        normalizedText.length <= normalizedPhrase.length) {
      return text;
    }

    if (!normalizedText.startsWith(normalizedPhrase)) return text;

    final remainder = normalizedText.substring(normalizedPhrase.length).trim();
    if (remainder.isEmpty) return text;

    // Only strip when the prefix looks like a duplicated echo, not real speech.
    if (normalizedText == '$normalizedPhrase $normalizedPhrase' ||
        normalizedText.startsWith('$normalizedPhrase $normalizedPhrase ')) {
      final words = text.split(RegExp(r'\s+'));
      final phraseWordCount =
          phrase.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
      if (words.length > phraseWordCount) {
        return words.sublist(phraseWordCount).join(' ');
      }
    }

    return text;
  }

  static String _normalizeForPrefixCompare(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// True when [value] is a single spoken word (hyphen OK), not a sentence.
  static bool isSingleWordTarget(String? value) {
    final t = value?.trim() ?? '';
    if (t.isEmpty) return false;
    return !RegExp(r'\s').hasMatch(t);
  }

  /// Max words for a turn [expectedSpeech] used as Whisper bias.
  /// Covers vocab, short phrases ("boarding pass"), and pattern drills.
  static const maxBiasWordCount = 10;

  /// True when [value] is a concrete speak-target worth biasing Whisper toward
  /// (1 word up to a short sentence). Open recall / empty → false.
  static bool isSttBiasTarget(String? value) {
    final t = value?.trim() ?? '';
    if (t.isEmpty) return false;
    if (t.length > 80) return false;
    final words = t.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty || words.length > maxBiasWordCount) return false;
    return true;
  }

  /// Short targets (≤4 words) get a stronger repeated Whisper prompt.
  static bool isShortPhraseTarget(String? value) {
    final t = value?.trim() ?? '';
    if (t.isEmpty) return false;
    final words = t.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    return words.isNotEmpty && words.length <= 4;
  }

  /// True when [value] is letter-spaced spelling, e.g. "M A Y A".
  static bool isNameSpellingTarget(String? value) {
    final t = value?.trim() ?? '';
    if (t.isEmpty) return false;
    final parts = t.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    return parts.length >= 2 &&
        parts.every((p) => RegExp(r'^[A-Za-z]$').hasMatch(p));
  }

  /// Whisper bias for spelling a name letter by letter.
  static String nameSpellingPrompt(String letters) {
    final spaced = letters.trim();
    return '$thaiAccentContext Spelling a name letter by letter. Letters: $spaced.';
  }

  /// Builds a Whisper [prompt] from expected lesson/game vocabulary.
  ///
  /// Whisper uses this as a soft bias (first ~224 tokens) — keep it short.
  static String buildPrompt({
    Iterable<String> expectedWords = const [],
    String? likelyPhrase,
  }) {
    final words = <String>[];
    final seen = <String>{};
    for (final raw in expectedWords) {
      final w = raw.trim();
      if (w.isEmpty) continue;
      final key = w.toLowerCase();
      if (!seen.add(key)) continue;
      words.add(w);
      if (words.length >= 24) break;
    }

    final buf = StringBuffer(thaiAccentContext);
    final phrase = likelyPhrase?.trim();
    final phraseWordCount = phrase == null
        ? 0
        : phrase.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
    final isLongSentence = phraseWordCount > 4;

    if (words.isNotEmpty && !isLongSentence) {
      buf.write(' Vocab hints: ${words.join(', ')}.');
    } else if (isLongSentence && phrase != null) {
      final hints = _contentWordHints(phrase);
      if (hints.isNotEmpty) {
        buf.write(' Key words: ${hints.join(', ')}.');
      }
    }

    if (phrase != null && phrase.isNotEmpty) {
      if (isShortPhraseTarget(phrase)) {
        // Stronger bias for vocab / short พูดตาม turns (1–4 words).
        buf.write(' Target utterance: $phrase. $phrase. $phrase.');
      } else if (!isLongSentence) {
        buf.write(' Target utterance: $phrase.');
      }
    }
    return buf.toString();
  }

  /// [shareAudioSession]: see [AudioRecordingService.start] (Live Talk).
  Future<void> startListening({bool shareAudioSession = false}) {
    return _recordingService.start(shareAudioSession: shareAudioSession);
  }

  /// Stops recording and transcribes. Pass [expectedWords] / [likelyPhrase]
  /// (or a full [prompt]) so Whisper biases toward lesson vocabulary.
  ///
  /// [language] is an ISO-639-1 code (`en`, `th`, …). Pass `null` to let
  /// Whisper auto-detect (needed for Thai/English code-switch).
  Future<String> stopAndTranscribe({
    String? prompt,
    Iterable<String> expectedWords = const [],
    String? likelyPhrase,
    String? language = 'en',
  }) async {
    final result = await stopAndTranscribeVerbose(
      prompt: prompt,
      expectedWords: expectedWords,
      likelyPhrase: likelyPhrase,
      language: language,
    );
    return result.text;
  }

  /// Verbose Whisper transcription with per-word timestamps and logprobs
  /// (used for simulation mission pronunciation scoring).
  Future<SttVerboseResult> stopAndTranscribeVerbose({
    String? prompt,
    Iterable<String> expectedWords = const [],
    String? likelyPhrase,
    String? language = 'en',
    String sttSource = 'app',
  }) async {
    final result = await _stopAndTranscribeVerbose(
      prompt: prompt,
      expectedWords: expectedWords,
      likelyPhrase: likelyPhrase,
      language: language,
      sttSource: sttSource,
    );
    // Denominator for the STT error rate (ok + stt_error + stt_skipped).
    unawaited(
      _analytics.log(AnalyticsEvents.sttOk, {
        AnalyticsParams.source: sttSource,
        ..._takeParams(),
      }).catchError((_) {}),
    );
    return result;
  }

  /// Audio length / loudness of the last take, for STT analytics.
  Map<String, Object> _takeParams() {
    final duration = _recordingService.lastRecordingDuration;
    final peak = _recordingService.lastRecordingPeakDb;
    return {
      if (duration != null) AnalyticsParams.audioMs: duration.inMilliseconds,
      if (peak != null) AnalyticsParams.peakDb: peak.round(),
    };
  }

  Future<SttVerboseResult> _stopAndTranscribeVerbose({
    String? prompt,
    Iterable<String> expectedWords = const [],
    String? likelyPhrase,
    String? language = 'en',
    String sttSource = 'app',
  }) async {
    final audioBytes = await _recordingService.stop();
    final filename = _recordingService.lastRecordingFilename;
    final forceGcp = _forceGcpStt();
    final keys = _keys();

    if (audioBytes == null || audioBytes.isEmpty) {
      throw _fail(
        _recordFailedMessage,
        errorType: 'unknown',
        provider: forceGcp ? 'gcp' : 'groq',
        source: sttSource,
        keyId: keys.groqKeyId,
      );
    }

    final peakDb = _recordingService.lastRecordingPeakDb;
    final floorDb = _recordingService.lastRecordingFloorDb;
    final samples = _recordingService.lastRecordingAmplitudeSamples;
    final duration = _recordingService.lastRecordingDuration;
    debugPrint(
      'STT level: peak=$peakDb floor=$floorDb samples=$samples '
      'durationMs=${duration?.inMilliseconds} bytes=${audioBytes.length}',
    );
    if (looksLikeNoSpeechRecording(
      duration: duration,
      amplitudeSamples: samples,
      peakDb: peakDb,
      floorDb: floorDb,
      audioByteLength: audioBytes.length,
    )) {
      unawaited(
        _analytics.log(AnalyticsEvents.sttSkipped, {
          AnalyticsParams.source: sttSource,
          AnalyticsParams.reason: (duration != null &&
                  duration < _minSpeechDuration)
              ? 'too_short'
              : 'silent',
          ..._takeParams(),
        }).catchError((_) {}),
      );
      throw _fail(
        _noSpeechMessage,
        errorType: 'no_speech',
        provider: forceGcp ? 'gcp' : 'groq',
        source: sttSource,
        keyId: keys.groqKeyId,
        log: false,
      );
    }

    if (forceGcp || keys.sttFallback == 'gcp' || !_hasGroqKey(keys)) {
      return _transcribeWithGcp(
        audioBytes,
        filename: filename,
        language: language,
        source: sttSource,
        didFallback: !forceGcp,
        forcedDebug: forceGcp,
      );
    }

    final effectivePrompt = (prompt != null && prompt.trim().isNotEmpty)
        ? prompt.trim()
        : buildPrompt(
            expectedWords: expectedWords,
            likelyPhrase: likelyPhrase,
          );

    try {
      return await _transcribeVerboseWithGroq(
        audioBytes,
        filename: filename,
        prompt: effectivePrompt,
        likelyPhrase: likelyPhrase,
        language: language,
        source: sttSource,
      );
    } on SttException catch (error) {
      final classified = error.kind;
      if (classified == 'rate_limited' ||
          classified == 'http_5xx' ||
          classified == 'timeout') {
        await _reportGroqHealth(keys.groqKeyId, error.statusCode);
        final retried = await _retryGroqOrGcp(
          audioBytes,
          filename: filename,
          prompt: effectivePrompt,
          likelyPhrase: likelyPhrase,
          language: language,
          source: sttSource,
        );
        if (retried != null) return retried;
      }
      rethrow;
    }
  }

  Future<SttVerboseResult> _transcribeVerboseWithGroq(
    Uint8List audioBytes, {
    required String filename,
    required String prompt,
    String? likelyPhrase,
    String? language = 'en',
    String responseFormat = 'verbose_json',
    String source = 'app',
  }) async {
    final apiKey = _keys().groqApiKey?.trim();
    if (apiKey == null || apiKey.isEmpty) {
      throw _fail(
        _notReadyMessage,
        errorType: 'auth',
        provider: 'groq',
        source: source,
      );
    }

    final dio = Dio(
      BaseOptions(
        baseUrl: _groqBaseUrl,
        connectTimeout:
            const Duration(milliseconds: ApiConfig.connectTimeoutMs),
        receiveTimeout:
            const Duration(milliseconds: ApiConfig.whisperTimeoutMs),
        headers: {
          'Authorization': 'Bearer $apiKey',
        },
      ),
    );

    FormData form({String? withPrompt, String format = 'verbose_json'}) =>
        FormData.fromMap({
          'file': MultipartFile.fromBytes(
            audioBytes,
            filename: filename,
          ),
          'model': _whisperModel,
          if (language != null && language.isNotEmpty) 'language': language,
          if (withPrompt != null && withPrompt.isNotEmpty) 'prompt': withPrompt,
          'response_format': format,
          if (format == 'verbose_json') 'timestamp_granularities[]': 'word',
        });

    // On silent audio Whisper echoes the prompt; without one it returns
    // nothing (or a stock filler like "Thank you").
    Future<Map<String, dynamic>?> promptless() => dio
        .post<Map<String, dynamic>>(
          '/audio/transcriptions',
          data: form(format: 'verbose_json'),
        )
        .then<Map<String, dynamic>?>((r) => r.data)
        .catchError((Object _) => null);

    try {
      final response = await dio.post<Map<String, dynamic>>(
        '/audio/transcriptions',
        data: form(withPrompt: prompt, format: responseFormat),
      );

      final text = response.data?['text'] as String?;
      if (text == null || text.trim().isEmpty) {
        throw _fail(
          _noSpeechMessage,
          errorType: 'no_speech',
          provider: 'groq',
          source: source,
          reason: 'empty_text',
        );
      }
      if (_looksLikeNoSpeech(response.data ?? {})) {
        throw _fail(
          _noSpeechMessage,
          errorType: 'no_speech',
          provider: 'groq',
          source: source,
          reason: 'whisper_no_speech',
        );
      }
      final trimmed = text.trim();
      final words = _parseVerboseWords(response.data ?? {});
      final cleaned = cleanTranscript(
        trimmed,
        words: words,
        likelyPhrase: likelyPhrase,
      );
      if (cleaned.isEmpty ||
          looksLikePromptLeakage(cleaned) ||
          looksLikeSilenceHallucination(
            cleaned,
            likelyPhrase: likelyPhrase,
          )) {
        throw _fail(
          _noSpeechMessage,
          errorType: 'no_speech',
          provider: 'groq',
          source: source,
          reason: cleaned.isEmpty
              ? 'cleaned_empty'
              : looksLikePromptLeakage(cleaned)
                  ? 'prompt_leak'
                  : 'hallucination',
        );
      }
      if (prompt.trim().isNotEmpty && _isDrawnFromPrompt(cleaned, prompt)) {
        final plain = await promptless();
        if (plain != null && _promptlessHeardNothing(plain, cleaned)) {
          throw _fail(
            _noSpeechMessage,
            errorType: 'no_speech',
            provider: 'groq',
            source: source,
            reason: 'prompt_echo',
          );
        }
      }

      final cleanedWords =
          words.isNotEmpty ? _trimLeadingHallucinatedWords(words) : words;
      return SttVerboseResult(text: cleaned, words: cleanedWords);
    } on DioException catch (e) {
      debugPrint('Groq Whisper error: ${e.message}');
      throw _exceptionFromDio(e, provider: 'groq', source: source);
    } on SttException {
      rethrow;
    } catch (e) {
      throw SttException(_genericMessage, kind: 'unknown');
    }
  }

  static const _silencePeakDb = -45.0;
  static const _minSpeechDuration = Duration(milliseconds: 400);
  static const _noAmplitudeSkipDuration = Duration(milliseconds: 800);
  static const _flatAmbientPeakDb = -26.0;
  static const _flatAmbientRangeDb = 10.0;
  static const _tinyAudioBytes = 1200;
  static const _noSpeechMessage = 'ไม่ได้ยินเสียง — ลองพูดอีกครั้ง';

  /// Local gate before Groq/GCP: skip the network when the take had no speech.
  static bool looksLikeNoSpeechRecording({
    required Duration? duration,
    required int amplitudeSamples,
    required double? peakDb,
    required double? floorDb,
    int audioByteLength = 0,
  }) {
    if (audioByteLength > 0 && audioByteLength < _tinyAudioBytes) return true;
    if (duration != null && duration < _minSpeechDuration) return true;
    if (peakDb != null) {
      if (peakDb < _silencePeakDb) return true;
      final floor = floorDb ?? peakDb;
      final range = peakDb - floor;
      if (peakDb < _flatAmbientPeakDb && range < _flatAmbientRangeDb) {
        return true;
      }
      return false;
    }
    return amplitudeSamples < 2 &&
        duration != null &&
        duration < _noAmplitudeSkipDuration;
  }

  static const _recordFailedMessage =
      'บันทึกเสียงไม่สำเร็จ — กดค้างไมค์ให้นานขึ้น หรือลองเลือก Hint';
  static const _notReadyMessage = 'ระบบฟังเสียงยังไม่พร้อม ลองอีกครั้ง';
  static const _busyMessage = 'ระบบฟังเสียงหนาแน่น ลองอีกครั้ง';
  static const _timeoutMessage = 'ฟังเสียงไม่ทัน ลองอีกครั้ง';
  static const _genericMessage = 'ฟังเสียงไม่สำเร็จ ลองอีกครั้ง';

  bool get isConfigured => _forceGcpStt() || _keys().isSttConfigured;

  bool _hasGroqKey(RuntimeKeys keys) =>
      keys.groqApiKey != null && keys.groqApiKey!.trim().isNotEmpty;

  Future<SttVerboseResult?> _retryGroqOrGcp(
    Uint8List audioBytes, {
    required String filename,
    required String prompt,
    String? likelyPhrase,
    String? language,
    required String source,
  }) async {
    try {
      final next = await _refreshKeys();
      _persistKeys(next);
      if (_hasGroqKey(next)) {
        return await _transcribeVerboseWithGroq(
          audioBytes,
          filename: filename,
          prompt: prompt,
          likelyPhrase: likelyPhrase,
          language: language,
          source: source,
        );
      }
    } catch (e) {
      debugPrint('Groq STT key refresh failed: $e');
    }
    // Recordings are WAV now; the server also decodes older M4A via Speech v2.
    try {
      return await _transcribeWithGcp(
        audioBytes,
        filename: filename,
        language: language,
        source: source,
        didFallback: true,
        forcedDebug: false,
      );
    } on SttException catch (e) {
      // GCP heard silence: say so, not "busy" from the Groq error.
      if (e.kind == 'no_speech') rethrow;
      debugPrint('GCP STT fallback failed: $e');
      return null;
    } catch (e) {
      debugPrint('GCP STT fallback failed: $e');
      return null;
    }
  }

  Future<SttVerboseResult> _transcribeWithGcp(
    Uint8List audioBytes, {
    required String filename,
    String? language,
    required String source,
    required bool didFallback,
    required bool forcedDebug,
  }) async {
    try {
      debugPrint(
        'GCP STT upload $filename ${audioBytes.length}b lang=$language '
        'fallback=$didFallback forced=$forcedDebug',
      );
      final form = FormData.fromMap({
        'file': MultipartFile.fromBytes(audioBytes, filename: filename),
        if (language != null && language.isNotEmpty) 'language': language,
      });
      final response = await _bananaDio.post<Map<String, dynamic>>(
        '/api/v2/stt/transcribe',
        data: form,
      );
      final text = (response.data?['text'] as String?)?.trim() ?? '';
      if (text.isEmpty ||
          looksLikeSilenceHallucination(text, trustShortReplies: true)) {
        throw _fail(
          text.isEmpty
              ? 'GCP STT empty transcript ($filename ${audioBytes.length}b)'
              : _noSpeechMessage,
          errorType: 'no_speech',
          reason: text.isEmpty ? 'gcp_empty' : 'gcp_hallucination',
          provider: 'gcp',
          source: source,
          didFallback: didFallback,
          forcedDebug: forcedDebug,
        );
      }
      if (didFallback || forcedDebug) {
        unawaited(
          _analytics.log(AnalyticsEvents.sttFallbackUsed, {
            AnalyticsParams.provider: 'gcp',
            AnalyticsParams.source: source,
            AnalyticsParams.didFallback: didFallback,
            AnalyticsParams.forcedDebug: forcedDebug,
          }).catchError((_) {}),
        );
      }
      return SttVerboseResult(text: text);
    } on SttException {
      rethrow;
    } on DioException catch (e) {
      debugPrint('GCP STT Dio error: ${e.response?.statusCode} ${e.response?.data}');
      throw _exceptionFromDio(
        e,
        provider: 'gcp',
        source: source,
        didFallback: didFallback,
        forcedDebug: forcedDebug,
        log: true,
      );
    } catch (e) {
      debugPrint('GCP STT error: $e');
      throw _fail(
        'GCP STT: $e',
        errorType: 'unknown',
        provider: 'gcp',
        source: source,
        didFallback: didFallback,
        forcedDebug: forcedDebug,
      );
    }
  }

  Future<void> _reportGroqHealth(String? keyId, int? statusCode) async {
    final id = keyId?.trim();
    if (id == null || id.isEmpty || statusCode == null) return;
    try {
      await _bananaDio.post<void>(
        '/api/v2/stt/groq-key-health',
        data: {'keyId': id, 'statusCode': statusCode},
      );
    } catch (e) {
      debugPrint('Groq key health report failed: $e');
    }
  }

  SttException _exceptionFromDio(
    DioException e, {
    required String provider,
    String source = 'app',
    bool didFallback = false,
    bool forcedDebug = false,
    bool log = true,
  }) {
    final status = e.response?.statusCode;
    final kind = _classifyDio(e);
    // Keep GCP server detail in logs/analytics only — never in the snackbar.
    final gcpDetail = provider == 'gcp' ? _dioServerMessage(e) : null;
    if (gcpDetail != null && gcpDetail.isNotEmpty) {
      debugPrint('GCP STT detail: $gcpDetail');
    }
    final message = switch (kind) {
      'rate_limited' => _busyMessage,
      'timeout' => _timeoutMessage,
      'auth' => _notReadyMessage,
      'no_speech' => _noSpeechMessage,
      _ => _genericMessage,
    };
    if (log) {
      _logError(
        errorType: kind,
        provider: provider,
        source: source,
        statusCode: status,
        keyId: _keys().groqKeyId,
        didFallback: didFallback,
        forcedDebug: forcedDebug,
      );
    }
    return SttException(message, kind: kind, statusCode: status);
  }

  String? _dioServerMessage(DioException e) {
    final data = e.response?.data;
    String? server;
    if (data is Map) {
      final raw = data['message'];
      if (raw is String && raw.trim().isNotEmpty) {
        server = raw.trim();
      } else if (raw is List && raw.isNotEmpty) {
        server = raw.first.toString().trim();
      }
    } else if (data is String && data.trim().isNotEmpty) {
      server = data.trim();
    }
    final status = e.response?.statusCode;
    final parts = <String>[
      'GCP STT failed',
      if (status != null) 'HTTP $status',
      if (server != null && server.isNotEmpty) server,
    ];
    if (parts.length < 2 && (e.message ?? '').isNotEmpty) {
      parts.add(e.message!);
    }
    final text = parts.join(' · ');
    return text.length <= 280 ? text : '${text.substring(0, 277)}...';
  }

  String _classifyDio(DioException e) {
    final status = e.response?.statusCode ?? 0;
    final raw = '${e.message} ${e.response?.data}'.toLowerCase();
    if (status == 429 || raw.contains('rate limit')) return 'rate_limited';
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return 'timeout';
    }
    if (status == 401 || status == 403) return 'auth';
    if (status >= 500) return 'http_5xx';
    if (status >= 400) return 'http_4xx';
    return 'unknown';
  }

  SttException _fail(
    String message, {
    required String errorType,
    required String provider,
    required String source,
    String? keyId,
    int? statusCode,
    bool didFallback = false,
    bool forcedDebug = false,
    bool log = true,
    String? reason,
  }) {
    if (log) {
      _logError(
        errorType: errorType,
        provider: provider,
        source: source,
        statusCode: statusCode,
        keyId: keyId ?? _keys().groqKeyId,
        didFallback: didFallback,
        forcedDebug: forcedDebug,
        reason: reason,
      );
    }
    return SttException(message, kind: errorType, statusCode: statusCode);
  }

  void _logError({
    required String errorType,
    required String provider,
    required String source,
    int? statusCode,
    String? keyId,
    bool didFallback = false,
    bool forcedDebug = false,
    String? reason,
  }) {
    unawaited(
      _analytics.log(AnalyticsEvents.sttError, {
        AnalyticsParams.errorType: errorType,
        if (reason != null) AnalyticsParams.reason: reason,
        ..._takeParams(),
        AnalyticsParams.provider: provider,
        AnalyticsParams.source: source,
        if (statusCode != null) AnalyticsParams.statusCode: statusCode,
        if (keyId != null && keyId.isNotEmpty) AnalyticsParams.keyId: keyId,
        AnalyticsParams.didFallback: didFallback,
        AnalyticsParams.forcedDebug: forcedDebug,
      }).catchError((_) {}),
    );
  }

  /// Peak level at which a short polite reply counts as real speech.
  static const _shortReplySpeechPeakDb = -26.0;

  /// Polite short replies Whisper also invents on silence. Kept when the
  /// lesson expects them, the take was loud, or GCP heard them.
  static const _politeShortReplies = {
    'thank you',
    'thanks',
    'thank you very much',
    'thank you so much',
    'bye',
    'bye bye',
    'goodbye',
  };

  /// Real answers that Whisper also invents on silence ("Thank you" in a
  /// lesson, "Music" for 🎧 in Emoji Speak). Kept when the lesson expects
  /// them, the take was loud, or GCP heard them.
  static const _answerableFillers = {
    'music',
    'subtitles',
    ..._politeShortReplies,
  };

  static final _silenceFillers = {
    '',
    'you',
    ..._answerableFillers,
    'thank you for watching',
    'thanks for watching',
    'so',
    'oh',
    'uh',
    'um',
    'hmm',
    // Common Whisper silence / noise hallucinations (not learner speech).
    'i m not sure what i m saying',
    'im not sure what im saying',
    'i am not sure what i am saying',
    'i m not sure what to say',
    'im not sure what to say',
    'i am not sure what to say',
    'i don t know what to say',
    'i dont know what to say',
    'subtitle',
  };

  /// True when Whisper invented a stock filler on quiet / noisy audio.
  /// Seen in Foundation Conversation as a fake learner bubble, e.g.
  /// "I'm not sure what I'm saying".
  ///
  /// "Thank you" / "Bye" are real answers too: they are kept when
  /// they equal [likelyPhrase] or one whole [expectedWords] item, when [peakDb] says the
  /// take was loud enough to be speech, or when [trustShortReplies] (GCP,
  /// which does not invent them on silence).
  static bool looksLikeSilenceHallucination(
    String text, {
    String? likelyPhrase,
    Iterable<String> expectedWords = const [],
    double? peakDb,
    bool trustShortReplies = false,
  }) {
    final plain = _plainWords(text).join(' ');
    if (plain.isEmpty) return false;
    if (_answerableFillers.contains(plain)) {
      if (trustShortReplies) return false;
      if (peakDb != null && peakDb >= _shortReplySpeechPeakDb) return false;
      // Whole phrase or one whole expected item only: hearing just "so"
      // must not pass because the target is "Thank you so much".
      final expected = [likelyPhrase ?? '', ...expectedWords]
          .map((e) => _plainWords(e).join(' '))
          .where((e) => e.isNotEmpty);
      return !expected.contains(plain);
    }
    if (_silenceFillers.contains(plain)) return true;
    // Slightly longer variants that still start with the known filler.
    return plain.startsWith('i m not sure what i m saying') ||
        plain.startsWith('im not sure what im saying') ||
        plain.startsWith('i am not sure what i am saying') ||
        plain.startsWith('i m not sure what to say') ||
        plain.startsWith('im not sure what to say');
  }

  /// Letters remain after punctuation is stripped. Thai counts; a latin-only
  /// strip used to treat "สวัสดี" as silence and discard the transcript.
  static bool containsSpokenTokens(String text) => _plainWords(text).isNotEmpty;

  static List<String> _plainWords(String text) => text
      .toLowerCase()
      .replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ')
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();

  /// Every word of [transcript] also appears in [prompt] (possible echo).
  static bool _isDrawnFromPrompt(String transcript, String prompt) {
    final words = _plainWords(transcript);
    if (words.isEmpty) return true;
    final promptWords = _plainWords(prompt).toSet();
    return words.every(promptWords.contains);
  }

  /// The promptless pass found no speech, while the prompted pass produced
  /// [prompted] — i.e. the prompted text was an echo of the prompt.
  static bool _promptlessHeardNothing(
    Map<String, dynamic> data,
    String prompted,
  ) {
    final plain = _plainWords(data['text'] as String? ?? '').join(' ');
    if (plain == _plainWords(prompted).join(' ')) return false;
    return _silenceFillers.contains(plain) || _looksLikeNoSpeech(data);
  }

  /// True when every Whisper segment is probably silence.
  static bool _looksLikeNoSpeech(Map<String, dynamic> data) {
    final segments = data['segments'] as List<dynamic>?;
    if (segments == null || segments.isEmpty) return false;
    for (final raw in segments) {
      if (raw is! Map<String, dynamic>) return false;
      final noSpeech = (raw['no_speech_prob'] as num?)?.toDouble();
      if (noSpeech == null) return false;
      final logprob = (raw['avg_logprob'] as num?)?.toDouble() ?? 0;
      final silent = noSpeech >= 0.7 || (noSpeech >= 0.5 && logprob < -0.8);
      if (!silent) return false;
    }
    return true;
  }

  List<SttWordResult> _parseVerboseWords(Map<String, dynamic> data) {
    final segments = data['segments'] as List<dynamic>?;
    if (segments == null || segments.isEmpty) return const [];

    final words = <SttWordResult>[];
    for (final rawSegment in segments) {
      if (rawSegment is! Map<String, dynamic>) continue;
      final segmentLogprob = (rawSegment['avg_logprob'] as num?)?.toDouble();
      final segmentWords = rawSegment['words'] as List<dynamic>?;
      if (segmentWords != null && segmentWords.isNotEmpty) {
        for (final rawWord in segmentWords) {
          if (rawWord is! Map<String, dynamic>) continue;
          final word = rawWord['word'] as String?;
          if (word == null || word.trim().isEmpty) continue;
          words.add(
            SttWordResult(
              word: word.trim(),
              start: (rawWord['start'] as num?)?.toDouble(),
              end: (rawWord['end'] as num?)?.toDouble(),
              segmentAvgLogprob: segmentLogprob,
            ),
          );
        }
        continue;
      }

      final segmentText = rawSegment['text'] as String? ?? '';
      for (final token in segmentText.split(RegExp(r'\s+'))) {
        final w = token.trim();
        if (w.isEmpty) continue;
        words.add(
          SttWordResult(
            word: w,
            start: (rawSegment['start'] as num?)?.toDouble(),
            end: (rawSegment['end'] as num?)?.toDouble(),
            segmentAvgLogprob: segmentLogprob,
          ),
        );
      }
    }
    return words;
  }

  Future<void> dispose() async {
    await _recordingService.dispose();
  }
}

class SttVerboseResult {
  const SttVerboseResult({
    required this.text,
    this.words = const [],
  });

  final String text;
  final List<SttWordResult> words;
}

class SttWordResult {
  const SttWordResult({
    required this.word,
    this.start,
    this.end,
    this.segmentAvgLogprob,
  });

  final String word;
  final double? start;
  final double? end;
  final double? segmentAvgLogprob;
}

class SttException implements Exception {
  SttException(this.message, {this.kind = 'unknown', this.statusCode});
  final String message;
  final String kind;
  final int? statusCode;

  @override
  String toString() => message;
}
