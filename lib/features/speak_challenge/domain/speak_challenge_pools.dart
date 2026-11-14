import 'dart:math';

import 'speak_challenge_item.dart';

/// Static Speak Challenge pools + fixed 5-slot deal.
abstract final class SpeakChallengePools {
  static const dealCount = 5;
  static const world3DealCount = 8;

  static const poolEverydayLife1 = 'speak_challenge_ee_everyday_life_1';
  static const poolAboutMeSocial = 'speak_challenge_ee_about_me_social';
  static const poolAboutMeWeather = 'speak_challenge_ee_about_me_weather';
  static const poolEverydayLifeHotel = 'speak_challenge_ee_everyday_life_hotel';
  static const poolEverydayLifePharmacy =
      'speak_challenge_ee_everyday_life_pharmacy';
  static const poolEverydayLifeSurvival =
      'speak_challenge_ee_everyday_life_survival';
  static const poolStoriesLastWeekend =
      'speak_challenge_ee_stories_last_weekend';
  static const poolStoriesVacation = 'speak_challenge_ee_stories_vacation';
  static const poolStoriesSchool = 'speak_challenge_ee_stories_school';
  static const poolStoriesBirthday = 'speak_challenge_ee_stories_birthday';
  static const poolStoriesLastNight = 'speak_challenge_ee_stories_last_night';

  static const _world3ShufflePools = {
    poolStoriesLastWeekend,
    poolStoriesVacation,
    poolStoriesSchool,
    poolStoriesBirthday,
    poolStoriesLastNight,
  };

  static List<SpeakChallengeItem>? poolFor(String poolId) {
    if (poolId == poolEverydayLife1) return _everydayLife1;
    if (poolId == poolAboutMeSocial) return _aboutMeSocial;
    if (poolId == poolAboutMeWeather) return _aboutMeWeather;
    if (poolId == poolEverydayLifeHotel) return _everydayLifeHotel;
    if (poolId == poolEverydayLifePharmacy) return _everydayLifePharmacy;
    if (poolId == poolEverydayLifeSurvival) return _everydayLifeSurvival;
    if (poolId == poolStoriesLastWeekend) return _storiesLastWeekend;
    if (poolId == poolStoriesVacation) return _storiesVacation;
    if (poolId == poolStoriesSchool) return _storiesSchool;
    if (poolId == poolStoriesBirthday) return _storiesBirthday;
    if (poolId == poolStoriesLastNight) return _storiesLastNight;
    return null;
  }

  static String? packSubtitleFor(String poolId) {
    if (poolId == poolStoriesBirthday) return 'Birthday';
    if (poolId == poolStoriesLastNight) return 'Last Night';
    return null;
  }

  static String? packTaglineFor(String poolId) {
    if (poolId == poolStoriesBirthday) return 'Say it in English.';
    if (poolId == poolStoriesLastNight) {
      return 'Answer with was/were … or I was … when …';
    }
    return null;
  }

  static String? packTypeLabelFor(String poolId) {
    if (poolId == poolStoriesBirthday) return '🇹🇭 Thai → English';
    return null;
  }

  static String headerEmojiFor(String poolId) {
    if (poolId == poolStoriesBirthday) return '🎂';
    if (poolId == poolStoriesLastNight) return '🌙';
    return '🗣️';
  }

  /// World 3 (Stories) mini-games deal 8 per run.
  static bool _isWorld3Pool(String poolId) => poolId.contains('ee_stories');

  static int dealCountFor(String poolId) {
    if (_isWorld3Pool(poolId)) return world3DealCount;
    return dealCount;
  }

  /// Deal exactly 5 rounds: Easy → Emoji → Easy → Situation → Mixed.
  /// World 3 Speak Challenge pools: shuffle and deal [world3DealCount].
  static List<SpeakChallengeItem> deal(String poolId, {Random? random}) {
    if (_world3ShufflePools.contains(poolId)) {
      return _dealShuffle(
        poolId,
        count: dealCountFor(poolId),
        random: random,
      );
    }

    final pool = poolFor(poolId);
    if (pool == null || pool.isEmpty) return const [];

    final rng = random ?? Random();
    final easy = pool
        .where((i) => i.type == SpeakChallengeType.thaiToEnglish)
        .toList(growable: true)
      ..shuffle(rng);
    final emoji = pool
        .where((i) => i.type == SpeakChallengeType.emojiToEnglish)
        .toList(growable: true)
      ..shuffle(rng);
    final situation = pool
        .where((i) => i.type == SpeakChallengeType.situation)
        .toList(growable: true)
      ..shuffle(rng);
    final mixed = pool
        .where((i) => i.type == SpeakChallengeType.mixed)
        .toList(growable: true)
      ..shuffle(rng);

    if (easy.length < 2 || emoji.isEmpty || situation.isEmpty) {
      return const [];
    }

    final SpeakChallengeItem fifth;
    if (mixed.isNotEmpty) {
      fifth = mixed[0];
    } else if (situation.length >= 2) {
      fifth = situation[1];
    } else {
      return const [];
    }

    return [
      easy[0],
      emoji[0],
      easy[1],
      situation[0],
      fifth,
    ];
  }

