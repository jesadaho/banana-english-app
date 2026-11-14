import 'dart:math';

import 'story_builder_item.dart';

abstract final class StoryBuilderPools {
  static const dealCount = 5;
  static const world3DealCount = 8;

  static const poolStoriesBirthday = 'story_builder_ee_stories_birthday';
  static const poolStoriesFunny = 'story_builder_ee_stories_funny';
  static const poolStoriesFavorite = 'story_builder_ee_stories_favorite';

  static List<StoryBuilderItem>? poolFor(String poolId) {
    if (poolId == poolStoriesBirthday) return _storiesBirthday;
    if (poolId == poolStoriesFunny) return _storiesFunny;
    if (poolId == poolStoriesFavorite) return _storiesFavorite;
    return null;
  }

  static String promptEnFor(String poolId) {
    switch (poolId) {
      case poolStoriesFunny:
      case poolStoriesFavorite:
        return 'Look at the pictures and tell the story.';
      case poolStoriesBirthday:
      default:
        return 'Look at the emojis. Tell us what happened.';
    }
  }

  static int dealCountFor(String poolId) {
    if (poolId.contains('ee_stories')) return world3DealCount;
    return dealCount;
  }

  /// Random pick, then order easy → hard.
  static List<StoryBuilderItem> deal(String poolId, {Random? random}) {
    final pool = poolFor(poolId);
    if (pool == null || pool.isEmpty) return const [];

    final rng = random ?? Random();
    final size = dealCountFor(poolId);
    final shuffled = List<StoryBuilderItem>.from(pool)..shuffle(rng);
    final selected = shuffled.take(size).toList()
      ..sort((a, b) => a.difficulty.compareTo(b.difficulty));
    return selected;
  }

  /// Stories 3.4 — Birthday emoji sentence sets.
  static const _storiesBirthday = <StoryBuilderItem>[
    StoryBuilderItem(
      emoji: '🎂🎈',
      difficulty: 1,
      sampleHint: storyBuilderFirstRoundSampleHint,
      answerEn: 'I had a birthday party.',
    ),
    StoryBuilderItem(
      emoji: '🎁😊',
      difficulty: 2,
      answerEn: 'I got a gift and was happy.',
    ),
    StoryBuilderItem(
      emoji: '🍰👨‍👩‍👧',
      difficulty: 3,
      answerEn: 'I ate cake with my family.',
    ),
    StoryBuilderItem(
      emoji: '🎂👥',
      difficulty: 4,
      answerEn: 'I had a birthday party with my friends.',
    ),
    StoryBuilderItem(
      emoji: '🍕🎂',
      difficulty: 5,
      answerEn: 'We ate pizza at my birthday party.',
    ),
    StoryBuilderItem(
      emoji: '🎁👦',
      difficulty: 6,
      answerEn: 'I got a gift from my friend.',
    ),
    StoryBuilderItem(
      emoji: '🎉👨‍👩‍👧',
      difficulty: 7,
      answerEn: 'My family came and we celebrated together.',
    ),
    StoryBuilderItem(
      emoji: '👥🎂🍰',
      difficulty: 8,
      answerEn: 'My friends came and we ate cake.',
    ),
    StoryBuilderItem(
      emoji: '🎁📸😊',
      difficulty: 9,
      answerEn: 'I got a gift, took a photo, and was happy.',
    ),
    StoryBuilderItem(
      emoji: '🎂🍰🎉',
      difficulty: 10,
      answerEn: 'We ate cake and celebrated together.',
    ),
    StoryBuilderItem(
      emoji: '👨‍👩‍👧🎂📸',
      difficulty: 11,
      answerEn: 'I had a birthday party with my family and took photos.',
    ),
    StoryBuilderItem(
      emoji: '👥🎁🍰',
      difficulty: 12,
      answerEn: 'My friends came, and we got cake and gifts.',
    ),
    StoryBuilderItem(
      emoji: '🎂🎁😊',
      difficulty: 13,
      answerEn: 'I had a birthday party and got a gift.',
    ),
    StoryBuilderItem(
      emoji: '🍕🍰🎉',
      difficulty: 14,
      answerEn: 'We ate pizza and cake and celebrated together.',
    ),
    StoryBuilderItem(
      emoji: '🎂🎁🍰📸',
      difficulty: 15,
      answerEn:
          'I had a birthday party, got a gift, ate cake, and took photos.',
    ),
  ];

