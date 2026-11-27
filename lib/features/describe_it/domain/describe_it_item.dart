import '../../../core/hints/item_hint.dart';

/// One Describe It card: picture → speak English.
class DescribeItItem {
  const DescribeItItem({
    required this.id,
    required this.promptTh,
    required this.answerEn,
    required this.imageUrl,
    this.answerTh,
    this.acceptedAnswers = const [],
    this.hintEn,
    this.questionEn,
    this.helperChoices = const [],
    this.apiHint,
  });

  /// Hints decided by the API for this item (frame, word bank).
  final ItemHint? apiHint;

  /// [apiHint], or the full `hintEn` frame for older APIs / local pools.
  ItemHint get hint => apiHint ?? ItemHint.legacy(frame: hintEn);

  final String id;
  final String promptTh;
  final String answerEn;
  final String? answerTh;
  final String imageUrl;
  final List<String> acceptedAnswers;
  final String? hintEn;

  /// Optional English question to play before the learner answers.
  final String? questionEn;

  /// Optional spoken-hint chips. Tapping one plays it; it never submits.
  final List<String> helperChoices;

  bool get hasHint => (hintEn ?? '').trim().isNotEmpty;

  bool get hasAnswerTh => (answerTh ?? '').trim().isNotEmpty;

  bool get hasQuestionEn => (questionEn ?? '').trim().isNotEmpty;

  List<String> get allAccepted {
    final out = <String>{answerEn, ...acceptedAnswers};
    return out.toList(growable: false);
  }

  factory DescribeItItem.fromJson(Map<String, dynamic> json) {
    final hint = json['hintEn'] as String?;
    final question = json['questionEn'] as String?;
    final answerTh = (json['answerTh'] as String?)?.trim();
    return DescribeItItem(
      id: json['id'] as String,
      promptTh: json['promptTh'] as String,
      answerEn: json['answerEn'] as String,
      answerTh: answerTh != null && answerTh.isNotEmpty ? answerTh : null,
      imageUrl: json['imageUrl'] as String? ?? '',
      acceptedAnswers: (json['acceptedAnswers'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList(growable: false) ??
          const [],
      hintEn: hint != null && hint.trim().isNotEmpty ? hint.trim() : null,
      questionEn: question != null && question.trim().isNotEmpty
          ? question.trim()
          : null,
      helperChoices: (json['helperChoices'] as List<dynamic>?)
              ?.map((e) => (e as String).trim())
              .where((e) => e.isNotEmpty)
              .toList(growable: false) ??
          const [],
      apiHint: ItemHint.fromJson(json['hint']),
    );
  }
}