  static List<SpeakChallengeItem> _dealShuffle(
    String poolId, {
    required int count,
    Random? random,
  }) {
    final pool = poolFor(poolId);
    if (pool == null || pool.isEmpty) return const [];
    final rng = random ?? Random();
    final deal = List<SpeakChallengeItem>.from(pool)..shuffle(rng);
    if (deal.length <= count) return deal;
    return deal.sublist(0, count);
  }

  /// Pool spanning Everyday English 2.1–2.4 content.
  static const _everydayLife1 = <SpeakChallengeItem>[
    // —— Type A — Thai → English (Easy) ——
    // Shopping
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '🛍️',
      promptTh: 'ฉันกำลังหาเสื้อ',
      answerEn: "I'm looking for a shirt.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '🛍️',
      promptTh: 'ฉันกำลังหารองเท้า',
      answerEn: "I'm looking for shoes.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '🛍️',
      promptTh: 'ฉันกำลังหาหมวก',
      answerEn: "I'm looking for a cap.",
    ),
    // Restaurant
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '🍗',
      promptTh: 'ฉันต้องการไก่',
      answerEn: "I'd like chicken.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '🥤',
      promptTh: 'ฉันต้องการน้ำ',
      answerEn: "I'd like water.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '🍗🥤',
      promptTh: 'ฉันต้องการไก่กับน้ำ',
      answerEn: "I'd like chicken and water.",
    ),
    // Coffee
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '☕',
      promptTh: 'ขอกาแฟหนึ่งแก้ว',
      answerEn: 'Can I get a coffee?',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '🍰',
      promptTh: 'ขอเค้กหนึ่งชิ้น',
      answerEn: 'Can I get a cake?',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '🧊☕',
      promptTh: 'ขอกาแฟเย็น',
      answerEn: 'Can I get an iced coffee?',
    ),
    // Explore
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '🗺️',
      promptTh: 'ฉันกำลังหาพิพิธภัณฑ์',
      answerEn: "I'm looking for the museum.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '🗺️',
      promptTh: 'สวนสาธารณะอยู่ที่ไหน',
      answerEn: 'Where is the park?',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '🛕',
      promptTh: 'วัดอยู่ที่ไหน',
      answerEn: 'Where is the temple?',
    ),

    // —— Type B — Emoji → English (Medium) ——
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '👕🔍',
      answerEn: "I'm looking for a shirt.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '👟🔍',
      answerEn: "I'm looking for shoes.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '🍗🙋',
      answerEn: "I'd like chicken.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '🥤🙋',
      answerEn: "I'd like water.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '☕🙋',
      answerEn: 'Can I get a coffee?',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '🍰🙋',
      answerEn: 'Can I get a cake?',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '🏛️❓',
      answerEn: 'Where is the museum?',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '🌳❓',
      answerEn: 'Where is the park?',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '🛕❓',
      answerEn: 'Where is the temple?',
    ),

    // —— Type C — Situation (Hard) ——
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🛍️',
      npcName: 'พนักงาน',
      npcLineEn: 'Can I help you?',
      answerEn: "I'm looking for a shirt.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🍽️',
      npcName: 'Waiter',
      npcLineEn: 'Are you ready to order?',
      answerEn: "I'd like chicken.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '☕',
      npcName: 'Barista',
      npcLineEn: 'What can I get for you?',
      answerEn: 'Can I get a coffee?',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🗺️',
      npcName: 'Local Guide',
      npcLineEn: 'Hello! How can I help you?',
      answerEn: 'Where is the museum?',
    ),

    // —— Type D — Mixed Sentence (Hard) ——
    SpeakChallengeItem(
      type: SpeakChallengeType.mixed,
      emoji: '👕☕',
      promptTh: 'ฉันกำลังหาเสื้อ แล้วก็อยากได้กาแฟ',
      answerEn: "I'm looking for a shirt, and can I get a coffee?",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.mixed,
      emoji: '🍗🥤',
      promptTh: 'ฉันต้องการไก่กับน้ำ',
      answerEn: "I'd like chicken and water.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.mixed,
      emoji: '🏛️❓',
      promptTh: 'ขอโทษครับ พิพิธภัณฑ์อยู่ที่ไหน',
      answerEn: 'Excuse me. Where is the museum?',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.mixed,
      emoji: '☕🧊',
      promptTh: 'ขอกาแฟเย็นหนึ่งแก้ว',
      answerEn: 'Can I get an iced coffee?',
    ),
  ];

  /// About Me — Social Challenge after Friends & Social (1.8).
  static const _aboutMeSocial = <SpeakChallengeItem>[
    // —— Type A — Thai → English ——
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '👨',
      promptTh: 'เขาเป็นคนตลก',
      answerEn: 'He is funny.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '👩',
      promptTh: 'เธอฉลาดมาก',
      answerEn: 'She is smart.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '👬',
      promptTh: 'พวกเราดูหนังด้วยกัน',
      answerEn: 'We watch movies together.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '👥',
      promptTh: 'พวกเขาทำงานที่บริษัท',
      answerEn: 'They work at a company.',
    ),

    // —— Type B — Emoji → English (no hint) ——
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '👩😊',
      answerEn: 'She is kind.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '👨📚',
      answerEn: 'He reads books.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '👥🍕',
      answerEn: 'They eat pizza together.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '👬🎮',
      answerEn: 'We play games together.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '👥⚽',
      answerEn: 'They play soccer.',
    ),

    // —— Type C — Situation ——
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '👨🏃',
      npcName: 'AI Coach',
      npcLineEn: 'What does he do?',
      answerEn: 'He runs.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '👩☕',
      npcName: 'AI Coach',
      npcLineEn: 'What does she drink?',
      answerEn: 'She drinks coffee.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '👥🍕',
      npcName: 'AI Coach',
      npcLineEn: 'What do they eat?',
      answerEn: 'They eat pizza.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '👬🎮',
      npcName: 'AI Coach',
      npcLineEn: 'What do you do together?',
      answerEn: 'We play games together.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '👥⚽',
      npcName: 'AI Coach',
      npcLineEn: 'What do they play?',
      answerEn: 'They play soccer.',
    ),

    // —— Type D — Mixed ——
    SpeakChallengeItem(
      type: SpeakChallengeType.mixed,
      emoji: '👨😂 👬🎬',
      answerEn: 'He is funny, and we watch movies together.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.mixed,
      emoji: '👩🤓 👥🏢',
      answerEn: 'She is smart, and they work at a company.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.mixed,
      emoji: '👩😊 👥🍕',
      answerEn: 'She is kind, and they eat pizza together.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.mixed,
      emoji: '👨📚 👬🎮',
      answerEn: 'He reads books, and we play games together.',
    ),
  ];

  /// About Me — Weather Challenge after Weather (1.9).
  static const _aboutMeWeather = <SpeakChallengeItem>[
    // —— Type A — Thai → English ——
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '☀️',
      promptTh: 'วันนี้อากาศแดดออก',
      answerEn: "It's sunny today.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '🌧️',
      promptTh: 'วันนี้ฝนตก',
      answerEn: "It's rainy today.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '🥶',
      promptTh: 'วันนี้อากาศหนาว',
      answerEn: "It's cold today.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '🔥',
      promptTh: 'ฉันชอบอากาศร้อน',
      answerEn: 'I like hot weather.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '☀️',
      promptTh: 'ฉันชอบอากาศแดดออก',
      answerEn: 'I like sunny weather.',
    ),

    // —— Type B — Emoji → English ——
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '🌧️👎',
      answerEn: "I don't like rainy weather.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '🔥',
      answerEn: "It's hot today.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '🥶👍',
      answerEn: 'I like cold weather.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '☀️',
      answerEn: "It's sunny today.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '🌧️',
      answerEn: "It's rainy today.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '☁️',
      answerEn: "It's cloudy today.",
    ),

    // —— Type C — Situation ——
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '☀️',
      npcName: 'AI Coach',
      npcLineEn: "How's the weather today?",
      answerEn: "It's sunny today.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🔥',
      npcName: 'AI Coach',
      npcLineEn: 'Do you like hot weather?',
      answerEn: 'Yes, I do.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🌧️',
      npcName: 'AI Coach',
      npcLineEn: "What's the weather like today?",
      answerEn: "It's rainy today.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🥶',
      npcName: 'AI Coach',
      npcLineEn: 'Do you like cold weather?',
      answerEn: "No, I don't.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '☁️',
      npcName: 'AI Coach',
      npcLineEn: 'Is it cloudy today?',
      answerEn: 'Yes, it is.',
    ),
  ];

  /// Everyday Life — Travel Pack after Hotel (2.7).
  static const _everydayLifeHotel = <SpeakChallengeItem>[
    // —— Type A — Thai → English ——
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '👨',
      promptTh: 'ผมจองห้องไว้แล้ว',
      answerEn: 'I have a reservation.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '👩',
      promptTh: 'ผมต้องการเช็กอิน',
      answerEn: "I'd like to check in.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '👨',
      promptTh: 'ห้องของผมอยู่ชั้นไหน',
      answerEn: 'Which floor is my room on?',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '👩',
      promptTh: 'ผมต้องการกุญแจห้อง',
      answerEn: 'I need my room key.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '👨',
      promptTh: 'อาหารเช้ากี่โมง',
      answerEn: 'What time is breakfast?',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '👩',
      promptTh: 'ขอบคุณมาก',
      answerEn: 'Thank you very much.',
    ),

    // —— Type B — Emoji → English ——
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '🏨📅',
      answerEn: 'I have a reservation.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '🧳🏨',
      answerEn: "I'd like to check in.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '🔑🙋',
      answerEn: 'I need my room key.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '🛏️❓',
      answerEn: 'Where is my room?',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '🍳⏰',
      answerEn: 'What time is breakfast?',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '🛗❓',
      answerEn: 'Where is the elevator?',
    ),

    // —— Type C — Situation (receptionist) ——
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🏨',
      npcName: 'Receptionist',
      npcLineEn: 'Do you have a reservation?',
      answerEn: 'I have a reservation.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🧳',
      npcName: 'Receptionist',
      npcLineEn: 'How can I help you?',
      answerEn: "I'd like to check in.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🔑',
      npcName: 'Receptionist',
      npcLineEn: 'Here you go. Anything else?',
      answerEn: 'I need my room key.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🍳',
      npcName: 'Receptionist',
      npcLineEn: 'Is there anything else I can help with?',
      answerEn: 'What time is breakfast?',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🛗',
      npcName: 'Receptionist',
      npcLineEn: 'Your room is ready. Need directions?',
      answerEn: 'Where is the elevator?',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🧳🏨',
      npcName: 'Receptionist',
      npcLineEn: 'Welcome to our hotel!',
      answerEn: "I'd like to check in.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🏨📅',
      npcName: 'Receptionist',
      npcLineEn: 'How can I help you?',
      answerEn: 'I have a reservation.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🍳⏰',
      npcName: 'Receptionist',
      npcLineEn: 'Sure.',
      answerEn: 'What time is breakfast?',
    ),

    // —— Type D — Mixed ——
    SpeakChallengeItem(
      type: SpeakChallengeType.mixed,
      emoji: '🏨🧳',
      promptTh: 'ผมจองห้องไว้แล้ว และต้องการเช็กอิน',
      answerEn: "I have a reservation, and I'd like to check in.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.mixed,
      emoji: '🔑🍳',
      promptTh: 'ผมต้องการกุญแจห้อง แล้วอาหารเช้ากี่โมง',
      answerEn: 'I need my room key. What time is breakfast?',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.mixed,
      emoji: '🛏️🛗',
      promptTh: 'ห้องของผมอยู่ชั้นไหน และลิฟต์อยู่ที่ไหน',
      answerEn: 'Which floor is my room on? Where is the elevator?',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.mixed,
      emoji: '🏨🙏',
      promptTh: 'ผมต้องการเช็กอิน ขอบคุณมาก',
      answerEn: "I'd like to check in. Thank you very much.",
    ),
  ];

  /// Everyday Life — Health Pack after Pharmacy (2.9).
  static const _everydayLifePharmacy = <SpeakChallengeItem>[
    // —— Type A — Thai → English ——
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '👨',
      promptTh: 'ผมปวดหัว',
      answerEn: 'I have a headache.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '👩',
      promptTh: 'ผมเป็นไข้',
      answerEn: 'I have a fever.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '👨',
      promptTh: 'ผมไอ',
      answerEn: 'I have a cough.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '👩',
      promptTh: 'ผมต้องการยา',
      answerEn: 'I need some medicine.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '👨',
      promptTh: 'ร้านขายยาอยู่ที่ไหน',
      answerEn: 'Where is the pharmacy?',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '👩',
      promptTh: 'ขอบคุณครับ',
      answerEn: 'Thank you.',
    ),

    // —— Type B — Emoji → English ——
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '🤕🤲',
      answerEn: 'I have a headache.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '🤒🌡️',
      answerEn: 'I have a fever.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '😷🤧',
      answerEn: 'I have a cough.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '💊🙋',
      answerEn: 'I need some medicine.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '❓💊🏪',
      answerEn: 'Where is the pharmacy?',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '😊🙏',
      answerEn: 'Thank you.',
    ),

    // —— Type C — AI Challenge (situation) ——
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🤕🤲',
      npcName: 'Pharmacist',
      npcLineEn: 'How are you feeling?',
      answerEn: 'I have a headache.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '💊🙋',
      npcName: 'Pharmacist',
      npcLineEn: 'What do you need?',
      answerEn: 'I need some medicine.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '❓💊🏪',
      npcName: 'Local',
      npcLineEn: 'What are you looking for?',
      answerEn: 'Where is the pharmacy?',
    ),

    // —— Type D — Mixed ——
    SpeakChallengeItem(
      type: SpeakChallengeType.mixed,
      emoji: '🤒💊',
      promptTh: 'ผมเป็นไข้ และต้องการยา',
      answerEn: 'I have a fever, and I need some medicine.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.mixed,
      emoji: '🤕🙏',
      promptTh: 'ผมปวดหัว ขอบคุณครับ',
      answerEn: 'I have a headache. Thank you.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.mixed,
      emoji: '😷💊',
      promptTh: 'ผมไอ และต้องการยา',
      answerEn: 'I have a cough, and I need some medicine.',
    ),
  ];

  /// Everyday Life — Emergency Pack after Survival English (2.10).
  static const _everydayLifeSurvival = <SpeakChallengeItem>[
    // —— Type A — Thai → English ——
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '👨',
      promptTh: 'ช่วยด้วย!',
      answerEn: 'Help!',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '👩',
      promptTh: 'โทรหาตำรวจ',
      answerEn: 'Call the police.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '👨',
      promptTh: 'โทรเรียกรถพยาบาล',
      answerEn: 'Call an ambulance.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '👩',
      promptTh: 'ผมหลงทาง',
      answerEn: "I'm lost.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '👨',
      promptTh: 'ผมต้องการความช่วยเหลือ',
      answerEn: 'I need help.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '👩',
      promptTh: 'มันอันตราย',
      answerEn: "It's dangerous.",
    ),

    // —— Type B — Emoji → English ——
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '🆘🙋',
      answerEn: 'Help!',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '🚓📞',
      answerEn: 'Call the police.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '🚑📞',
      answerEn: 'Call an ambulance.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '🗺️😵',
      answerEn: "I'm lost.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '🙋🆘',
      answerEn: 'I need help.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.emojiToEnglish,
      emoji: '⚠️😨',
      answerEn: "It's dangerous.",
    ),

    // —— Type C — AI Challenge (situation) ——
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🗺️😵',
      npcName: 'Local',
      npcLineEn: "What's wrong?",
      answerEn: "I'm lost.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🙋🆘',
      npcName: 'Local',
      npcLineEn: 'What do you need?',
      answerEn: 'I need help.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🚑📞',
      npcName: 'Local',
      npcLineEn: 'What should I do?',
      answerEn: 'Call an ambulance.',
    ),

    // —— Type D — Mixed ——
    SpeakChallengeItem(
      type: SpeakChallengeType.mixed,
      emoji: '🆘🗺️',
      promptTh: 'ช่วยด้วย! ผมหลงทาง',
      answerEn: "Help! I'm lost.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.mixed,
      emoji: '⚠️🙋',
      promptTh: 'มันอันตราย ผมต้องการความช่วยเหลือ',
      answerEn: "It's dangerous. I need help.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.mixed,
      emoji: '🚓🚑',
      promptTh: 'โทรหาตำรวจ และโทรเรียกรถพยาบาล',
      answerEn: 'Call the police, and call an ambulance.',
    ),
  ];

  /// Stories 3.2 — Last Weekend Q&A after lesson 3.2.
  static const _storiesLastWeekend = <SpeakChallengeItem>[
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🏖️',
      npcName: 'Question',
      npcLineEn: 'What did you do last weekend?',
      answerEn: 'I went to the beach.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🛍️',
      npcName: 'Question',
      npcLineEn: 'What did you do on Saturday?',
      answerEn: 'I went shopping.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '⚽',
      npcName: 'Question',
      npcLineEn: 'What did you do with your friends?',
      answerEn: 'I played football.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🎬',
      npcName: 'Question',
      npcLineEn: 'What did you do on Saturday night?',
      answerEn: 'I watched a movie.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🍽️',
      npcName: 'Question',
      npcLineEn: 'Where did you have dinner?',
      answerEn: 'I had dinner at a restaurant.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '📸',
      npcName: 'Question',
      npcLineEn: 'What did you take at the beach?',
      answerEn: 'I took many photos.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '👥',
      npcName: 'Question',
      npcLineEn: 'Who did you see last weekend?',
      answerEn: 'I saw my friends.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '😄',
      npcName: 'Question',
      npcLineEn: 'Did you have fun?',
      answerEn: 'Yes, I did.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🏠',
      npcName: 'Question',
      npcLineEn: 'When did you come home?',
      answerEn: 'I came home late.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '👕',
      npcName: 'Question',
      npcLineEn: 'What did you buy?',
      answerEn: 'I bought a new shirt.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '☕',
      npcName: 'Question',
      npcLineEn: 'What did you have at the café?',
      answerEn: 'I had coffee.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🛋️',
      npcName: 'Question',
      npcLineEn: 'What did you do on Sunday?',
      answerEn: 'I stayed at home.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '📚',
      npcName: 'Question',
      npcLineEn: 'What did you study?',
      answerEn: 'I studied English.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🧹',
      npcName: 'Question',
      npcLineEn: 'What did you do at home?',
      answerEn: 'I cleaned my room.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '❤️',
      npcName: 'Question',
      npcLineEn: 'How was your weekend?',
      answerEn: 'It was great.',
    ),
  ];

  /// Stories 3.3 — Vacation scenes with Past Simple sentence hints.
  static const _storiesVacation = <SpeakChallengeItem>[
    SpeakChallengeItem(
      type: SpeakChallengeType.pastSimpleScene,
      emoji: '✈️',
      sentenceHint: 'I ____ to Japan.',
      expectedVerbs: 'go, travel, fly, take',
      answerEn: 'I flew to Japan.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.pastSimpleScene,
      emoji: '🇯🇵',
      sentenceHint: 'I ____ to Japan.',
      expectedVerbs: 'go, visit, travel',
      answerEn: 'I went to Japan.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.pastSimpleScene,
      emoji: '🇰🇷',
      sentenceHint: 'I ____ to Korea.',
      expectedVerbs: 'go, visit, travel',
      answerEn: 'I visited Korea.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.pastSimpleScene,
      emoji: '🏨',
      sentenceHint: 'I ____ at a hotel.',
      expectedVerbs: 'stay, sleep, check in',
      answerEn: 'I stayed at a hotel.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.pastSimpleScene,
      emoji: '📸',
      sentenceHint: 'I ____ many photos.',
      expectedVerbs: 'take, see',
      answerEn: 'I took many photos.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.pastSimpleScene,
      emoji: '🍜',
      sentenceHint: 'I ____ ramen.',
      expectedVerbs: 'eat, try, order',
      answerEn: 'I ate ramen.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.pastSimpleScene,
      emoji: '🏖️',
      sentenceHint: 'I ____ to the beach.',
      expectedVerbs: 'go, swim, relax, play',
      answerEn: 'I went to the beach.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.pastSimpleScene,
      emoji: '🗺️',
      sentenceHint: 'I ____ many places.',
      expectedVerbs: 'visit, see, explore',
      answerEn: 'I visited many places.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.pastSimpleScene,
      emoji: '🛍️',
      sentenceHint: 'I ____ some souvenirs.',
      expectedVerbs: 'shop, buy, look',
      answerEn: 'I bought some souvenirs.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.pastSimpleScene,
      emoji: '👨‍👩‍👧',
      sentenceHint: 'I ____ with my family.',
      expectedVerbs: 'go, travel, visit',
      answerEn: 'I went with my family.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.pastSimpleScene,
      emoji: '🚆',
      sentenceHint: 'I ____ the train.',
      expectedVerbs: 'take, ride, go',
      answerEn: 'I took the train.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.pastSimpleScene,
      emoji: '🏨🧳',
      sentenceHint: 'I ____ at the hotel.',
      expectedVerbs: 'arrive, stay, check in',
      answerEn: 'I arrived at the hotel.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.pastSimpleScene,
      emoji: '🍜📸',
      sentenceHint: 'I ____ ramen and ____ photos.',
      expectedVerbs: 'eat, take, enjoy',
      answerEn: 'I ate ramen and took photos.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.pastSimpleScene,
      emoji: '🏖️👨‍👩‍👧',
      sentenceHint: 'I ____ to the beach with my family.',
      expectedVerbs: 'go, swim, play, enjoy',
      answerEn: 'I went to the beach with my family.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.pastSimpleScene,
      emoji: '✈️🏨🍜📸',
      sentenceHint:
          'I ____ to Japan, ____ at a hotel, ____ ramen, and ____ many photos.',
      expectedVerbs: 'go, stay, eat, take, visit',
      answerEn:
          'I went to Japan, stayed at a hotel, ate ramen, and took many photos.',
    ),
  ];

  /// Stories 3.5 — School Memories Q&A after lesson 3.5.
  static const _storiesSchool = <SpeakChallengeItem>[
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '📚',
      npcName: 'Question',
      npcLineEn: 'What did you study at school?',
      answerEn: 'I studied English.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '⚽',
      npcName: 'Question',
      npcLineEn: 'What did you play at school?',
      answerEn: 'I played football.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '📝',
      npcName: 'Question',
      npcLineEn: 'Did you like homework?',
      answerEn: "No, I didn't.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '❤️',
      npcName: 'Question',
      npcLineEn: 'What subject did you like?',
      answerEn: 'I liked English.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🏫',
      npcName: 'Question',
      npcLineEn: 'Did you like your school?',
      answerEn: 'Yes, I did.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '👥',
      npcName: 'Question',
      npcLineEn: 'Who did you play with?',
      answerEn: 'I played with my friends.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '📖',
      npcName: 'Question',
      npcLineEn: 'What did you read?',
      answerEn: 'I read books.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🍱',
      npcName: 'Question',
      npcLineEn: 'What did you eat at school?',
      answerEn: 'I ate lunch.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🚌',
      npcName: 'Question',
      npcLineEn: 'How did you go to school?',
      answerEn: 'I went by bus.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '👨‍🏫',
      npcName: 'Question',
      npcLineEn: 'Who was your favorite teacher?',
      answerEn: 'My English teacher was my favorite.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🎨',
      npcName: 'Question',
      npcLineEn: 'What did you do in art class?',
      answerEn: 'I drew pictures.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '⚽👥',
      npcName: 'Question',
      npcLineEn: 'What did you do with your friends?',
      answerEn: 'I played football with my friends.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '📚❤️',
      npcName: 'Question',
      npcLineEn: 'What subject did you like? Why?',
      answerEn: 'I liked English because it was fun.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '📝😄',
      npcName: 'Question',
      npcLineEn: 'Did you like homework? Why?',
      answerEn: "No, I didn't. It was boring.",
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🏫❤️',
      npcName: 'Question',
      npcLineEn: 'What did you like about school?',
      answerEn: 'I liked studying English and playing with my friends.',
    ),
  ];

  /// Stories 3.4 — Birthday Thai → English after lesson 3.4.
  static const _storiesBirthday = <SpeakChallengeItem>[
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '🎂',
      promptTh: 'เมื่อวาน ฉันกินเค้ก',
      answerEn: 'Yesterday, I ate cake.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '🎂',
      promptTh: 'เมื่อวาน ฉันได้ของขวัญ',
      answerEn: 'Yesterday, I got a gift.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '🎂',
      promptTh: 'เมื่อวาน ฉันจัดงานวันเกิด',
      answerEn: 'Yesterday, I had a birthday party.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '🎂',
      promptTh: 'เมื่อวาน ครอบครัวของฉันมาที่งาน',
      answerEn: 'Yesterday, my family came to the party.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '🎂',
      promptTh: 'เมื่อวาน เพื่อนของฉันมาที่งาน',
      answerEn: 'Yesterday, my friends came to the party.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '🎂',
      promptTh: 'เมื่อสุดสัปดาห์ที่แล้ว พวกเรากินเค้กด้วยกัน',
      answerEn: 'Last weekend, we ate cake together.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '🎂',
      promptTh: 'เมื่อสุดสัปดาห์ที่แล้ว ฉันถ่ายรูปหลายรูป',
      answerEn: 'Last weekend, I took many photos.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '🎂',
      promptTh: 'เมื่อสุดสัปดาห์ที่แล้ว ฉันมีความสุขมาก',
      answerEn: 'Last weekend, I was very happy.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '🎂',
      promptTh: 'วันเกิดของฉัน ฉันได้ของขวัญจากเพื่อน',
      answerEn: 'On my birthday, I got a gift from my friend.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '🎂',
      promptTh: 'วันเกิดของฉัน ฉันกินเค้กกับครอบครัว',
      answerEn: 'On my birthday, I ate cake with my family.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '🎂',
      promptTh: 'เมื่อคืน ฉันกินเค้กกับเพื่อน',
      answerEn: 'Last night, I ate cake with my friends.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '🎂',
      promptTh: 'เมื่อคืน พวกเราฉลองด้วยกัน',
      answerEn: 'Last night, we celebrated together.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '🎂',
      promptTh: 'เมื่อวาน ฉันได้ของขวัญและมีความสุขมาก',
      answerEn: 'Yesterday, I got a gift and was very happy.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.thaiToEnglish,
      emoji: '🎂',
      promptTh: 'เมื่อสุดสัปดาห์ที่แล้ว พวกเรากินอาหารและถ่ายรูป',
      answerEn: 'Last weekend, we ate food and took photos.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.mixed,
      emoji: '🎂⭐',
      promptTh: 'เมื่อวาน ฉันจัดงานวันเกิด ฉันกินเค้กกับครอบครัวและได้ของขวัญ',
      answerEn:
          'Yesterday, I had a birthday party. I ate cake with my family and got a gift.',
    ),
  ];

  /// Stories 3.10 — Last Night Past Continuous after lesson 3.10.
  static const _storiesLastNight = <SpeakChallengeItem>[
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '👩🍳',
      npcName: 'Question',
      npcLineEn: 'What was she doing?',
      answerEn: 'She was cooking.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '👨📺',
      npcName: 'Question',
      npcLineEn: 'What was he doing?',
      answerEn: 'He was watching TV.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '👧📱',
      npcName: 'Question',
      npcLineEn: 'What was she doing?',
      answerEn: 'She was using her phone.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '👦📖',
      npcName: 'Question',
      npcLineEn: 'What was he doing?',
      answerEn: 'He was reading.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '👥🍽️',
      npcName: 'Question',
      npcLineEn: 'What were they doing?',
      answerEn: 'They were eating.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '👥🗣️',
      npcName: 'Question',
      npcLineEn: 'What were they doing?',
      answerEn: 'They were talking.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '👥🎮',
      npcName: 'Question',
      npcLineEn: 'What were they doing?',
      answerEn: 'They were playing games.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '👩💻',
      npcName: 'Question',
      npcLineEn: 'What was she doing?',
      answerEn: 'She was working.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '📺📞',
      npcName: 'Question',
      npcLineEn: 'What happened?',
      sentenceHint: 'I was ___ TV when my friend ___.',
      answerEn: 'I was watching TV when my friend called.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🍳🔥',
      npcName: 'Question',
      npcLineEn: 'What happened?',
      sentenceHint: 'I was ___ when the food ___.',
      answerEn: 'I was cooking when the food burned.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '🚶🌧️',
      npcName: 'Question',
      npcLineEn: 'What happened?',
      sentenceHint: 'I was ___ when it ___ to rain.',
      answerEn: 'I was walking when it started to rain.',
    ),
    SpeakChallengeItem(
      type: SpeakChallengeType.situation,
      emoji: '📖📱',
      npcName: 'Question',
      npcLineEn: 'What happened?',
      sentenceHint: 'I was ___ when my phone ___.',
      answerEn: 'I was reading when my phone rang.',
    ),
  ];
}
