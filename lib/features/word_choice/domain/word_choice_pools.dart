import 'dart:math';

import 'word_choice_item.dart';

/// Static Word Choice pools + shuffled deal.
///
/// Word Choice = generic mini-game family.
/// Pack titles: Describe It! / Compare It! / The Most! (future).
abstract final class WordChoicePools {
  static const dealCount = 5;
  static const world3DealCount = 8;

  static const poolAboutMeDescribe = 'word_choice_ee_about_me_describe';
  static const poolAroundTownCompare = 'word_choice_ee_around_town_compare';
  static const poolStoriesYesterday = 'word_choice_ee_stories_yesterday';
  static const poolStoriesFirstTime = 'word_choice_ee_stories_first_time';

  static List<WordChoiceItem>? poolFor(String poolId) {
    if (poolId == poolAboutMeDescribe) return _aboutMeDescribe;
    if (poolId == poolAroundTownCompare) return _aroundTownCompare;
    if (poolId == poolStoriesYesterday) return _storiesYesterday;
    if (poolId == poolStoriesFirstTime) return _storiesFirstTime;
    return null;
  }

  /// Display pack title (catalog / in-game header).
  static String packTitleFor(String poolId) {
    switch (poolId) {
      case poolAboutMeDescribe:
        return 'Describe It!';
      case poolAroundTownCompare:
        return 'Compare It!';
      case poolStoriesYesterday:
      case poolStoriesFirstTime:
        return 'Speak Challenge';
      default:
        return 'Word Choice';
    }
  }

  static String? packSubtitleFor(String poolId) {
    if (poolId == poolStoriesFirstTime) return 'First Time';
    return null;
  }

  static String? packTaglineFor(String poolId) {
    if (poolId == poolStoriesFirstTime) return 'Talk about how you felt.';
    return null;
  }

  static String headerEmojiFor(String poolId) {
    if (poolId == poolStoriesFirstTime) return '🎤';
    return '🎯';
  }

  static int dealCountFor(String poolId) {
    if (poolId == poolAroundTownCompare) return 8;
    if (poolId.contains('ee_stories')) return world3DealCount;
    return dealCount;
  }

  /// Shuffle the pool and deal [dealCountFor] questions.
  static List<WordChoiceItem> deal(String poolId, {Random? random}) {
    final pool = poolFor(poolId);
    if (pool == null || pool.isEmpty) return const [];
    final rng = random ?? Random();
    final deal = List<WordChoiceItem>.from(pool)..shuffle(rng);
    final size = dealCountFor(poolId);
    if (deal.length <= size) return deal;
    return deal.sublist(0, size);
  }

