import 'dart:math';

import 'whats_happen_item.dart';

abstract final class WhatsHappenPools {
  static const dealCount = 5;

  static const poolStoriesBadDay = 'whats_happen_ee_stories_bad_day';

  static List<WhatsHappenItem>? poolFor(String poolId) {
    if (poolId == poolStoriesBadDay) return _storiesBadDay;
    return null;
  }

  static const promptEn = "What's happen?";

  /// Random pick, then order easy → hard.
  static List<WhatsHappenItem> deal(String poolId, {Random? random}) {
    final pool = poolFor(poolId);
    if (pool == null || pool.isEmpty) return const [];

    final rng = random ?? Random();
    final shuffled = List<WhatsHappenItem>.from(pool)..shuffle(rng);
    final selected = shuffled.take(dealCount).toList()
      ..sort((a, b) => a.difficulty.compareTo(b.difficulty));
    return selected;
  }

  /// Stories 3.7 — Bad Day picture sequences.
  static const _storiesBadDay = <WhatsHappenItem>[
    WhatsHappenItem(
      imageAsset: 'assets/images/whats_happen/bad_day_01_ice_cream.webp',
      difficulty: 1,
      sampleHint: 'He ___ his ice cream.',
      answerEn: 'He dropped his ice cream.',
    ),
    WhatsHappenItem(
      imageAsset: 'assets/images/whats_happen/bad_day_02_stayed_up.webp',
      difficulty: 2,
      answerEn: 'She stayed up late.',
      alternateAnswers: [
        'She studied all night.',
        'She was tired.',
      ],
    ),
    WhatsHappenItem(
      imageAsset: 'assets/images/whats_happen/bad_day_03_kite_tree.webp',
      difficulty: 3,
      answerEn: 'His kite got stuck in a tree.',
      alternateAnswers: [
        'The kite got stuck in a tree.',
        'His kite got caught in a tree.',
      ],
    ),
    WhatsHappenItem(
      imageAsset: 'assets/images/whats_happen/bad_day_04_spilled_water.webp',
      difficulty: 4,
      answerEn: 'She spilled her water.',
      alternateAnswers: [
        'She spilled her drink.',
      ],
    ),
    WhatsHappenItem(
      imageAsset: 'assets/images/whats_happen/bad_day_05_missed_bus.webp',
      difficulty: 5,
      answerEn: 'He missed the bus.',
    ),
    WhatsHappenItem(
      imageAsset: 'assets/images/whats_happen/bad_day_06_cookies.webp',
      difficulty: 6,
      answerEn: 'He dropped his cookies.',
      alternateAnswers: [
        'He spilled his cookies.',
        'He dropped the cookies.',
      ],
    ),
    WhatsHappenItem(
      imageAsset: 'assets/images/whats_happen/bad_day_07_umbrella.webp',
      difficulty: 7,
      answerEn: 'The wind blew her umbrella away.',
      alternateAnswers: [
        'She dropped her umbrella.',
        'Her umbrella blew away.',
      ],
    ),
    WhatsHappenItem(
      imageAsset: 'assets/images/whats_happen/bad_day_08_pencil.webp',
      difficulty: 8,
      answerEn: 'He broke his pencil.',
      alternateAnswers: [
        'His pencil broke.',
      ],
    ),
    WhatsHappenItem(
      imageAsset: 'assets/images/whats_happen/bad_day_09_burnt_cookies.webp',
      difficulty: 9,
      answerEn: 'She burnt her cookies.',
      alternateAnswers: [
        'She burned her cookies.',
        'She burned the cookies.',
      ],
    ),
  ];
}
