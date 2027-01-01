import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../analytics/analytics_events.dart';
import '../analytics/analytics_service.dart';
import '../config/api_config.dart';
import '../config/runtime_keys.dart';
import 'audio_recording_service.dart';
import 'ios_speech_stt.dart';

/// Hybrid STT: records locally, transcribes via Groq Whisper API.
/// One Groq failure goes straight to GCP. The take is not sent to Groq again.
class GroqSttService {
  GroqSttService(
    this._recordingService, {
    required RuntimeKeys Function() keys,
    required Dio bananaDio,
    required AnalyticsService analytics,
    required bool Function() forceGcpStt,
  })  : _keys = keys,
        _bananaDio = bananaDio,
        _analytics = analytics,
        _forceGcpStt = forceGcpStt;

  final AudioRecordingService _recordingService;
  final RuntimeKeys Function() _keys;
  final Dio _bananaDio;
  final AnalyticsService _analytics;
  final bool Function() _forceGcpStt;
  String? _gcpAccessToken;
  DateTime? _gcpTokenExpiry;
  String? _gcpProjectId;

  /// `groq`, `together`, `deepinfra`, `openrouter`, `gcp`, or `apple`.
  String? lastProvider;

  static const _groqBaseUrl = 'https://api.groq.com/openai/v1';
  static const _whisperModel = 'whisper-large-v3-turbo';
  static const _deepinfraBaseUrl = 'https://api.deepinfra.com/v1';
  static const _deepinfraModel = 'openai/whisper-large-v3-turbo';
  static const _openrouterBaseUrl = 'https://openrouter.ai/api/v1';
  static const _openrouterModel = 'openai/whisper-large-v3-turbo';
  static const _togetherBaseUrl = 'https://api.together.ai/v1';
  static const _togetherModel = 'openai/whisper-large-v3';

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

  /// DeepInfra drops short words when the Groq accent prompt is attached.
  /// The first request carries only the target. A blank or off-target short
  /// result is retried with no prompt.
  static String buildDeepinfraPrompt({
    Iterable<String> expectedWords = const [],
    String? likelyPhrase,
  }) {
    final target = _deepinfraHintTarget(
      likelyPhrase: likelyPhrase,
      expectedWords: expectedWords,
    );
    if (target == null) return '';
    if (isShortPhraseTarget(target)) {
      final bare = target.replaceAll(RegExp(r'[.!?]+$'), '').trim();
      if (bare.isEmpty) return '';
      return '$bare. $bare. $bare.';
    }
    return target;
  }

  /// Target hint wins over a caller prompt such as the Thai accent paragraph.
  /// Spelling and Thai-mix turns pass no target, so their own prompt stays.
  static String deepinfraRequestPrompt({
    String? prompt,
    Iterable<String> expectedWords = const [],
    String? likelyPhrase,
  }) {
    final hinted = buildDeepinfraPrompt(
      expectedWords: expectedWords,
      likelyPhrase: likelyPhrase,
    );
    if (hinted.isNotEmpty) return hinted;
    return prompt?.trim() ?? '';
  }

  static String? _deepinfraHintTarget({
    required String? likelyPhrase,
    required Iterable<String> expectedWords,
  }) {
    final phrase = likelyPhrase?.trim() ?? '';
    if (phrase.isNotEmpty) {
      if (isShortPhraseTarget(phrase)) return phrase;
      // Groq emoji hints such as "Teacher. Teacher is a job."
      final head = phrase.split(RegExp(r'[.!?]')).first.trim();
      if (isSingleWordTarget(head)) return head;
      return phrase;
    }
    final words = <String>[];
    for (final raw in expectedWords) {
      final word = raw.trim();
      if (word.isEmpty) continue;
      if (!words.any((seen) => seen.toLowerCase() == word.toLowerCase())) {
        words.add(word);
      }
    }
    if (words.length == 1 && isShortPhraseTarget(words.first)) {
      return words.first;
    }
    return null;
  }