  /// Stories 3.6 — Funny Story picture sequences (always with →).
  static const _storiesFunny = <StoryBuilderItem>[
    StoryBuilderItem(
      emoji: '🎒 → 🏫 → 😱 → 🏃',
      storyTitle: 'Forgot My Bag',
      difficulty: 1,
      answerEn: 'I forgot my bag, so I went back home.',
    ),
    StoryBuilderItem(
      emoji: '📱 → 😰 → 🔍 → 😂',
      storyTitle: 'Lost My Phone',
      difficulty: 2,
      answerEn: 'I lost my phone, looked for it, and found it.',
    ),
    StoryBuilderItem(
      emoji: '🚌 → 😕 → 🏙️ → 😂',
      storyTitle: 'Wrong Bus',
      difficulty: 3,
      answerEn: 'I took the wrong bus and went to the wrong place.',
    ),
    StoryBuilderItem(
      emoji: '🥤 → 💦 → 👕 → 😂',
      storyTitle: 'Spilled My Drink',
      difficulty: 4,
      answerEn: 'I spilled my drink and my shirt got wet.',
    ),
    StoryBuilderItem(
      emoji: '🎂 → 😱 → 💥 → 😂',
      storyTitle: 'Falling Cake',
      difficulty: 5,
      answerEn: 'I dropped the cake and everyone laughed.',
    ),
    StoryBuilderItem(
      emoji: '🎒 → 🏫 → 😨 → 😂',
      storyTitle: 'Forgot Homework',
      difficulty: 6,
      answerEn: 'I forgot my homework, and the teacher asked me about it.',
    ),
    StoryBuilderItem(
      emoji: '📸 → 😐 → 🤣',
      storyTitle: 'Funny Photo',
      difficulty: 7,
      answerEn: 'I took a photo, looked at it, and laughed.',
    ),
    StoryBuilderItem(
      emoji: '🚪 → 😕 → 🏠 → 😂',
      storyTitle: 'Wrong Door',
      difficulty: 8,
      answerEn: 'I opened the wrong door and was surprised.',
    ),
    StoryBuilderItem(
      emoji: '🌧️ → 👟💦 → 😩 → 😂',
      storyTitle: 'Wet Shoes',
      difficulty: 9,
      answerEn: 'I walked in the rain and my shoes got wet.',
    ),
    StoryBuilderItem(
      emoji: '🍳 → 🔥 → 😱 → 😂',
      storyTitle: 'Burnt Dinner',
      difficulty: 10,
      answerEn: 'I cooked dinner and burned it.',
    ),
    StoryBuilderItem(
      emoji: '🚌 → 🏃 → 😭 → 🚶',
      storyTitle: 'Missed the Bus',
      difficulty: 11,
      answerEn: 'I ran for the bus, missed it, and walked home.',
    ),
    StoryBuilderItem(
      emoji: '🐱 → 🍽️ → 💥 → 😂',
      storyTitle: 'Cat Trouble',
      difficulty: 12,
      answerEn: 'The cat jumped on the table and everything fell.',
    ),
    StoryBuilderItem(
      emoji: '🎁 → 😲 → 😂',
      storyTitle: 'Birthday Surprise',
      difficulty: 13,
      answerEn: 'I opened the gift and was surprised.',
    ),
    StoryBuilderItem(
      emoji: '🚶 → 🍌 → 😱 → 😂',
      storyTitle: 'Fell Down',
      difficulty: 14,
      answerEn: 'I slipped on a banana and everyone laughed.',
    ),
    StoryBuilderItem(
      emoji: '😴 → ⏰ → 🏃 → 🚌 → 😂',
      storyTitle: 'Crazy Morning',
      difficulty: 15,
      answerEn: 'I woke up late, ran, and missed the bus.',
    ),
  ];

