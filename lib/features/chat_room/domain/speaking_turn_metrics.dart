/// Per-turn metrics collected during simulation missions for post-mission scoring.
class SttWordMetric {
  const SttWordMetric({
    required this.word,
    this.start,
    this.end,
    this.segmentAvgLogprob,
  });

  final String word;
  final double? start;
  final double? end;
  final double? segmentAvgLogprob;

  Map<String, dynamic> toJson() => {
        'word': word,
        if (start != null) 'start': start,
        if (end != null) 'end': end,
        if (segmentAvgLogprob != null) 'segmentAvgLogprob': segmentAvgLogprob,
      };
}

class TurnSpeakingMetrics {
  TurnSpeakingMetrics({
    this.responseLatencyMs,
    required this.micDurationMs,
    required this.wordCount,
    required this.usedHint,
    required this.attempted,
    this.transcript,
    this.sttWords = const [],
    this.mispronouncedWords = const [],
  });

  int? responseLatencyMs;
  int micDurationMs;
  int wordCount;
  bool usedHint;
  bool attempted;
  String? transcript;
  List<SttWordMetric> sttWords;
  List<String> mispronouncedWords;

  Map<String, dynamic> toJson() => {
        if (responseLatencyMs != null) 'responseLatencyMs': responseLatencyMs,
        'micDurationMs': micDurationMs,
        'wordCount': wordCount,
        'usedHint': usedHint,
        'attempted': attempted,
        if (transcript != null && transcript!.isNotEmpty)
          'transcript': transcript,
        if (sttWords.isNotEmpty)
          'sttWords': sttWords.map((w) => w.toJson()).toList(),
        if (mispronouncedWords.isNotEmpty)
          'mispronouncedWords': mispronouncedWords,
      };
}

class SpeakingMetricsCollector {
  DateTime? _lastTeacherSpeakEndedAt;
  DateTime? _micStartedAt;
  int? _pendingResponseLatencyMs;
  final List<TurnSpeakingMetrics> _turns = [];

  void reset() {
    _lastTeacherSpeakEndedAt = null;
    _micStartedAt = null;
    _pendingResponseLatencyMs = null;
    _turns.clear();
  }

  void onTeacherSpeakEnded() {
    _lastTeacherSpeakEndedAt = DateTime.now();
  }

  void onMicPressed() {
    _micStartedAt = DateTime.now();
    final anchor = _lastTeacherSpeakEndedAt;
    if (anchor != null) {
      _pendingResponseLatencyMs =
          DateTime.now().difference(anchor).inMilliseconds;
    }
  }

  void recordTurn({
    required String transcript,
    required bool usedHint,
    required List<SttWordMetric> sttWords,
  }) {
    final micDurationMs = _micStartedAt == null
        ? 0
        : DateTime.now().difference(_micStartedAt!).inMilliseconds;
    _micStartedAt = null;

    final trimmed = transcript.trim();
    final attempted = usedHint || trimmed.isNotEmpty;

    _turns.add(
      TurnSpeakingMetrics(
        responseLatencyMs: _pendingResponseLatencyMs,
        micDurationMs: micDurationMs,
        wordCount: _countContentWords(trimmed),
        usedHint: usedHint,
        attempted: attempted,
        transcript: trimmed.isEmpty ? null : trimmed,
        sttWords: sttWords,
      ),
    );
    _pendingResponseLatencyMs = null;
  }

  void finalizeLastTurn({required List<String> mispronouncedWords}) {
    if (_turns.isEmpty) return;
    _turns.last.mispronouncedWords = mispronouncedWords;
  }

  Map<String, dynamic>? toPayload() {
    if (_turns.isEmpty) return null;
    return {
      'turns': _turns.map((t) => t.toJson()).toList(),
    };
  }

  static int _countContentWords(String text) {
    if (text.isEmpty) return 0;
    return text
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .length;
  }
}
