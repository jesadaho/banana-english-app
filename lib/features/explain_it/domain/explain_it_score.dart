/// AI rubric score for one Explain It round (0–100).
class ExplainItScore {
  const ExplainItScore({
    required this.clarity,
    required this.usefulClues,
    required this.communication,
    required this.total,
    required this.saidTargetWord,
    this.source,
    this.scoringDetail,
  });

  final int clarity;
  final int usefulClues;
  final int communication;
  final int total;
  final bool saidTargetWord;

  /// e.g. gemini, local_stub, local_fallback, mock
  final String? source;
  final String? scoringDetail;

  static const passScore = 60;

  bool get passes => !saidTargetWord && total >= passScore;

  bool get usedAi => source == 'gemini';

  factory ExplainItScore.fromJson(Map<String, dynamic> json) {
    final clarity = (json['clarity'] as num?)?.round() ?? 0;
    final usefulClues = (json['usefulClues'] as num?)?.round() ?? 0;
    final communication = (json['communication'] as num?)?.round() ?? 0;
    final total = (json['total'] as num?)?.round() ??
        (clarity + usefulClues + communication);
    return ExplainItScore(
      clarity: clarity,
      usefulClues: usefulClues,
      communication: communication,
      total: total,
      saidTargetWord: json['saidTargetWord'] as bool? ?? false,
      source: json['source'] as String?,
      scoringDetail: json['scoringDetail'] as String?,
    );
  }

  static ExplainItScore zero({bool saidTargetWord = true}) => ExplainItScore(
        clarity: 0,
        usefulClues: 0,
        communication: 0,
        total: 0,
        saidTargetWord: saidTargetWord,
        source: saidTargetWord ? 'target_word' : 'empty',
      );
}

/// Client-side hard rule before calling AI.
bool explainItSaidTargetWord(String transcript, String targetEn) {
  final normalized = transcript
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (normalized.isEmpty) return false;

  final target = targetEn
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  if (target.contains(' ') && normalized.contains(target)) {
    return true;
  }

  for (final word in target.split(' ').where((w) => w.isNotEmpty)) {
    if (RegExp('\\b${RegExp.escape(word)}s?\\b', caseSensitive: false)
        .hasMatch(normalized)) {
      return true;
    }
  }
  return false;
}