  /// True when a hinted short word came back as something else, such as
  /// rice heard as RIC. A second pass with no prompt can recover Rice.
  /// OpenRouter JSON body that pins Whisper to Groq. Multipart uploads do not
  /// carry provider routing, and an unpinned call can land on DeepInfra.
  static Map<String, dynamic> openRouterTranscriptionBody({
    required String audioBase64,
    required String format,
    required String model,
    String? language,
    String? prompt,
    String responseFormat = 'verbose_json',
  }) {
    return {
      'model': model,
      'input_audio': {'data': audioBase64, 'format': format},
      if (language != null && language.isNotEmpty) 'language': language,
      'temperature': 0,
      if (prompt != null && prompt.trim().isNotEmpty) 'prompt': prompt.trim(),
      'response_format': responseFormat,
      if (responseFormat == 'verbose_json')
        'timestamp_granularities': ['word'],
      'provider': {
        'only': ['groq'],
        'allow_fallbacks': false,
      },
    };
  }

  static String audioFormatFromFilename(String filename) {
    final dot = filename.lastIndexOf('.');
    if (dot < 0 || dot == filename.length - 1) return 'wav';
    final ext = filename.substring(dot + 1).toLowerCase();
    const allowed = {'wav', 'mp3', 'flac', 'm4a', 'ogg', 'webm', 'aac'};
    return allowed.contains(ext) ? ext : 'wav';
  }

