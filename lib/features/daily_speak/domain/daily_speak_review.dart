import '../../speak_challenge/domain/speak_challenge_match.dart';

/// Speak Today post-utterance coaching case.
enum DailySpeakReviewCase {
  great,
  almost,
  rough,
  unclear,
}

/// Local fact-finder output — Gemini must treat this as ground truth.
class DailySpeakDiagnosis {
  const DailySpeakDiagnosis({
    required this.target,
    required this.transcript,
    required this.tier,
    required this.reviewCase,
    required this.missingWords,
    required this.extraWords,
    required this.wrongWords,
    required this.pronunciationIssues,
    required this.coverage,
    required this.listenLines,
  });

  final String target;
  final String transcript;
  final SpeakChallengeAnswerTier tier;
  final DailySpeakReviewCase reviewCase;
  final List<String> missingWords;
  final List<String> extraWords;
  final List<String> wrongWords;
  final List<String> pronunciationIssues;
  final double coverage;
  final List<String> listenLines;

  bool get consumesAttempt => reviewCase != DailySpeakReviewCase.unclear;

  bool get asksAi =>
      reviewCase == DailySpeakReviewCase.almost ||
      reviewCase == DailySpeakReviewCase.rough;

  Map<String, dynamic> toJson() => {
        'target': target,
        'transcript': transcript,
        'tier': tier.name,
        'reviewCase': reviewCase.name,
        'missingWords': missingWords,
        'extraWords': extraWords,
        'wrongWords': wrongWords,
        'pronunciationIssues': pronunciationIssues,
        'coverage': coverage,
        'listenLines': listenLines,
      };
}

class DailySpeakReview {
  const DailySpeakReview({
    required this.diagnosis,
    required this.titleTh,
    required this.bodyTh,
  });

  final DailySpeakDiagnosis diagnosis;
  final String titleTh;
  final String bodyTh;

  DailySpeakReviewCase get caseType => diagnosis.reviewCase;
  String get transcript => diagnosis.transcript;
  SpeakChallengeAnswerTier get tier => diagnosis.tier;
  List<String> get listenLines => diagnosis.listenLines;
  bool get consumesAttempt => diagnosis.consumesAttempt;
  bool get asksAi => diagnosis.asksAi;

  bool get isGreat => caseType == DailySpeakReviewCase.great;
  bool get isAlmost => caseType == DailySpeakReviewCase.almost;
  bool get isRough => caseType == DailySpeakReviewCase.rough;
  bool get isUnclear => caseType == DailySpeakReviewCase.unclear;

  DailySpeakReview copyWithBody(String bodyTh) => DailySpeakReview(
        diagnosis: diagnosis,
        titleTh: titleTh,
        bodyTh: bodyTh,
      );
}

/// Local grade → structured diagnosis (+ deterministic coach copy fallback).
DailySpeakReview analyzeDailySpeakAttempt({
  required String transcript,
  required String targetEn,
  required SpeakChallengeAnswerTier tier,
  bool sttFailed = false,
  String? aiFeedbackTh,
}) {
  final diagnosis = diagnoseDailySpeakAttempt(
    transcript: transcript,
    targetEn: targetEn,
    tier: tier,
    sttFailed: sttFailed,
  );

  final title = switch (diagnosis.reviewCase) {
    DailySpeakReviewCase.great => '🎉 Feedback',
    DailySpeakReviewCase.almost => '💡 Feedback',
    DailySpeakReviewCase.rough => '💛 Feedback',
    DailySpeakReviewCase.unclear => '🎙️ Feedback',
  };

  final ai = aiFeedbackTh?.trim();
  final body = (ai != null && ai.isNotEmpty) ? ai : localCoachCopy(diagnosis);

  return DailySpeakReview(
    diagnosis: diagnosis,
    titleTh: title,
    bodyTh: body,
  );
}