  /// Stories 3.9 — Favorite Memory picture sequences (always with →).
  static const _storiesFavorite = <StoryBuilderItem>[
    StoryBuilderItem(
      emoji: '👨‍👩‍👧 → 🚗 → 🏖️ → 😊',
      storyTitle: 'Family Trip',
      difficulty: 1,
      answerEn: 'We went to the beach. I was happy.',
    ),
    StoryBuilderItem(
      emoji: '🎂 → 👨‍👩‍👧 → 🍰 → ❤️',
      storyTitle: 'Birthday',
      difficulty: 2,
      answerEn: 'We had a birthday party. We ate cake together.',
    ),
    StoryBuilderItem(
      emoji: '🏫 → 🚌 → 🏞️ → 📸',
      storyTitle: 'School Trip',
      difficulty: 3,
      answerEn: 'We went on a school trip. We took photos.',
    ),
    StoryBuilderItem(
      emoji: '🏖️ → 🏊 → 🍜 → 😄',
      storyTitle: 'Beach Day',
      difficulty: 4,
      answerEn: 'I swam and ate lunch. I had fun.',
    ),
    StoryBuilderItem(
      emoji: '👥 → ☕ → 🗣️ → 😊',
      storyTitle: 'Meeting a Friend',
      difficulty: 5,
      answerEn: 'I met my friend. We talked and had coffee.',
    ),
    StoryBuilderItem(
      emoji: '👨‍👩‍👧 → 🍽️ → 😂 → ❤️',
      storyTitle: 'Family Dinner',
      difficulty: 6,
      answerEn: 'We had dinner together. We talked and laughed.',
    ),
    StoryBuilderItem(
      emoji: '🎁 → 😲 → 😊 → ❤️',
      storyTitle: 'A Special Gift',
      difficulty: 7,
      answerEn: 'I got a special gift. I was surprised and happy.',
    ),
    StoryBuilderItem(
      emoji: '🎫 → 🎤 → 🎶 → 🤩',
      storyTitle: 'First Concert',
      difficulty: 8,
      answerEn: 'I went to a concert. It was amazing.',
    ),
    StoryBuilderItem(
      emoji: '🏖️ → ⚽ → 🍕 → 😂',
      storyTitle: 'Fun Weekend',
      difficulty: 9,
      answerEn: 'I played football. We ate pizza and had fun.',
    ),
    StoryBuilderItem(
      emoji: '✈️ → 🏨 → 🗺️ → 📸',
      storyTitle: 'Vacation Memory',
      difficulty: 10,
      answerEn: 'I went on vacation. I visited many places and took photos.',
    ),
    StoryBuilderItem(
      emoji: '🏫 → ⚽ → 🏆 → 😄',
      storyTitle: 'Best Day at School',
      difficulty: 11,
      answerEn: 'We played football. We won the game.',
    ),
    StoryBuilderItem(
      emoji: '🏠 → 🚪 → 🎁 → 😲',
      storyTitle: 'A Surprise',
      difficulty: 12,
      answerEn: 'My friends came to my house. They gave me a gift.',
    ),
    StoryBuilderItem(
      emoji: '🌧️ → 🏠 → 🍿 → 😊',
      storyTitle: 'Rainy Day',
      difficulty: 13,
      answerEn: 'It rained, so we stayed home and watched a movie.',
    ),
    StoryBuilderItem(
      emoji: '🗺️ → 🏞️ → 📸 → ❤️',
      storyTitle: 'Favorite Place',
      difficulty: 14,
      answerEn:
          'I went to my favorite place. I took photos because it was beautiful.',
    ),
    StoryBuilderItem(
      emoji: '👨‍👩‍👧 → 🏖️ → 📸 → ❤️',
      storyTitle: 'My Favorite Memory',
      difficulty: 15,
      answerEn: 'We went to the beach with my family. I took photos.',
      isFreeStory: true,
    ),
  ];
}
