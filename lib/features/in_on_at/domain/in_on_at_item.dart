/// One in / on / at prompt. Same shape as the API `in-on-at-pools.json`.
class InOnAtItem {
  const InOnAtItem({
    required this.id,
    required this.topic,
    required this.prompt,
    this.promptTh = '',
    required this.word,
    required this.answer,
    required this.level,
    required this.trap,
    required this.category,
    required this.reasonTh,
    required this.sentence,
  });

  final String id;

  /// `time` | `place` — the pool the item came from.
  final String topic;

  /// Card text with one `___`, e.g. `___ July.` or `The book is ___ the table.`
  final String prompt;

  /// Thai gloss, e.g. `___ ตอนเช้า`.
  final String promptTh;

  /// Word after the preposition, e.g. `July`, `the table`.
  final String word;

  /// `in` | `on` | `at`
  final String answer;
  final int level;
  final bool trap;
  final String category;
  final String reasonTh;
  final String sentence;

  /// `in July`, `on the table`.
  String get answerPhrase => '$answer $word';

  /// Prompt with the blank filled, for TTS after answering.
  String get filledSentence => sentence.replaceFirst('___', answer);

  factory InOnAtItem.fromJson(Map<String, dynamic> json) => InOnAtItem(
        id: json['id'] as String,
        topic: json['topic'] as String? ?? 'time',
        prompt: json['prompt'] as String,
        promptTh: json['promptTh'] as String? ?? '',
        word: json['word'] as String,
        answer: json['answer'] as String,
        level: (json['level'] as num?)?.toInt() ?? 1,
        trap: json['trap'] as bool? ?? false,
        category: json['category'] as String? ?? '',
        reasonTh: json['reasonTh'] as String? ?? '',
        sentence: json['sentence'] as String? ?? json['prompt'] as String,
      );
}

/// Hub topic card.
class InOnAtTopic {
  const InOnAtTopic({
    required this.id,
    required this.titleEn,
    required this.titleTh,
    required this.examplesEn,
    this.requires = const [],
    this.isNew = false,
    this.poolSize = 0,
  });

  final String id;
  final String titleEn;
  final String titleTh;
  final String examplesEn;

  /// Topics that must be played first (Mix needs Time + Place).
  final List<String> requires;
  final bool isNew;
  final int poolSize;

  String titleFor({required bool english}) => english ? titleEn : titleTh;

  factory InOnAtTopic.fromJson(Map<String, dynamic> json) => InOnAtTopic(
        id: json['id'] as String,
        titleEn: json['titleEn'] as String? ?? '',
        titleTh: json['titleTh'] as String? ?? '',
        examplesEn: json['examplesEn'] as String? ?? '',
        requires: (json['requires'] as List<dynamic>? ?? const [])
            .map((e) => e as String)
            .toList(growable: false),
        isNew: json['isNew'] as bool? ?? false,
        poolSize: (json['poolSize'] as num?)?.toInt() ?? 0,
      );
}

/// One answered question, for the result screen.
class InOnAtRoundResult {
  const InOnAtRoundResult({
    required this.item,
    required this.success,
    this.heardPrep,
  });

  final InOnAtItem item;
  final bool success;

  /// What the player said (in / on / at), when it was wrong.
  final String? heardPrep;
}

class InOnAtResultArgs {
  const InOnAtResultArgs({
    required this.topicId,
    required this.rounds,
    required this.discoveredBefore,
  });

  final String topicId;
  final List<InOnAtRoundResult> rounds;
  final int discoveredBefore;

  int get correctCount => rounds.where((r) => r.success).length;
}