DailySpeakDiagnosis diagnoseDailySpeakAttempt({
  required String transcript,
  required String targetEn,
  required SpeakChallengeAnswerTier tier,
  bool sttFailed = false,
}) {
  final spokenRaw = transcript.trim();
  final target = targetEn.trim().replaceAll(RegExp(r'[.!?]+$'), '');

  final unclear = sttFailed ||
      spokenRaw.isEmpty ||
      spokenRaw == '…' ||
      _looksUnclear(spokenRaw, target);

  if (unclear) {
    return DailySpeakDiagnosis(
      target: target,
      transcript: '',
      tier: SpeakChallengeAnswerTier.retry,
      reviewCase: DailySpeakReviewCase.unclear,
      missingWords: const [],
      extraWords: const [],
      wrongWords: const [],
      pronunciationIssues: const [],
      coverage: 0,
      listenLines: const [],
    );
  }

  final spokenDisplay = spokenRaw.replaceAll(RegExp(r'[.!?]+$'), '');
  final reviewCase = _caseFor(tier: tier, spoken: spokenRaw, target: target);
  final coverage = _contentCoverage(spokenRaw, target);
  final aligned = _alignWords(spoken: spokenRaw, target: target);

  // Clean prefix → single full-target chip (almost), not two chunks.
  final listenLines = switch (reviewCase) {
    DailySpeakReviewCase.great => [target],
    DailySpeakReviewCase.almost => [target],
    DailySpeakReviewCase.rough => splitDailySpeakChunks(target),
    DailySpeakReviewCase.unclear => const <String>[],
  };

  return DailySpeakDiagnosis(
    target: target,
    transcript: spokenDisplay,
    tier: tier,
    reviewCase: reviewCase,
    missingWords: aligned.missing,
    extraWords: aligned.extra,
    wrongWords: aligned.wrong,
    pronunciationIssues: const [],
    coverage: coverage,
    listenLines: listenLines,
  );
}

/// Fixed Teacher B lines — banked as MP3. Do not interpolate learner words.
abstract final class DailySpeakTeacherLines {
  static const great = 'ดีมากครับ! ประโยคนี้พูดได้ชัดเจนเลย';
  static const almost = 'ใกล้แล้วครับ ลองพูดอีกครั้งให้ครบประโยคนะ';
  static const rough = 'ไม่เป็นไรครับ ค่อย ๆ พูดไปทีละส่วนก็ได้';
  static const unclear = 'ยังฟังไม่ค่อยชัดครับ ลองพูดอีกครั้งนะ';
}

/// Deterministic Teacher-B copy. English practice lines stay on device TTS.
String localCoachCopy(DailySpeakDiagnosis d) {
  return switch (d.reviewCase) {
    DailySpeakReviewCase.great => DailySpeakTeacherLines.great,
    DailySpeakReviewCase.almost => DailySpeakTeacherLines.almost,
    DailySpeakReviewCase.rough => DailySpeakTeacherLines.rough,
    DailySpeakReviewCase.unclear => DailySpeakTeacherLines.unclear,
  };
}

class _AlignedWords {
  const _AlignedWords({
    required this.missing,
    required this.extra,
    required this.wrong,
  });

  final List<String> missing;
  final List<String> extra;
  final List<String> wrong;
}

_AlignedWords _alignWords({
  required String spoken,
  required String target,
}) {
  final targetTokens = _tokenizePreserve(target);
  final spokenTokens = _tokenizePreserve(spoken);
  final spokenNormSet = spokenTokens.map(_softNormToken).toSet();
  final targetNormSet = targetTokens.map(_softNormToken).toSet();

  final missing = <String>[];
  for (final t in targetTokens) {
    final n = _softNormToken(t);
    if (n.length <= 1) continue; // skip I, a
    if (!spokenNormSet.contains(n)) missing.add(t);
  }

  final extra = <String>[];
  for (final s in spokenTokens) {
    final n = _softNormToken(s);
    if (n.length <= 1) continue;
    if (!targetNormSet.contains(n)) extra.add(s);
  }

  return _AlignedWords(
    missing: missing,
    extra: extra,
    wrong: const [],
  );
}