  static bool deepinfraHintMissedShortTarget({
    required String cleaned,
    String? likelyPhrase,
    Iterable<String> expectedWords = const [],
  }) {
    final target = _deepinfraHintTarget(
      likelyPhrase: likelyPhrase,
      expectedWords: expectedWords,
    );
    if (target == null || !isShortPhraseTarget(target)) return false;
    return _plainWords(cleaned).join(' ') != _plainWords(target).join(' ');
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
    bool iosSpeechFirst = false,
    Iterable<String> iosSpeechHints = const [],
  }) async {
    final result = await stopAndTranscribeVerbose(
      prompt: prompt,
      expectedWords: expectedWords,
      likelyPhrase: likelyPhrase,
      language: language,
      iosSpeechFirst: iosSpeechFirst,
      iosSpeechHints: iosSpeechHints,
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
    bool iosSpeechFirst = false,
    Iterable<String> iosSpeechHints = const [],
  }) async {
    final result = await _stopAndTranscribeVerbose(
      prompt: prompt,
      expectedWords: expectedWords,
      likelyPhrase: likelyPhrase,
      language: language,
      sttSource: sttSource,
      iosSpeechFirst: iosSpeechFirst,
      iosSpeechHints: iosSpeechHints,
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
    bool iosSpeechFirst = false,
    Iterable<String> iosSpeechHints = const [],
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

    if (iosSpeechFirst && IosSpeechStt.isSupported) {
      final hints = iosSpeechHints.isNotEmpty ? iosSpeechHints : expectedWords;
      final apple = await IosSpeechStt.transcribe(
        audioBytes,
        hints: [
          for (final h in hints)
            if (h.trim().isNotEmpty) h.trim(),
        ],
      );
      if (apple != null && apple.isNotEmpty) {
        lastProvider = 'apple';
        return SttVerboseResult(text: apple);
      }
    }

    if (!forceGcp && _hasTogether(keys)) {
      final effectivePrompt = deepinfraRequestPrompt(
        prompt: prompt,
        expectedWords: expectedWords,
        likelyPhrase: likelyPhrase,
      );
      try {
        return await _transcribeVerboseWithGroq(
          audioBytes,
          filename: filename,
          prompt: effectivePrompt,
          likelyPhrase: likelyPhrase,
          expectedWords: expectedWords,
          language: language,
          source: sttSource,
          peakDb: peakDb,
          provider: 'together',
        );
      } on SttException catch (error) {
        // Silence stays silence. Any other Together failure tries OpenRouter
        // when that key was issued with the Together config.
        if (error.kind == 'no_speech') rethrow;
        if (!_hasOpenRouter(keys)) {
          final fallback = await _fallbackToGcp(
            audioBytes,
            filename: filename,
            language: language,
            source: sttSource,
            likelyPhrase: likelyPhrase,
            expectedWords: expectedWords,
          );
          if (fallback != null) return fallback;
          rethrow;
        }
      }
    }

    if (!forceGcp && _hasOpenRouter(keys)) {
      final effectivePrompt = deepinfraRequestPrompt(
        prompt: prompt,
        expectedWords: expectedWords,
        likelyPhrase: likelyPhrase,
      );
      try {
        return await _transcribeVerboseWithGroq(
          audioBytes,
          filename: filename,
          prompt: effectivePrompt,
          likelyPhrase: likelyPhrase,
          expectedWords: expectedWords,
          language: language,
          source: sttSource,
          peakDb: peakDb,
          provider: 'openrouter',
        );
      } on SttException catch (error) {
        // Silence stays silence. Together falls back only to OpenRouter.
        // An OpenRouter-primary build still tries DeepInfra when that key
        // was issued with the OpenRouter config.
        if (error.kind == 'no_speech') rethrow;
        if (keys.sttProvider == 'together' || !_hasDeepinfra(keys)) {
          final fallback = await _fallbackToGcp(
            audioBytes,
            filename: filename,
            language: language,
            source: sttSource,
            likelyPhrase: likelyPhrase,
            expectedWords: expectedWords,
          );
          if (fallback != null) return fallback;
          rethrow;
        }
      }
    }

    if (!forceGcp && _hasDeepinfra(keys)) {
      final effectivePrompt = deepinfraRequestPrompt(
        prompt: prompt,
        expectedWords: expectedWords,
        likelyPhrase: likelyPhrase,
      );
      try {
        return await _transcribeVerboseWithGroq(
          audioBytes,
          filename: filename,
          prompt: effectivePrompt,
          likelyPhrase: likelyPhrase,
          expectedWords: expectedWords,
          language: language,
          source: sttSource,
          peakDb: peakDb,
          provider: 'deepinfra',
        );
      } on SttException catch (error) {
        if (error.kind != 'no_speech') {
          final fallback = await _fallbackToGcp(
            audioBytes,
            filename: filename,
            language: language,
            source: sttSource,
            likelyPhrase: likelyPhrase,
            expectedWords: expectedWords,
          );
          if (fallback != null) return fallback;
        }
        rethrow;
      }
    }

    if (forceGcp || keys.sttFallback == 'gcp' || !_hasGroqKey(keys)) {
      return _transcribeWithGcp(
        audioBytes,
        filename: filename,
        language: language,
        source: sttSource,
        didFallback: !forceGcp,
        forcedDebug: forceGcp,
        likelyPhrase: likelyPhrase,
        expectedWords: expectedWords,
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
        expectedWords: expectedWords,
        language: language,
        source: sttSource,
        peakDb: peakDb,
      );
    } on SttException catch (error) {
      // Silence is not a Groq outage. Every other Groq failure goes to GCP
      // once, without fetching a new key or trying Groq again.
      if (error.kind != 'no_speech') {
        unawaited(_reportGroqHealth(keys.groqKeyId, error.statusCode));
        final fallback = await _fallbackToGcp(
          audioBytes,
          filename: filename,
          language: language,
          source: sttSource,
          likelyPhrase: likelyPhrase,
          expectedWords: expectedWords,
        );
        if (fallback != null) return fallback;
      }
      rethrow;
    }
  }

  Future<SttVerboseResult> _transcribeVerboseWithGroq(
    Uint8List audioBytes, {
    required String filename,
    required String prompt,
    String? likelyPhrase,
    Iterable<String> expectedWords = const [],
    String? language = 'en',
    String responseFormat = 'verbose_json',
    String source = 'app',
    double? peakDb,
    String provider = 'groq',
  }) async {
    final together = provider == 'together';
    final openrouter = provider == 'openrouter';
    final deepinfra = provider == 'deepinfra';
    final hintedDirect = together || deepinfra || openrouter;
    final configuredModel = together
        ? _keys().togetherModel?.trim()
        : openrouter
            ? _keys().openrouterModel?.trim()
            : _keys().deepinfraModel?.trim();
    final apiKey = together
        ? _keys().togetherApiKey?.trim()
        : openrouter
            ? _keys().openrouterApiKey?.trim()
            : deepinfra
                ? _keys().deepinfraApiKey?.trim()
                : _keys().groqApiKey?.trim();
    if (apiKey == null || apiKey.isEmpty) {
      throw _fail(
        _notReadyMessage,
        errorType: 'auth',
        provider: provider,
        source: source,
      );
    }

    final dio = Dio(
      BaseOptions(
        baseUrl: together
            ? _togetherBaseUrl
            : openrouter
                ? _openrouterBaseUrl
                : deepinfra
                    ? _deepinfraBaseUrl
                    : _groqBaseUrl,
        connectTimeout:
            const Duration(milliseconds: ApiConfig.connectTimeoutMs),
        receiveTimeout:
            const Duration(milliseconds: ApiConfig.whisperTimeoutMs),
        headers: {
          'Authorization': 'Bearer $apiKey',
        },
      ),
    );

    final directModel = (configuredModel != null && configuredModel.isNotEmpty)
        ? configuredModel
        : (together
            ? _togetherModel
            : openrouter
                ? _openrouterModel
                : _deepinfraModel);

    FormData form({String? withPrompt, String format = 'verbose_json'}) =>
        FormData.fromMap({
          'file': MultipartFile.fromBytes(
            audioBytes,
            filename: filename,
          ),
          'model': (deepinfra || together) ? directModel : _whisperModel,
          if (language != null && language.isNotEmpty) 'language': language,
          if (withPrompt != null && withPrompt.isNotEmpty) 'prompt': withPrompt,
          'response_format': format,
          if (format == 'verbose_json') 'timestamp_granularities[]': 'word',
        });

    Future<Map<String, dynamic>?> postTranscription({
      String? withPrompt,
      String format = 'verbose_json',
    }) async {
      if (openrouter) {
        final response = await dio.post<Map<String, dynamic>>(
          '/audio/transcriptions',
          data: openRouterTranscriptionBody(
            audioBase64: base64Encode(audioBytes),
            format: audioFormatFromFilename(filename),
            model: directModel,
            language: language,
            prompt: withPrompt,
            responseFormat: format,
          ),
        );
        return response.data;
      }
      final response = await dio.post<Map<String, dynamic>>(
        '/audio/transcriptions',
        data: form(withPrompt: withPrompt, format: format),
      );
      return response.data;
    }

    // On silent audio Whisper echoes the prompt; without one it returns
    // nothing (or a stock filler like "Thank you").
    Future<Map<String, dynamic>?> promptless() =>
        postTranscription(format: 'verbose_json')
            .catchError((Object _) => null);

    try {
      final responseData = await postTranscription(
        withPrompt: prompt,
        format: responseFormat,
      );

      var payload = responseData ?? <String, dynamic>{};
      var text = payload['text'] as String?;
      // DeepInfra can return a blank transcript for a real short word when
      // the bias prompt is attached. Ask again with no prompt before calling
      // the take silence.
      if ((text == null || !containsSpokenTokens(text)) &&
          hintedDirect &&
          prompt.trim().isNotEmpty) {
        final plain = await promptless();
        if (plain != null) {
          payload = plain;
          text = plain['text'] as String?;
        }
      }
      if (text == null || text.trim().isEmpty) {
        throw _fail(
          _noSpeechMessage,
          errorType: 'no_speech',
          provider: provider,
          source: source,
          reason: 'empty_text',
        );
      }
      if (_looksLikeNoSpeech(payload)) {
        throw _fail(
          _noSpeechMessage,
          errorType: 'no_speech',
          provider: provider,
          source: source,
          reason: 'whisper_no_speech',
        );
      }
      var trimmed = text.trim();
      var words = _parseVerboseWords(payload);
      var cleaned = cleanTranscript(
        trimmed,
        words: words,
        likelyPhrase: likelyPhrase,
      );
      var recoveredWithoutPrompt = false;
      // A repeated hint can turn rice into RIC. Ask once more with no prompt
      // and keep that pass when it hears the target.
      if (hintedDirect &&
          prompt.trim().isNotEmpty &&
          deepinfraHintMissedShortTarget(
            cleaned: cleaned,
            likelyPhrase: likelyPhrase,
            expectedWords: expectedWords,
          )) {
        final plain = await promptless();
        final plainText = (plain?['text'] as String?)?.trim() ?? '';
        if (plain != null && containsSpokenTokens(plainText)) {
          final plainCleaned = cleanTranscript(
            plainText,
            words: _parseVerboseWords(plain),
            likelyPhrase: likelyPhrase,
          );
          if (!deepinfraHintMissedShortTarget(
            cleaned: plainCleaned,
            likelyPhrase: likelyPhrase,
            expectedWords: expectedWords,
          )) {
            payload = plain;
            text = plainText;
            trimmed = plainText;
            words = _parseVerboseWords(plain);
            cleaned = plainCleaned;
            recoveredWithoutPrompt = true;
          }
        }
      }
      if (cleaned.isEmpty ||
          looksLikePromptLeakage(cleaned) ||
          looksLikeSilenceHallucination(
            cleaned,
            likelyPhrase: likelyPhrase,
            expectedWords: expectedWords,
            peakDb: peakDb,
          )) {
        throw _fail(
          _noSpeechMessage,
          errorType: 'no_speech',
          provider: provider,
          source: source,
          reason: cleaned.isEmpty
              ? 'cleaned_empty'
              : looksLikePromptLeakage(cleaned)
                  ? 'prompt_leak'
                  : 'hallucination',
        );
      }
      if (!recoveredWithoutPrompt &&
          prompt.trim().isNotEmpty &&
          _isDrawnFromPrompt(cleaned, prompt)) {
        final plain = await promptless();
        if (plain != null &&
            _promptlessHeardNothing(plain, cleaned) &&
            !keepsSpokenTargetDespitePromptlessMiss(
              cleaned: cleaned,
              likelyPhrase: likelyPhrase,
              peakDb: peakDb,
            )) {
          throw _fail(
            _noSpeechMessage,
            errorType: 'no_speech',
            provider: provider,
            source: source,
            reason: 'prompt_echo',
          );
        }
      }

      final cleanedWords =
          words.isNotEmpty ? _trimLeadingHallucinatedWords(words) : words;
      lastProvider = provider;
      return SttVerboseResult(text: cleaned, words: cleanedWords);
    } on DioException catch (e) {
      debugPrint('$provider Whisper error: ${e.message}');
      throw _exceptionFromDio(e, provider: provider, source: source);
    } on SttException {
      rethrow;
    } catch (e) {
      throw SttException(_genericMessage, kind: 'unknown');
    }
  }

  static const _silencePeakDb = -45.0;
  /// Below this, a take can still be room noise that Whisper turns into the prompt.
  static const _spokenTargetPeakDb = -26.0;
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

  bool _hasDeepinfra(RuntimeKeys keys) =>
      (keys.sttProvider == 'deepinfra' || keys.sttProvider == 'openrouter') &&
      keys.deepinfraApiKey != null &&
      keys.deepinfraApiKey!.trim().isNotEmpty;

  bool _hasTogether(RuntimeKeys keys) =>
      keys.sttProvider == 'together' &&
      keys.togetherApiKey != null &&
      keys.togetherApiKey!.trim().isNotEmpty;

  bool _hasOpenRouter(RuntimeKeys keys) =>
      (keys.sttProvider == 'openrouter' || keys.sttProvider == 'together') &&
      keys.openrouterApiKey != null &&
      keys.openrouterApiKey!.trim().isNotEmpty;

  Future<SttVerboseResult?> _fallbackToGcp(
    Uint8List audioBytes, {
    required String filename,
    String? language,
    required String source,
    String? likelyPhrase,
    Iterable<String> expectedWords = const [],
  }) async {
    // Recordings are WAV now; the server also decodes older M4A via Speech v2.
    try {
      return await _transcribeWithGcp(
        audioBytes,
        filename: filename,
        language: language,
        source: source,
        didFallback: true,
        forcedDebug: false,
        likelyPhrase: likelyPhrase,
        expectedWords: expectedWords,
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
    String? likelyPhrase,
    Iterable<String> expectedWords = const [],
  }) async {
    try {
      final phrase = likelyPhrase?.trim() ?? '';
      final hints = <String>[
        for (final word in expectedWords)
          if (word.trim().isNotEmpty) word.trim(),
      ];
      debugPrint(
        'GCP STT upload $filename ${audioBytes.length}b lang=$language '
        'fallback=$didFallback forced=$forcedDebug '
        'phrase=${phrase.isEmpty ? '-' : phrase}',
      );
      final text = await _recognizeGcpDirect(
            audioBytes,
            language: language,
            likelyPhrase: phrase,
            expectedWords: hints,
          ) ??
          await _recognizeGcpViaServer(
            audioBytes,
            filename: filename,
            language: language,
            likelyPhrase: phrase,
            expectedWords: hints,
          );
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
      lastProvider = 'gcp';
      return SttVerboseResult(text: text);
    } on SttException {
      rethrow;
    } on DioException catch (e) {
      debugPrint('GCP STT Dio error: ${e.response?.statusCode}');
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

  /// Calls Google Speech directly so the take does not wait on our API.
  /// Returns null when the direct path is unavailable, so the server proxy
  /// can still transcribe.
  Future<String?> _recognizeGcpDirect(
    Uint8List audioBytes, {
    String? language,
    required String likelyPhrase,
    required List<String> expectedWords,
  }) async {
    try {
      final auth = await _gcpSpeechAuth();
      if (auth == null) return null;
      final phrases = _gcpPhraseHints(likelyPhrase, expectedWords);
      try {
        final heard = await _postGcpSpeech(
          audioBytes,
          auth: auth,
          language: language,
          phrases: phrases,
        );
        if (heard.isNotEmpty || phrases.isEmpty) return heard;
      } on DioException catch (e) {
        if (phrases.isEmpty) rethrow;
        debugPrint('GCP STT direct phrase hint failed: ${e.response?.statusCode}');
      }
      return await _postGcpSpeech(
        audioBytes,
        auth: auth,
        language: language,
        phrases: const [],
      );
    } on SttException {
      rethrow;
    } catch (e) {
      debugPrint('GCP STT direct unavailable: $e');
      return null;
    }
  }

  Future<String> _recognizeGcpViaServer(
    Uint8List audioBytes, {
    required String filename,
    String? language,
    required String likelyPhrase,
    required List<String> expectedWords,
  }) async {
    final form = FormData.fromMap({
      'file': MultipartFile.fromBytes(audioBytes, filename: filename),
      if (language != null && language.isNotEmpty) 'language': language,
      if (likelyPhrase.isNotEmpty) 'likelyPhrase': likelyPhrase,
      if (expectedWords.isNotEmpty) 'phrases': jsonEncode(expectedWords),
    });
    final response = await _bananaDio.post<Map<String, dynamic>>(
      '/api/v2/stt/transcribe',
      data: form,
    );
    return (response.data?['text'] as String?)?.trim() ?? '';
  }

  Future<({String token, String projectId})?> _gcpSpeechAuth() async {
    final cached = _gcpAccessToken;
    final expiry = _gcpTokenExpiry;
    final project = _gcpProjectId;
    if (cached != null &&
        project != null &&
        expiry != null &&
        expiry.isAfter(DateTime.now().add(const Duration(minutes: 1)))) {
      return (token: cached, projectId: project);
    }

    final response =
        await _bananaDio.get<Map<String, dynamic>>('/api/v2/tts/cloud-token');
    final token = response.data?['accessToken'] as String?;
    final projectId = (response.data?['projectId'] as String?)?.trim() ??
        _keys().cloudTtsProjectId?.trim();
    if (token == null ||
        token.isEmpty ||
        projectId == null ||
        projectId.isEmpty) {
      return null;
    }
    final expiresRaw = response.data?['expiresAt'] as String?;
    _gcpAccessToken = token;
    _gcpProjectId = projectId;
    _gcpTokenExpiry = expiresRaw != null
        ? DateTime.tryParse(expiresRaw) ??
            DateTime.now().add(const Duration(minutes: 45))
        : DateTime.now().add(const Duration(minutes: 45));
    return (token: token, projectId: projectId);
  }

  Future<String> _postGcpSpeech(
    Uint8List audioBytes, {
    required ({String token, String projectId}) auth,
    String? language,
    required List<Map<String, Object>> phrases,
  }) async {
    final config = <String, Object>{
      'autoDecodingConfig': <String, Object>{},
      'languageCodes': [
        language?.trim().toLowerCase() == 'th' ? 'th-TH' : 'en-US',
      ],
      // `long` hears "tea" as "T." even with a phrase hint. `short` returns
      // the hinted word, but hears nothing when no hint is sent.
      'model': phrases.isEmpty ? 'long' : 'short',
      'features': {'enableAutomaticPunctuation': true},
    };
    if (phrases.isNotEmpty) {
      config['adaptation'] = {
        'phraseSets': [
          {
            'inlinePhraseSet': {'phrases': phrases},
          },
        ],
      };
    }
    final dio = Dio(
      BaseOptions(
        connectTimeout:
            const Duration(milliseconds: ApiConfig.connectTimeoutMs),
        receiveTimeout:
            const Duration(milliseconds: ApiConfig.whisperTimeoutMs),
      ),
    );
    final response = await dio.post<Map<String, dynamic>>(
      'https://speech.googleapis.com/v2/projects/${auth.projectId}'
      '/locations/global/recognizers/_:recognize',
      data: {
        'config': config,
        'content': base64Encode(audioBytes),
      },
      options: Options(
        headers: {
          'Authorization': 'Bearer ${auth.token}',
          'Content-Type': 'application/json',
          'x-goog-user-project': auth.projectId,
        },
      ),
    );
    final results = response.data?['results'];
    if (results is! List) return '';
    return results
        .map((item) {
          if (item is! Map) return '';
          final alternatives = item['alternatives'];
          if (alternatives is! List || alternatives.isEmpty) return '';
          final first = alternatives.first;
          if (first is! Map) return '';
          return (first['transcript'] as String?)?.trim() ?? '';
        })
        .where((part) => part.isNotEmpty)
        .join(' ')
        .trim();
  }

  static List<Map<String, Object>> _gcpPhraseHints(
    String likelyPhrase,
    List<String> expectedWords,
  ) {
    final hints = <Map<String, Object>>[];
    final seen = <String>{};
    void add(String raw, int boost) {
      final value = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (value.isEmpty || value.length > 80 || hints.length >= 16) return;
      if (!seen.add(value.toLowerCase())) return;
      hints.add({'value': value, 'boost': boost});
    }

    add(likelyPhrase, 15);
    for (final word in expectedWords) {
      add(word, 8);
    }
    return hints;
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
      if (peakDb != null && peakDb >= _spokenTargetPeakDb) return false;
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

  /// A short target such as "tea" is also in the Whisper prompt, so a real
  /// answer looks like an echo. Keep it when the take was loud enough to be
  /// speech and the heard words are exactly that target. Quiet takes still
  /// go through the promptless silence check.
  static bool keepsSpokenTargetDespitePromptlessMiss({
    required String cleaned,
    required String? likelyPhrase,
    required double? peakDb,
  }) {
    final phrase = likelyPhrase?.trim() ?? '';
    if (phrase.isEmpty || peakDb == null || peakDb < _spokenTargetPeakDb) {
      return false;
    }
    final heard = _plainWords(cleaned).join(' ');
    final target = _plainWords(phrase).join(' ');
    return heard.isNotEmpty && heard == target;
  }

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
