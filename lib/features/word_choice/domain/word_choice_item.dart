/// One Word Choice round: prompt + emoji/compare visuals + choices + speak guide.
class WordChoiceOption {
  const WordChoiceOption({
    required this.emoji,
    required this.label,
    required this.isCorrect,
  });

  final String emoji;
  final String label;
  final bool isCorrect;
}

/// One side of a Compare It visual (emoji + optional caption / size scale).
class WordChoiceCompareSide {
  const WordChoiceCompareSide({
    required this.emoji,
    this.caption,
    this.scale = 1.0,
  });

  final String emoji;

  /// Price / color hint under the emoji, e.g. `🔵 $8`.
  final String? caption;

  /// Visual size multiplier for bigger / smaller / taller / etc.
  final double scale;
}

enum WordChoicePromptKind {
  /// Food / things — "Describe it."
  describeIt,

  /// People — "Tell me about him/her/them."
  tellAbout,

  /// Compare two things — uses [WordChoiceItem.customPrompt].
  compareIt,

  /// Past Simple — Today vs Yesterday blank + verb choices.
  pastSimpleYesterday,

  /// First-time feelings — situation + I was / It was ___ + feeling choices.
  firstTimeFeeling,
}

class WordChoiceItem {
  const WordChoiceItem({
    required this.emoji,
    required this.promptKind,
    required this.speakGuide,
    required this.options,
    this.aboutPronoun,
    this.customPrompt,
    this.left,
    this.right,
    this.todaySentence,
    this.yesterdayHint,
    this.situationLabel,
  });

  /// Single-emoji display (Describe It / Tell About).
  final String emoji;

  final WordChoicePromptKind promptKind;

  /// Him / her / them when [promptKind] is tellAbout.
  final String? aboutPronoun;

  /// Full teacher question when [promptKind] is compareIt.
  final String? customPrompt;

  /// Compare It left / right visuals (when both set, replaces [emoji]).
  final WordChoiceCompareSide? left;
  final WordChoiceCompareSide? right;

  /// Present-tense line when [promptKind] is pastSimpleYesterday.
  final String? todaySentence;

  /// Blank past line, e.g. `I ___ breakfast.` when pastSimpleYesterday.
  final String? yesterdayHint;

  /// Situation caption when [promptKind] is firstTimeFeeling.
  final String? situationLabel;

  /// Mic guideline, e.g. `Pizza is...` / `The blue T-shirt is...`
  final String speakGuide;

  final List<WordChoiceOption> options;

  bool get hasCompareVisuals => left != null && right != null;

  WordChoiceOption get correctOption =>
      options.firstWhere((o) => o.isCorrect, orElse: () => options.first);

  /// Teacher question shown above the emoji.
  String get prompt {
    switch (promptKind) {
      case WordChoicePromptKind.describeIt:
        return 'Describe it.';
      case WordChoicePromptKind.tellAbout:
        final whom = aboutPronoun ?? 'them';
        return 'Tell me about $whom.';
      case WordChoicePromptKind.compareIt:
        return customPrompt?.trim().isNotEmpty == true
            ? customPrompt!.trim()
            : 'Compare them.';
      case WordChoicePromptKind.pastSimpleYesterday:
        return 'Today → Yesterday';
      case WordChoicePromptKind.firstTimeFeeling:
        return situationLabel?.trim().isNotEmpty == true
            ? situationLabel!.trim()
            : 'First time';
    }
  }

  /// Full target sentence, e.g. `Pizza is delicious` / `The blue T-shirt is cheaper`.
  String get answerSentence {
    if (promptKind == WordChoicePromptKind.pastSimpleYesterday ||
        promptKind == WordChoicePromptKind.firstTimeFeeling) {
      final hint = yesterdayHint?.trim();
      if (hint != null && hint.isNotEmpty) {
        return hint.replaceAll('___', correctOption.label);
      }
      return speakGuide.replaceAll('...', '').trim();
    }
    final lead = speakGuide.replaceAll('...', '').trim();
    return '$lead ${correctOption.label}';
  }

  /// Compact emoji for result rows.
  String get resultEmoji {
    if (promptKind == WordChoicePromptKind.pastSimpleYesterday ||
        promptKind == WordChoicePromptKind.firstTimeFeeling) {
      return emoji.isNotEmpty ? emoji : '📅';
    }
    if (hasCompareVisuals) {
      return '${left!.emoji} ${right!.emoji}';
    }
    return emoji;
  }
}