List<String> _tokenizePreserve(String raw) {
  return raw
      .replaceAll(RegExp(r"[^A-Za-z0-9'\s]"), ' ')
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
}

String _softNormToken(String raw) =>
    raw.toLowerCase().replaceAll(RegExp(r"[^a-z0-9']"), '');

DailySpeakReviewCase _caseFor({
  required SpeakChallengeAnswerTier tier,
  required String spoken,
  required String target,
}) {
  if (tier == SpeakChallengeAnswerTier.perfect ||
      tier == SpeakChallengeAnswerTier.alsoCorrect) {
    return DailySpeakReviewCase.great;
  }
  if (tier == SpeakChallengeAnswerTier.closeEnough) {
    return DailySpeakReviewCase.almost;
  }

  // Clean prefix of the target (e.g. "I won't give up" of a longer line) → almost.
  if (_isCleanPrefix(spoken, target)) {
    return DailySpeakReviewCase.almost;
  }

  final coverage = _contentCoverage(spoken, target);
  if (coverage >= 0.55) return DailySpeakReviewCase.almost;
  return DailySpeakReviewCase.rough;
}

bool _isCleanPrefix(String spoken, String target) {
  final s = _softNorm(spoken);
  final t = _softNorm(target);
  if (s.isEmpty || t.isEmpty || s.length >= t.length) return false;
  if (!t.startsWith(s)) return false;
  // Require a real remaining clause (not just one short word).
  final rest = t.substring(s.length).trim();
  return rest.split(' ').where((w) => w.length > 2).length >= 2;
}

bool _looksUnclear(String spoken, String target) {
  final letters = spoken.replaceAll(RegExp(r'[^A-Za-z]'), '');
  if (letters.length < 3) return true;
  final spokenWords = _softNorm(spoken).split(' ').where((w) => w.isNotEmpty);
  if (spokenWords.length <= 1 && _softNorm(target).split(' ').length >= 4) {
    final only = spokenWords.first;
    if (!_softNorm(target).contains(only) || only.length < 4) return true;
  }
  return false;
}

double _contentCoverage(String spoken, String target) {
  final spokenNorm = _softNorm(spoken);
  final targetWords =
      _softNorm(target).split(' ').where((w) => w.length > 2).toList();
  if (targetWords.isEmpty) return 0;
  var hit = 0;
  for (final w in targetWords) {
    if (spokenNorm.contains(w)) hit++;
  }
  return hit / targetWords.length;
}

List<String> splitDailySpeakChunks(String target) {
  final cleaned = target.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (cleaned.isEmpty) return const [];

  final comma = cleaned.indexOf(',');
  if (comma > 8 && comma < cleaned.length - 8) {
    return [
      cleaned.substring(0, comma).trim(),
      cleaned.substring(comma + 1).trim(),
    ];
  }

  for (final marker in [' just ', ' because ', ' when ', ' if ', ' and ']) {
    final idx = cleaned.toLowerCase().indexOf(marker);
    if (idx > 6) {
      final a = cleaned.substring(0, idx).trim();
      final b = cleaned.substring(idx + 1).trim();
      if (a.split(' ').length >= 2 && b.split(' ').length >= 2) {
        return [a, b];
      }
    }
  }

  final words = cleaned.split(' ');
  if (words.length < 5) return [cleaned];
  final mid = words.length ~/ 2;
  return [
    words.sublist(0, mid).join(' '),
    words.sublist(mid).join(' '),
  ];
}

String _softNorm(String raw) {
  return raw
      .toLowerCase()
      .replaceAll(RegExp(r"[^a-z0-9\s']"), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

String dailySpeakLocalFeedback({
  required String transcript,
  required String targetEn,
  required SpeakChallengeAnswerTier tier,
}) {
  return analyzeDailySpeakAttempt(
    transcript: transcript,
    targetEn: targetEn,
    tier: tier,
  ).bodyTh;
}
