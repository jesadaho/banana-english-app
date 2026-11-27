import '../../../core/hints/item_hint.dart';

/// One Say It In English phrase (Thai → English).
class SayItItem {
  const SayItItem({
    required this.id,
    required this.promptTh,
    required this.answerEn,
    this.acceptedAnswers = const [],
    this.mode,
    this.hintEn,
    this.choices = const [],
    this.level,
    this.hint = const ItemHint(),
  });

  /// Hints decided by the API for this item.
  final ItemHint hint;

  final String id;
  final String promptTh;
  final String answerEn;

  /// Extra accepted spoken forms (e.g. `at times` for `sometimes`).
  final List<String> acceptedAnswers;

  /// V7 Guided packs set this on the first three items.
  final String? mode;
  final String? hintEn;
  final List<String> choices;

  /// Filled frequency bars out of 5, matching New Words How Often.
  final int? level;

  bool get isGuided =>
      mode == 'guided' ||
      ((hintEn ?? '').trim().isNotEmpty && choices.isNotEmpty);

  List<String> get allAccepted {
    final out = <String>{answerEn, ...acceptedAnswers};
    return out.toList(growable: false);
  }

  factory SayItItem.fromJson(Map<String, dynamic> json) {
    final hint = (json['hintEn'] as String?)?.trim();
    return SayItItem(
      id: json['id'] as String,
      promptTh: json['promptTh'] as String,
      answerEn: json['answerEn'] as String,
      acceptedAnswers: (json['acceptedAnswers'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList(growable: false) ??
          const [],
      mode: json['mode'] as String?,
      hintEn: hint != null && hint.isNotEmpty ? hint : null,
      choices: (json['choices'] as List<dynamic>?)
              ?.map((e) => e as String)
              .where((e) => e.trim().isNotEmpty)
              .toList(growable: false) ??
          const [],
      level: (json['level'] as num?)?.toInt(),
      hint: ItemHint.fromJson(json['hint']) ?? const ItemHint(),
    );
  }
}