  /// About Me — Describe Pack after Favorites (1.10).
  /// Prompts: food/things → Describe it. / people → Tell me about him/her/them/us.
  static const _aboutMeDescribe = <WordChoiceItem>[
    WordChoiceItem(
      emoji: '🍕',
      promptKind: WordChoicePromptKind.describeIt,
      speakGuide: 'Pizza is...',
      options: [
        WordChoiceOption(emoji: '😋', label: 'Delicious', isCorrect: true),
        WordChoiceOption(emoji: '😂', label: 'Funny', isCorrect: false),
        WordChoiceOption(emoji: '🤓', label: 'Smart', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '👩',
      promptKind: WordChoicePromptKind.tellAbout,
      aboutPronoun: 'her',
      speakGuide: 'She is...',
      options: [
        WordChoiceOption(emoji: '😊', label: 'Kind', isCorrect: true),
        WordChoiceOption(emoji: '🌶️', label: 'Spicy', isCorrect: false),
        WordChoiceOption(emoji: '🍬', label: 'Sweet', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '🥗',
      promptKind: WordChoicePromptKind.describeIt,
      speakGuide: 'Salad is...',
      options: [
        WordChoiceOption(emoji: '🥗', label: 'Healthy', isCorrect: true),
        WordChoiceOption(emoji: '🤝', label: 'Friendly', isCorrect: false),
        WordChoiceOption(emoji: '😂', label: 'Funny', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '👨',
      promptKind: WordChoicePromptKind.tellAbout,
      aboutPronoun: 'him',
      speakGuide: 'He is...',
      options: [
        WordChoiceOption(emoji: '😂', label: 'Funny', isCorrect: true),
        WordChoiceOption(emoji: '🌶️', label: 'Spicy', isCorrect: false),
        WordChoiceOption(emoji: '🍬', label: 'Sweet', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '🌶️🥗',
      promptKind: WordChoicePromptKind.describeIt,
      speakGuide: 'Somtum is...',
      options: [
        WordChoiceOption(emoji: '🌶️', label: 'Spicy', isCorrect: true),
        WordChoiceOption(emoji: '🤓', label: 'Smart', isCorrect: false),
        WordChoiceOption(emoji: '😊', label: 'Kind', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '👬',
      promptKind: WordChoicePromptKind.tellAbout,
      aboutPronoun: 'us',
      speakGuide: 'We are...',
      options: [
        WordChoiceOption(emoji: '🤝', label: 'Friendly', isCorrect: true),
        WordChoiceOption(emoji: '🍬', label: 'Sweet', isCorrect: false),
        WordChoiceOption(emoji: '🌶️', label: 'Spicy', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '🍦',
      promptKind: WordChoicePromptKind.describeIt,
      speakGuide: 'Ice cream is...',
      options: [
        WordChoiceOption(emoji: '🍬', label: 'Sweet', isCorrect: true),
        WordChoiceOption(emoji: '🤓', label: 'Smart', isCorrect: false),
        WordChoiceOption(emoji: '😂', label: 'Funny', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '👥',
      promptKind: WordChoicePromptKind.tellAbout,
      aboutPronoun: 'them',
      speakGuide: 'They are...',
      options: [
        WordChoiceOption(emoji: '🤓', label: 'Smart', isCorrect: true),
        WordChoiceOption(emoji: '🥗', label: 'Healthy', isCorrect: false),
        WordChoiceOption(emoji: '😋', label: 'Delicious', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '🥨',
      promptKind: WordChoicePromptKind.describeIt,
      speakGuide: 'Pretzels are...',
      options: [
        WordChoiceOption(emoji: '🧂', label: 'Salty', isCorrect: true),
        WordChoiceOption(emoji: '🤝', label: 'Friendly', isCorrect: false),
        WordChoiceOption(emoji: '😊', label: 'Kind', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '👨‍🚒',
      promptKind: WordChoicePromptKind.tellAbout,
      aboutPronoun: 'him',
      speakGuide: 'He is...',
      options: [
        WordChoiceOption(emoji: '💪', label: 'Strong', isCorrect: true),
        WordChoiceOption(emoji: '🍬', label: 'Sweet', isCorrect: false),
        WordChoiceOption(emoji: '🌶️', label: 'Spicy', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '☕',
      promptKind: WordChoicePromptKind.describeIt,
      speakGuide: 'Coffee is...',
      options: [
        WordChoiceOption(emoji: '☕', label: 'Bitter', isCorrect: true),
        WordChoiceOption(emoji: '😂', label: 'Funny', isCorrect: false),
        WordChoiceOption(emoji: '🤝', label: 'Friendly', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '👩‍🎤',
      promptKind: WordChoicePromptKind.tellAbout,
      aboutPronoun: 'her',
      speakGuide: 'She is...',
      options: [
        WordChoiceOption(emoji: '😎', label: 'Cool', isCorrect: true),
        WordChoiceOption(emoji: '🥗', label: 'Healthy', isCorrect: false),
        WordChoiceOption(emoji: '🌶️', label: 'Spicy', isCorrect: false),
      ],
    ),
  ];

  /// City Explorer — Compare Pack after Smart Shopper (2.6).
  /// Size / weight words use [WordChoiceCompareSide.scale] so the difference is obvious.
  static const _aroundTownCompare = <WordChoiceItem>[
    WordChoiceItem(
      emoji: '👕',
      promptKind: WordChoicePromptKind.compareIt,
      customPrompt: 'Which T-shirt is cheaper?',
      left: WordChoiceCompareSide(emoji: '👕', caption: '🔵 \$8'),
      right: WordChoiceCompareSide(emoji: '👕', caption: '🔴 \$15'),
      speakGuide: 'The blue T-shirt is...',
      options: [
        WordChoiceOption(emoji: '💰', label: 'cheaper', isCorrect: true),
        WordChoiceOption(
            emoji: '💎', label: 'more expensive', isCorrect: false),
        WordChoiceOption(emoji: '📦', label: 'bigger', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '⌚',
      promptKind: WordChoicePromptKind.compareIt,
      customPrompt: 'Which watch is more expensive?',
      left: WordChoiceCompareSide(emoji: '⌚', caption: '⚫ \$120'),
      right: WordChoiceCompareSide(emoji: '⌚', caption: '⚪ \$40'),
      speakGuide: 'The black watch is...',
      options: [
        WordChoiceOption(emoji: '💎', label: 'more expensive', isCorrect: true),
        WordChoiceOption(emoji: '💰', label: 'cheaper', isCorrect: false),
        WordChoiceOption(emoji: '🆕', label: 'newer', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '👜',
      promptKind: WordChoicePromptKind.compareIt,
      customPrompt: 'Which bag is bigger?',
      left: WordChoiceCompareSide(emoji: '👜', scale: 0.85),
      right: WordChoiceCompareSide(emoji: '🎒', scale: 1.4),
      speakGuide: 'The backpack is...',
      options: [
        WordChoiceOption(emoji: '📦', label: 'bigger', isCorrect: true),
        WordChoiceOption(emoji: '🔹', label: 'smaller', isCorrect: false),
        WordChoiceOption(emoji: '💰', label: 'cheaper', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '🧴',
      promptKind: WordChoicePromptKind.compareIt,
      customPrompt: 'Which bottle is smaller?',
      left: WordChoiceCompareSide(emoji: '🧴', caption: '🔵', scale: 0.75),
      right: WordChoiceCompareSide(emoji: '🧴', caption: '🟢', scale: 1.35),
      speakGuide: 'The blue bottle is...',
      options: [
        WordChoiceOption(emoji: '🔹', label: 'smaller', isCorrect: true),
        WordChoiceOption(emoji: '📦', label: 'bigger', isCorrect: false),
        WordChoiceOption(emoji: '⬆️', label: 'taller', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '👟',
      promptKind: WordChoicePromptKind.compareIt,
      customPrompt: 'Which shoes are cheaper?',
      left: WordChoiceCompareSide(emoji: '👟', caption: '⚫ \$50'),
      right: WordChoiceCompareSide(emoji: '👟', caption: '⚪ \$80'),
      speakGuide: 'The black shoes are...',
      options: [
        WordChoiceOption(emoji: '💰', label: 'cheaper', isCorrect: true),
        WordChoiceOption(
            emoji: '💎', label: 'more expensive', isCorrect: false),
        WordChoiceOption(emoji: '🆕', label: 'newer', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '📱',
      promptKind: WordChoicePromptKind.compareIt,
      customPrompt: 'Which phone is newer?',
      left: WordChoiceCompareSide(emoji: '📱✨', scale: 1.15),
      right: WordChoiceCompareSide(emoji: '📱📼', scale: 0.9),
      speakGuide: 'The left phone is...',
      options: [
        WordChoiceOption(emoji: '🆕', label: 'newer', isCorrect: true),
        WordChoiceOption(emoji: '📼', label: 'older', isCorrect: false),
        WordChoiceOption(emoji: '💰', label: 'cheaper', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '🧳',
      promptKind: WordChoicePromptKind.compareIt,
      customPrompt: 'Which suitcase is heavier?',
      left: WordChoiceCompareSide(emoji: '🧳🪨', scale: 1.4),
      right: WordChoiceCompareSide(emoji: '🧳🪶', scale: 0.8),
      speakGuide: 'The left suitcase is...',
      options: [
        WordChoiceOption(emoji: '🪨', label: 'heavier', isCorrect: true),
        WordChoiceOption(emoji: '🪶', label: 'lighter', isCorrect: false),
        WordChoiceOption(emoji: '📦', label: 'bigger', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '📦',
      promptKind: WordChoicePromptKind.compareIt,
      customPrompt: 'Which box is lighter?',
      left: WordChoiceCompareSide(emoji: '📦🪶', scale: 0.8),
      right: WordChoiceCompareSide(emoji: '📦🪨', scale: 1.4),
      speakGuide: 'The left box is...',
      options: [
        WordChoiceOption(emoji: '🪶', label: 'lighter', isCorrect: true),
        WordChoiceOption(emoji: '🪨', label: 'heavier', isCorrect: false),
        WordChoiceOption(emoji: '🔹', label: 'smaller', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '📘',
      promptKind: WordChoicePromptKind.compareIt,
      customPrompt: 'Which notebook is thicker?',
      left: WordChoiceCompareSide(emoji: '📘', scale: 1.45),
      right: WordChoiceCompareSide(emoji: '📕', scale: 0.8),
      speakGuide: 'The blue notebook is...',
      options: [
        WordChoiceOption(emoji: '📚', label: 'thicker', isCorrect: true),
        WordChoiceOption(emoji: '📄', label: 'thinner', isCorrect: false),
        WordChoiceOption(emoji: '⬆️', label: 'taller', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '✏️',
      promptKind: WordChoicePromptKind.compareIt,
      customPrompt: 'Which pencil is longer?',
      left: WordChoiceCompareSide(emoji: '✏️📏', scale: 1.45),
      right: WordChoiceCompareSide(emoji: '✏️', scale: 0.8),
      speakGuide: 'The left pencil is...',
      options: [
        WordChoiceOption(emoji: '📏', label: 'longer', isCorrect: true),
        WordChoiceOption(emoji: '✂️', label: 'shorter', isCorrect: false),
        WordChoiceOption(emoji: '⬆️', label: 'taller', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '🪑',
      promptKind: WordChoicePromptKind.compareIt,
      customPrompt: 'Which table is taller?',
      left: WordChoiceCompareSide(emoji: '🪑⬆️', scale: 1.45),
      right: WordChoiceCompareSide(emoji: '🪑⬇️', scale: 0.8),
      speakGuide: 'The left table is...',
      options: [
        WordChoiceOption(emoji: '⬆️', label: 'taller', isCorrect: true),
        WordChoiceOption(emoji: '⬇️', label: 'shorter', isCorrect: false),
        WordChoiceOption(emoji: '📦', label: 'bigger', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '🧴',
      promptKind: WordChoicePromptKind.compareIt,
      customPrompt: 'Which bottle is larger?',
      left: WordChoiceCompareSide(emoji: '🧴🥤', scale: 1.45),
      right: WordChoiceCompareSide(emoji: '🧴', scale: 0.8),
      speakGuide: 'The left bottle is...',
      options: [
        WordChoiceOption(emoji: '📦', label: 'larger', isCorrect: true),
        WordChoiceOption(emoji: '🔹', label: 'smaller', isCorrect: false),
        WordChoiceOption(emoji: '🪶', label: 'lighter', isCorrect: false),
      ],
    ),
  ];

  /// Stories 3.1 — Past Simple pack after Yesterday lesson.
  /// Option emojis: ☀️ present · 🌙 past · 🔁 -ing
  static const _storiesYesterday = <WordChoiceItem>[
    WordChoiceItem(
      emoji: '🍳',
      promptKind: WordChoicePromptKind.pastSimpleYesterday,
      todaySentence: 'I eat breakfast.',
      yesterdayHint: 'I ___ breakfast yesterday.',
      speakGuide: 'I ate breakfast yesterday.',
      options: [
        WordChoiceOption(emoji: '☀️', label: 'eat', isCorrect: false),
        WordChoiceOption(emoji: '🌙', label: 'ate', isCorrect: true),
        WordChoiceOption(emoji: '🔁', label: 'eating', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '💼',
      promptKind: WordChoicePromptKind.pastSimpleYesterday,
      todaySentence: 'I go to work.',
      yesterdayHint: 'I ___ to work yesterday.',
      speakGuide: 'I went to work yesterday.',
      options: [
        WordChoiceOption(emoji: '☀️', label: 'go', isCorrect: false),
        WordChoiceOption(emoji: '🌙', label: 'went', isCorrect: true),
        WordChoiceOption(emoji: '🔁', label: 'going', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '🍳',
      promptKind: WordChoicePromptKind.pastSimpleYesterday,
      todaySentence: 'I have breakfast.',
      yesterdayHint: 'I ___ breakfast yesterday.',
      speakGuide: 'I had breakfast yesterday.',
      options: [
        WordChoiceOption(emoji: '☀️', label: 'have', isCorrect: false),
        WordChoiceOption(emoji: '🌙', label: 'had', isCorrect: true),
        WordChoiceOption(emoji: '🔁', label: 'having', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '📚',
      promptKind: WordChoicePromptKind.pastSimpleYesterday,
      todaySentence: 'I do my homework.',
      yesterdayHint: 'I ___ my homework yesterday.',
      speakGuide: 'I did my homework yesterday.',
      options: [
        WordChoiceOption(emoji: '☀️', label: 'do', isCorrect: false),
        WordChoiceOption(emoji: '🌙', label: 'did', isCorrect: true),
        WordChoiceOption(emoji: '🔁', label: 'doing', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '👋',
      promptKind: WordChoicePromptKind.pastSimpleYesterday,
      todaySentence: 'I see my friend.',
      yesterdayHint: 'I ___ my friend yesterday.',
      speakGuide: 'I saw my friend yesterday.',
      options: [
        WordChoiceOption(emoji: '☀️', label: 'see', isCorrect: false),
        WordChoiceOption(emoji: '🌙', label: 'saw', isCorrect: true),
        WordChoiceOption(emoji: '🔁', label: 'seeing', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '🏠',
      promptKind: WordChoicePromptKind.pastSimpleYesterday,
      todaySentence: 'I get home at 6.',
      yesterdayHint: 'I ___ home at 6 yesterday.',
      speakGuide: 'I got home at 6 yesterday.',
      options: [
        WordChoiceOption(emoji: '☀️', label: 'get', isCorrect: false),
        WordChoiceOption(emoji: '🌙', label: 'got', isCorrect: true),
        WordChoiceOption(emoji: '🔁', label: 'getting', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '🚌',
      promptKind: WordChoicePromptKind.pastSimpleYesterday,
      todaySentence: 'I take the bus.',
      yesterdayHint: 'I ___ the bus yesterday.',
      speakGuide: 'I took the bus yesterday.',
      options: [
        WordChoiceOption(emoji: '☀️', label: 'take', isCorrect: false),
        WordChoiceOption(emoji: '🌙', label: 'took', isCorrect: true),
        WordChoiceOption(emoji: '🔁', label: 'taking', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '🍽️',
      promptKind: WordChoicePromptKind.pastSimpleYesterday,
      todaySentence: 'I make dinner.',
      yesterdayHint: 'I ___ dinner yesterday.',
      speakGuide: 'I made dinner yesterday.',
      options: [
        WordChoiceOption(emoji: '☀️', label: 'make', isCorrect: false),
        WordChoiceOption(emoji: '🌙', label: 'made', isCorrect: true),
        WordChoiceOption(emoji: '🔁', label: 'making', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '🏡',
      promptKind: WordChoicePromptKind.pastSimpleYesterday,
      todaySentence: 'I come home early.',
      yesterdayHint: 'I ___ home early yesterday.',
      speakGuide: 'I came home early yesterday.',
      options: [
        WordChoiceOption(emoji: '☀️', label: 'come', isCorrect: false),
        WordChoiceOption(emoji: '🌙', label: 'came', isCorrect: true),
        WordChoiceOption(emoji: '🔁', label: 'coming', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '☕',
      promptKind: WordChoicePromptKind.pastSimpleYesterday,
      todaySentence: 'I drink coffee.',
      yesterdayHint: 'I ___ coffee yesterday.',
      speakGuide: 'I drank coffee yesterday.',
      options: [
        WordChoiceOption(emoji: '☀️', label: 'drink', isCorrect: false),
        WordChoiceOption(emoji: '🌙', label: 'drank', isCorrect: true),
        WordChoiceOption(emoji: '🔁', label: 'drinking', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '📺',
      promptKind: WordChoicePromptKind.pastSimpleYesterday,
      todaySentence: 'I watch TV.',
      yesterdayHint: 'I ___ TV yesterday.',
      speakGuide: 'I watched TV yesterday.',
      options: [
        WordChoiceOption(emoji: '☀️', label: 'watch', isCorrect: false),
        WordChoiceOption(emoji: '🌙', label: 'watched', isCorrect: true),
        WordChoiceOption(emoji: '🔁', label: 'watching', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '⚽',
      promptKind: WordChoicePromptKind.pastSimpleYesterday,
      todaySentence: 'I play football.',
      yesterdayHint: 'I ___ football yesterday.',
      speakGuide: 'I played football yesterday.',
      options: [
        WordChoiceOption(emoji: '☀️', label: 'play', isCorrect: false),
        WordChoiceOption(emoji: '🌙', label: 'played', isCorrect: true),
        WordChoiceOption(emoji: '🔁', label: 'playing', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '🚶',
      promptKind: WordChoicePromptKind.pastSimpleYesterday,
      todaySentence: 'I walk to school.',
      yesterdayHint: 'I ___ to school yesterday.',
      speakGuide: 'I walked to school yesterday.',
      options: [
        WordChoiceOption(emoji: '☀️', label: 'walk', isCorrect: false),
        WordChoiceOption(emoji: '🌙', label: 'walked', isCorrect: true),
        WordChoiceOption(emoji: '🔁', label: 'walking', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '📖',
      promptKind: WordChoicePromptKind.pastSimpleYesterday,
      todaySentence: 'I study English.',
      yesterdayHint: 'I ___ English yesterday.',
      speakGuide: 'I studied English yesterday.',
      options: [
        WordChoiceOption(emoji: '☀️', label: 'study', isCorrect: false),
        WordChoiceOption(emoji: '🌙', label: 'studied', isCorrect: true),
        WordChoiceOption(emoji: '🔁', label: 'studying', isCorrect: false),
      ],
    ),
    WordChoiceItem(
      emoji: '🏠',
      promptKind: WordChoicePromptKind.pastSimpleYesterday,
      todaySentence: 'I work at home.',
      yesterdayHint: 'I ___ at home yesterday.',
      speakGuide: 'I worked at home yesterday.',
      options: [
        WordChoiceOption(emoji: '☀️', label: 'work', isCorrect: false),
        WordChoiceOption(emoji: '🌙', label: 'worked', isCorrect: true),
        WordChoiceOption(emoji: '🔁', label: 'working', isCorrect: false),
      ],
    ),
  ];

  static List<WordChoiceOption> _feelings(
    List<String> labels, {
    int correctIndex = 0,
  }) {
    return [
      for (var i = 0; i < labels.length; i++)
        WordChoiceOption(
          emoji: '',
          label: labels[i],
          isCorrect: i == correctIndex,
        ),
    ];
  }

  /// Stories 3.8 — First Time feelings after First Time lesson.
  static final _storiesFirstTime = <WordChoiceItem>[
    WordChoiceItem(
      emoji: '✈️',
      promptKind: WordChoicePromptKind.firstTimeFeeling,
      situationLabel: 'First time on an airplane',
      yesterdayHint: 'I was ___.',
      speakGuide: 'I was nervous.',
      options: _feelings(['nervous', 'excited', 'angry']),
    ),
    WordChoiceItem(
      emoji: '🍣',
      promptKind: WordChoicePromptKind.firstTimeFeeling,
      situationLabel: 'First time eating sushi',
      yesterdayHint: 'It was ___.',
      speakGuide: 'It was delicious.',
      options: _feelings(['delicious', 'strange', 'boring']),
    ),
    WordChoiceItem(
      emoji: '🚲',
      promptKind: WordChoicePromptKind.firstTimeFeeling,
      situationLabel: 'First time riding a bike',
      yesterdayHint: 'I was ___.',
      speakGuide: 'I was scared.',
      options: _feelings(['scared', 'excited', 'tired']),
    ),
    WordChoiceItem(
      emoji: '🏊',
      promptKind: WordChoicePromptKind.firstTimeFeeling,
      situationLabel: 'First time swimming',
      yesterdayHint: 'I was ___.',
      speakGuide: 'I was nervous.',
      options: _feelings(['nervous', 'happy', 'confused']),
    ),
    WordChoiceItem(
      emoji: '🎤',
      promptKind: WordChoicePromptKind.firstTimeFeeling,
      situationLabel: 'First time singing on stage',
      yesterdayHint: 'I was ___.',
      speakGuide: 'I was nervous.',
      options: _feelings(['nervous', 'excited', 'surprised']),
    ),
    WordChoiceItem(
      emoji: '🏨',
      promptKind: WordChoicePromptKind.firstTimeFeeling,
      situationLabel: 'First time staying at a hotel',
      yesterdayHint: 'It was ___.',
      speakGuide: 'It was exciting.',
      options: _feelings(['exciting', 'comfortable', 'strange']),
    ),
    WordChoiceItem(
      emoji: '🚆',
      promptKind: WordChoicePromptKind.firstTimeFeeling,
      situationLabel: 'First train trip',
      yesterdayHint: 'I was ___.',
      speakGuide: 'I was excited.',
      options: _feelings(['excited', 'tired', 'surprised']),
    ),
    WordChoiceItem(
      emoji: '🍳',
      promptKind: WordChoicePromptKind.firstTimeFeeling,
      situationLabel: 'First time cooking',
      yesterdayHint: 'I was ___.',
      speakGuide: 'I was nervous.',
      options: _feelings(['nervous', 'proud', 'worried']),
    ),
    WordChoiceItem(
      emoji: '🎬',
      promptKind: WordChoicePromptKind.firstTimeFeeling,
      situationLabel: 'First time at a movie theater',
      yesterdayHint: 'It was ___.',
      speakGuide: 'It was exciting.',
      options: _feelings(['exciting', 'amazing', 'scary']),
    ),
    WordChoiceItem(
      emoji: '🗣️',
      promptKind: WordChoicePromptKind.firstTimeFeeling,
      situationLabel: 'First time speaking English',
      yesterdayHint: 'I was ___.',
      speakGuide: 'I was nervous.',
      options: _feelings(['nervous', 'excited', 'shy']),
    ),
    WordChoiceItem(
      emoji: '🐶',
      promptKind: WordChoicePromptKind.firstTimeFeeling,
      situationLabel: 'First time taking care of a pet',
      yesterdayHint: 'I was ___.',
      speakGuide: 'I was happy.',
      options: _feelings(['happy', 'nervous', 'worried']),
    ),
    WordChoiceItem(
      emoji: '🏖️',
      promptKind: WordChoicePromptKind.firstTimeFeeling,
      situationLabel: 'First time at the beach',
      yesterdayHint: 'I was ___.',
      speakGuide: 'I was excited.',
      options: _feelings(['excited', 'relaxed', 'surprised']),
    ),
    WordChoiceItem(
      emoji: '🎮',
      promptKind: WordChoicePromptKind.firstTimeFeeling,
      situationLabel: 'First video game',
      yesterdayHint: 'It was ___.',
      speakGuide: 'It was fun.',
      options: _feelings(['fun', 'exciting', 'difficult']),
    ),
    WordChoiceItem(
      emoji: '🎁',
      promptKind: WordChoicePromptKind.firstTimeFeeling,
      situationLabel: 'First surprise party',
      yesterdayHint: 'I was ___.',
      speakGuide: 'I was surprised.',
      options: _feelings(['surprised', 'happy', 'excited']),
    ),
    WordChoiceItem(
      emoji: '⭐',
      promptKind: WordChoicePromptKind.firstTimeFeeling,
      situationLabel: 'First big adventure',
      yesterdayHint: 'I was ___.',
      speakGuide: 'I was excited.',
      options: _feelings(['excited', 'nervous', 'amazed']),
    ),
  ];
}
