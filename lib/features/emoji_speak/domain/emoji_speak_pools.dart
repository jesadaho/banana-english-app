/// One emoji → speak answer round.
class EmojiSpeakItem {
  const EmojiSpeakItem({
    required this.emoji,
    required this.answer,
    required this.hint,
    required this.meaningTh,
    this.promptTh,
    this.acceptedAnswers = const [],
  });

  final String emoji;
  final String answer;
  final String hint;
  final String meaningTh;

  /// Optional Thai question shown above the emoji (e.g. AM/PM context).
  final String? promptTh;

  /// Synonyms graded as correct in addition to [answer].
  final List<String> acceptedAnswers;

  factory EmojiSpeakItem.fromJson(Map<String, dynamic> json) {
    return EmojiSpeakItem(
      emoji: json['emoji'] as String? ?? '',
      answer: json['answer'] as String? ?? '',
      hint: json['hint'] as String? ?? '',
      meaningTh: json['meaningTh'] as String? ?? '',
      promptTh: json['promptTh'] as String?,
      acceptedAnswers: (json['acceptedAnswers'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(growable: false),
    );
  }
}

/// Static pools keyed by Basics mini-game id (e.g. `emoji_speak_first_contact`).
abstract final class EmojiSpeakPools {
  static const dealCount = 5;
  static const world3DealCount = 8;

  static const Map<String, List<EmojiSpeakItem>> _byPoolId = {
    'emoji_speak_first_contact': _firstContact,
    'emoji_speak_people_around_you': _peopleAroundYou,
    'emoji_speak_numbers_daily_utility': _numbersDailyUtility,
    'emoji_speak_expressing_yourself': _expressingYourself,
    'fnd_v2_emoji_feelings': _fndFeelings,
    'fnd_v2_emoji_people_things': _fndPeopleThings,
    'fnd_v2_emoji_family': _fndFamily,
    'fnd_v2_emoji_numbers_0_20': _fndNumbers0To20,
    'fnd_v2_emoji_numbers_0_100': _fndNumbers0To100,
    'fnd_v2_emoji_colors': _fndColors,
    'fnd_v2_emoji_shop': _fndShop,
    'fnd_v2_emoji_food_drinks': _fndFoodDrinks,
    'fnd_v2_emoji_daily_actions': _fndDailyActions,
    'fnd_v2_emoji_places': _fndPlaces,
    'fnd_v6_emoji_people_things': _fndPeopleThings,
    'fnd_v6_emoji_one_or_many': _fndOneOrMany,
    'fnd_v6_emoji_food_things': _fndFoodDrinks,
    'fnd_v6_emoji_actions': _fndDailyActions,
    'fnd_v6_emoji_happening_now': _fndHappeningNow,
    'fnd_v6_emoji_foundation_warmup': _fndFoundationWarmup,
    'fnd_v7_u05n06': _fndV7WhatsInTheBag,
    'emoji_speak_ee_about_me_daily_routine': _eeDailyRoutinePack,
    'emoji_speak_ee_about_me_food': _eeFoodPack,
    'emoji_speak_ee_about_me_home': _eeHomePack,
    'emoji_speak_ee_about_me_jobs': _eeJobsPack,
    'emoji_speak_ee_about_me_activities': _eeActivitiesPack,
    'emoji_speak_ee_about_me_animals': _eeAnimalsPack,
    'emoji_speak_ee_about_me_personality': _eePersonalityPack,
    'emoji_speak_ee_everyday_life_clothes': _eeClothesPack,
    'emoji_speak_ee_everyday_life_menu': _eeMenuPack,
    'emoji_speak_ee_everyday_life_coffee': _eeCoffeePack,
    'emoji_speak_ee_everyday_life_places': _eePlacesPack,
    'emoji_speak_ee_everyday_life_vehicles': _eeVehiclesPack,
    'emoji_speak_ee_everyday_life_countries': _eeCountriesPack,
    'emoji_speak_ee_everyday_life_3': _eeEverydayLife3,
    'emoji_speak_ee_stories_1': _eeStories1,
    'emoji_speak_ee_stories_2': _eeStories2,
    'emoji_speak_ee_stories_3': _eeStories3,
  };

  static const Map<String, int> _dealCountByPoolId = {
    'fnd_v2_emoji_feelings': 5,
    'fnd_v2_emoji_people_things': 5,
    'fnd_v2_emoji_family': 5,
    'fnd_v2_emoji_numbers_0_20': 5,
    'fnd_v2_emoji_numbers_0_100': 5,
    'fnd_v2_emoji_colors': 5,
    'fnd_v2_emoji_shop': 5,
    'fnd_v2_emoji_food_drinks': 5,
    'fnd_v2_emoji_daily_actions': 5,
    'fnd_v2_emoji_places': 5,
    'fnd_v6_emoji_people_things': 5,
    'fnd_v6_emoji_one_or_many': 5,
    'fnd_v6_emoji_food_things': 5,
    'fnd_v6_emoji_actions': 5,
    'fnd_v6_emoji_happening_now': 5,
    'fnd_v6_emoji_foundation_warmup': 5,
    'fnd_v7_u05n06': 10,
    'emoji_speak_ee_about_me_daily_routine': 5,
    'emoji_speak_ee_about_me_food': 5,
    'emoji_speak_ee_about_me_home': 5,
    'emoji_speak_ee_about_me_jobs': 5,
    'emoji_speak_ee_about_me_activities': 5,
    'emoji_speak_ee_about_me_animals': 5,
    'emoji_speak_ee_about_me_personality': 5,
    'emoji_speak_ee_everyday_life_clothes': 5,
    'emoji_speak_ee_everyday_life_menu': 5,
    'emoji_speak_ee_everyday_life_coffee': 5,
    'emoji_speak_ee_everyday_life_places': 5,
    'emoji_speak_ee_everyday_life_vehicles': 5,
    'emoji_speak_ee_everyday_life_countries': 5,
    'emoji_speak_ee_everyday_life_3': 5,
  };

  static List<EmojiSpeakItem>? poolFor(String poolId) => _byPoolId[poolId];

  /// Every bundled pool id (offline fallback for the progress catalog).
  static Iterable<String> get poolIds => _byPoolId.keys;

  static int dealCountFor(String poolId) {
    final override = _dealCountByPoolId[poolId];
    if (override != null) return override;
    if (poolId.contains('ee_stories')) return world3DealCount;
    return dealCount;
  }

  /// Shuffle the pool and deal items (default [dealCount], or per-pool override).
  static List<EmojiSpeakItem> deal(String poolId, {int? count}) {
    final pool = poolFor(poolId);
    if (pool == null || pool.isEmpty) return const [];
    final dealSize = count ?? dealCountFor(poolId);
    final deal = List<EmojiSpeakItem>.from(pool)..shuffle();
    if (deal.length <= dealSize) return deal;
    return deal.sublist(0, dealSize);
  }

  /// Path / in-game label — World 3 uses pack-themed leading emoji (like W1/W2).
  static String titleFor(String poolId) {
    switch (poolId) {
      case 'fnd_v2_emoji_feelings':
        return '😊 Emoji Speak';
      case 'fnd_v2_emoji_people_things':
        return '🧑‍🎓 Emoji Speak';
      case 'fnd_v2_emoji_family':
        return '👨‍👩‍👧 Emoji Speak';
      case 'fnd_v2_emoji_numbers_0_20':
      case 'fnd_v2_emoji_numbers_0_100':
        return '🔢 Emoji Speak';
      case 'fnd_v2_emoji_colors':
        return '🎨 Emoji Speak';
      case 'fnd_v2_emoji_shop':
        return '🛍️ Emoji Speak';
      case 'fnd_v2_emoji_food_drinks':
        return '🍽️ Emoji Speak';
      case 'fnd_v2_emoji_daily_actions':
        return '🗓️ Emoji Speak';
      case 'fnd_v2_emoji_places':
        return '📍 Emoji Speak';
      case 'fnd_v6_emoji_people_things':
        return '🧑‍🎓 People & Things';
      case 'fnd_v6_emoji_one_or_many':
        return '🔢 One or Many';
      case 'fnd_v6_emoji_food_things':
        return '🍽️ Food and Things';
      case 'fnd_v6_emoji_actions':
        return '🏃 Actions';
      case 'fnd_v6_emoji_happening_now':
        return '👀 What’s Happening?';
      case 'fnd_v6_emoji_foundation_warmup':
        return '🌟 Foundation Warm-Up';
      case 'emoji_speak_ee_stories_1':
        return '🥾 Emoji Speak';
      case 'emoji_speak_ee_stories_2':
        return '🎂 Emoji Speak';
      case 'emoji_speak_ee_stories_3':
        return '😫 Emoji Speak';
      default:
        return '🎮 Emoji Speak';
    }
  }

  /// True when the prompt is a digit string (e.g. `14`) instead of an emoji.
  static bool isDigitPrompt(EmojiSpeakItem item) =>
      RegExp(r'^\d+$').hasMatch(item.emoji);

  /// Foundation Ch.3 — Feelings (after How Do You Feel?).
  static const _fndFeelings = <EmojiSpeakItem>[
    EmojiSpeakItem(
      emoji: '😊',
      answer: 'Happy',
      hint: 'h _ p p y',
      meaningTh: 'มีความสุข',
    ),
    EmojiSpeakItem(
      emoji: '😢',
      answer: 'Sad',
      hint: 's _ d',
      meaningTh: 'เศร้า',
    ),
    EmojiSpeakItem(
      emoji: '😴',
      answer: 'Tired',
      hint: 't _ r _ d',
      meaningTh: 'เหนื่อย',
    ),
    EmojiSpeakItem(
      emoji: '🍽️😋',
      answer: 'Hungry',
      hint: 'h _ n g r y',
      meaningTh: 'หิว',
    ),
    EmojiSpeakItem(
      emoji: '🥤😓',
      answer: 'Thirsty',
      hint: 't h _ r s t y',
      meaningTh: 'กระหายน้ำ',
    ),
  ];

  /// Foundation Ch.3 — People & Things (before Family).
  static const _fndPeopleThings = <EmojiSpeakItem>[
    EmojiSpeakItem(
      emoji: '🧑‍🎓',
      answer: 'Student',
      hint: 's t _ d _ n t',
      meaningTh: 'นักเรียน',
    ),
    EmojiSpeakItem(
      emoji: '👩‍🏫',
      answer: 'Teacher',
      hint: 't _ _ c h _ r',
      meaningTh: 'ครู',
    ),
    EmojiSpeakItem(
      emoji: '🧑‍🤝‍🧑',
      answer: 'Friends',
      hint: 'f r _ _ n d s',
      meaningTh: 'เพื่อน',
    ),
    EmojiSpeakItem(
      emoji: '👥',
      answer: 'People',
      hint: 'p _ _ p l e',
      meaningTh: 'ผู้คน',
    ),
    EmojiSpeakItem(
      emoji: '🎒',
      answer: 'Bag',
      hint: 'b _ g',
      meaningTh: 'กระเป๋า',
    ),
  ];

  static const _fndOneOrMany = <EmojiSpeakItem>[
    EmojiSpeakItem(
      emoji: '🍎',
      answer: 'One apple',
      hint: 'o _ e  a p p l e',
      meaningTh: 'แอปเปิลหนึ่งลูก',
    ),
    EmojiSpeakItem(
      emoji: '🍎🍎',
      answer: 'Two apples',
      hint: 't _ o  a p p l e s',
      meaningTh: 'แอปเปิลสองลูก',
    ),
    EmojiSpeakItem(
      emoji: '📕',
      answer: 'A book',
      hint: 'a  b _ _ k',
      meaningTh: 'หนังสือหนึ่งเล่ม',
    ),
    EmojiSpeakItem(
      emoji: '📕📕📕',
      answer: 'Three books',
      hint: 't h r _ e  b _ _ k s',
      meaningTh: 'หนังสือสามเล่ม',
    ),
    EmojiSpeakItem(
      emoji: '🥚',
      answer: 'An egg',
      hint: 'a n  e _ g',
      meaningTh: 'ไข่หนึ่งฟอง',
    ),
  ];

  static const _fndHappeningNow = <EmojiSpeakItem>[
    EmojiSpeakItem(
      emoji: '🏃',
      answer: 'He is running',
      hint: 'h e  i s  r _ n n _ n g',
      meaningTh: 'เขากำลังวิ่ง',
    ),
    EmojiSpeakItem(
      emoji: '👩📖',
      answer: 'She is reading',
      hint: 's h e  i s  r _ _ d _ n g',
      meaningTh: 'เธอกำลังอ่านหนังสือ',
    ),
    EmojiSpeakItem(
      emoji: '👨🍳',
      answer: 'He is cooking',
      hint: 'h e  i s  c _ _ k _ n g',
      meaningTh: 'เขากำลังทำอาหาร',
    ),
    EmojiSpeakItem(
      emoji: '👧🎤',
      answer: 'She is singing',
      hint: 's h e  i s  s _ n g _ n g',
      meaningTh: 'เธอกำลังร้องเพลง',
    ),
    EmojiSpeakItem(
      emoji: '👥⚽',
      answer: 'They are playing',
      hint: 't h e y  a r e  p l _ y _ n g',
      meaningTh: 'พวกเขากำลังเล่น',
    ),
  ];

  static const _fndFoundationWarmup = <EmojiSpeakItem>[
    EmojiSpeakItem(
      emoji: '👋🙂',
      answer: 'Hello',
      hint: 'h _ l l o',
      meaningTh: 'สวัสดี',
    ),
    EmojiSpeakItem(
      emoji: '🙏',
      answer: 'Thank you',
      hint: 't h _ n k  y _ u',
      meaningTh: 'ขอบคุณ',
    ),
    EmojiSpeakItem(
      emoji: '👨‍👩‍👧',
      answer: 'My family',
      hint: 'm y  f _ m _ l y',
      meaningTh: 'ครอบครัวของฉัน',
    ),
    EmojiSpeakItem(
      emoji: '☕❤️',
      answer: 'I like coffee',
      hint: 'I  l _ k e  c _ f f _ e',
      meaningTh: 'ฉันชอบกาแฟ',
    ),
    EmojiSpeakItem(
      emoji: '📍🏫❓',
      answer: 'Where is the school?',
      hint: 'w h _ r e  i s  t h e  s c h _ _ l',
      meaningTh: 'โรงเรียนอยู่ที่ไหน',
    ),
  ];

  /// Foundation V7 Ch.5 boss — What’s in the Bag?
  static const _fndV7WhatsInTheBag = <EmojiSpeakItem>[
    EmojiSpeakItem(
      emoji: '📖',
      answer: 'a book',
      hint: 'a b__k',
      meaningTh: 'หนังสือหนึ่งเล่ม',
    ),
    EmojiSpeakItem(
      emoji: '📚',
      answer: 'books',
      hint: 'b__ks',
      meaningTh: 'หนังสือหลายเล่ม',
    ),
    EmojiSpeakItem(
      emoji: '🖊️',
      answer: 'a pen',
      hint: 'a p_n',
      meaningTh: 'ปากกาหนึ่งด้าม',
    ),
    EmojiSpeakItem(
      emoji: '🖊️🖊️',
      answer: 'pens',
      hint: 'p__s',
      meaningTh: 'ปากกาหลายด้าม',
    ),
    EmojiSpeakItem(
      emoji: '🍎',
      answer: 'an apple',
      hint: 'an ap__e',
      meaningTh: 'แอปเปิลหนึ่งลูก',
    ),
    EmojiSpeakItem(
      emoji: '🍎🍎',
      answer: 'apples',
      hint: 'ap___s',
      meaningTh: 'แอปเปิลหลายลูก',
    ),
    EmojiSpeakItem(
      emoji: '🧑‍🏫',
      answer: 'a teacher',
      hint: 'a tea___r',
      meaningTh: 'ครูหนึ่งคน',
    ),
    EmojiSpeakItem(
      emoji: '🧑‍🏫🧑‍🏫',
      answer: 'teachers',
      hint: 'tea____s',
      meaningTh: 'ครูหลายคน',
    ),
    EmojiSpeakItem(
      emoji: '🧑‍🎓',
      answer: 'a student',
      hint: 'a stu___t',
      meaningTh: 'นักเรียนหนึ่งคน',
    ),
    EmojiSpeakItem(
      emoji: '🧑‍🎓🧑‍🎓',
      answer: 'students',
      hint: 'stu____s',
      meaningTh: 'นักเรียนหลายคน',
    ),
  ];

  /// Foundation Ch.3 — Family Words (after Family lesson).
  static const _fndFamily = <EmojiSpeakItem>[
    EmojiSpeakItem(
      emoji: '👨',
      answer: 'Father',
      hint: 'f _ t h _ r',
      meaningTh: 'พ่อ',
    ),
    EmojiSpeakItem(
      emoji: '👩',
      answer: 'Mother',
      hint: 'm _ t h _ r',
      meaningTh: 'แม่',
    ),
    EmojiSpeakItem(
      emoji: '👦',
      answer: 'Brother',
      hint: 'b r _ t h _ r',
      meaningTh: 'พี่/น้องชาย',
    ),
    EmojiSpeakItem(
      emoji: '👧',
      answer: 'Sister',
      hint: 's _ s t _ r',
      meaningTh: 'พี่/น้องสาว',
    ),
    EmojiSpeakItem(
      emoji: '👨‍👩‍👧',
      answer: 'Family',
      hint: 'f _ m _ l y',
      meaningTh: 'ครอบครัว',
    ),
  ];

  /// Foundation Ch.4 — Numbers 0–20 (random 5 from full word pool; digit prompt).
  static const _fndNumbers0To20 = <EmojiSpeakItem>[
    EmojiSpeakItem(
      emoji: '0',
      answer: 'Zero',
      hint: 'z _ r _',
      meaningTh: 'ศูนย์',
    ),
    EmojiSpeakItem(
      emoji: '1',
      answer: 'One',
      hint: 'o _ e',
      meaningTh: 'หนึ่ง',
    ),
    EmojiSpeakItem(
      emoji: '2',
      answer: 'Two',
      hint: 't _ o',
      meaningTh: 'สอง',
    ),
    EmojiSpeakItem(
      emoji: '3',
      answer: 'Three',
      hint: 't h _ _ e',
      meaningTh: 'สาม',
    ),
    EmojiSpeakItem(
      emoji: '4',
      answer: 'Four',
      hint: 'f _ _ r',
      meaningTh: 'สี่',
    ),
    EmojiSpeakItem(
      emoji: '5',
      answer: 'Five',
      hint: 'f _ v e',
      meaningTh: 'ห้า',
    ),
    EmojiSpeakItem(
      emoji: '6',
      answer: 'Six',
      hint: 's _ x',
      meaningTh: 'หก',
    ),
    EmojiSpeakItem(
      emoji: '7',
      answer: 'Seven',
      hint: 's _ v _ n',
      meaningTh: 'เจ็ด',
    ),
    EmojiSpeakItem(
      emoji: '8',
      answer: 'Eight',
      hint: 'e _ g h t',
      meaningTh: 'แปด',
    ),
    EmojiSpeakItem(
      emoji: '9',
      answer: 'Nine',
      hint: 'n _ n e',
      meaningTh: 'เก้า',
    ),
    EmojiSpeakItem(
      emoji: '10',
      answer: 'Ten',
      hint: 't _ n',
      meaningTh: 'สิบ',
    ),
    EmojiSpeakItem(
      emoji: '11',
      answer: 'Eleven',
      hint: 'e l _ v _ n',
      meaningTh: 'สิบเอ็ด',
    ),
    EmojiSpeakItem(
      emoji: '12',
      answer: 'Twelve',
      hint: 't w _ l v e',
      meaningTh: 'สิบสอง',
    ),
    EmojiSpeakItem(
      emoji: '13',
      answer: 'Thirteen',
      hint: 't h _ r t _ _ n',
      meaningTh: 'สิบสาม',
    ),
    EmojiSpeakItem(
      emoji: '14',
      answer: 'Fourteen',
      hint: 'f _ _ r t _ _ n',
      meaningTh: 'สิบสี่',
    ),
    EmojiSpeakItem(
      emoji: '15',
      answer: 'Fifteen',
      hint: 'f _ f t _ _ n',
      meaningTh: 'สิบห้า',
    ),
    EmojiSpeakItem(
      emoji: '16',
      answer: 'Sixteen',
      hint: 's _ x t _ _ n',
      meaningTh: 'สิบหก',
    ),
    EmojiSpeakItem(
      emoji: '17',
      answer: 'Seventeen',
      hint: 's _ v _ n t _ _ n',
      meaningTh: 'สิบเจ็ด',
    ),
    EmojiSpeakItem(
      emoji: '18',
      answer: 'Eighteen',
      hint: 'e _ g h t _ _ n',
      meaningTh: 'สิบแปด',
    ),
    EmojiSpeakItem(
      emoji: '19',
      answer: 'Nineteen',
      hint: 'n _ n _ t _ _ n',
      meaningTh: 'สิบเก้า',
    ),
    EmojiSpeakItem(
      emoji: '20',
      answer: 'Twenty',
      hint: 't w _ n t y',
      meaningTh: 'ยี่สิบ',
    ),
  ];

  /// Foundation Ch.4 — Numbers 0–100 (curated pool taught in lesson; digit prompt).
  static const _fndNumbers0To100 = <EmojiSpeakItem>[
    EmojiSpeakItem(
      emoji: '20',
      answer: 'Twenty',
      hint: 't w _ n t y',
      meaningTh: 'ยี่สิบ',
    ),
    EmojiSpeakItem(
      emoji: '30',
      answer: 'Thirty',
      hint: 't h _ r t y',
      meaningTh: 'สามสิบ',
    ),
    EmojiSpeakItem(
      emoji: '35',
      answer: 'Thirty-five',
      hint: 't h _ r t y - f _ v e',
      meaningTh: 'สามสิบห้า',
    ),
    EmojiSpeakItem(
      emoji: '40',
      answer: 'Forty',
      hint: 'f _ r t y',
      meaningTh: 'สี่สิบ',
    ),
    EmojiSpeakItem(
      emoji: '50',
      answer: 'Fifty',
      hint: 'f _ f t y',
      meaningTh: 'ห้าสิบ',
    ),
    EmojiSpeakItem(
      emoji: '60',
      answer: 'Sixty',
      hint: 's _ x t y',
      meaningTh: 'หกสิบ',
    ),
    EmojiSpeakItem(
      emoji: '62',
      answer: 'Sixty-two',
      hint: 's _ x t y - t _ o',
      meaningTh: 'หกสิบสอง',
    ),
    EmojiSpeakItem(
      emoji: '70',
      answer: 'Seventy',
      hint: 's _ v _ n t y',
      meaningTh: 'เจ็ดสิบ',
    ),
    EmojiSpeakItem(
      emoji: '80',
      answer: 'Eighty',
      hint: 'e _ g h t y',
      meaningTh: 'แปดสิบ',
    ),
    EmojiSpeakItem(
      emoji: '90',
      answer: 'Ninety',
      hint: 'n _ n _ t y',
      meaningTh: 'เก้าสิบ',
    ),
    EmojiSpeakItem(
      emoji: '100',
      answer: 'One hundred',
      hint: 'o _ e h _ n d r _ d',
      meaningTh: 'หนึ่งร้อย',
    ),
  ];

  /// Foundation Ch.4 — Colors (fixed 5; unlock with Basic Colors lesson).
  static const _fndColors = <EmojiSpeakItem>[
    EmojiSpeakItem(
      emoji: '🔴',
      answer: 'Red',
      hint: 'r _ d',
      meaningTh: 'สีแดง',
    ),
    EmojiSpeakItem(
      emoji: '🔵',
      answer: 'Blue',
      hint: 'b l _ e',
      meaningTh: 'สีน้ำเงิน',
    ),
    EmojiSpeakItem(
      emoji: '🟡',
      answer: 'Yellow',
      hint: 'y _ l l _ w',
      meaningTh: 'สีเหลือง',
    ),
    EmojiSpeakItem(
      emoji: '🟢',
      answer: 'Green',
      hint: 'g r _ _ n',
      meaningTh: 'สีเขียว',
    ),
    EmojiSpeakItem(
      emoji: '⚫',
      answer: 'Black',
      hint: 'b l _ c k',
      meaningTh: 'สีดำ',
    ),
  ];

  /// Foundation Ch.4 — Things at the Shop (fixed 5; teach before unlocking).
  static const _fndShop = <EmojiSpeakItem>[
    EmojiSpeakItem(
      emoji: '🎒',
      answer: 'Bag',
      hint: 'b _ g',
      meaningTh: 'กระเป๋า',
    ),
    EmojiSpeakItem(
      emoji: '👕',
      answer: 'Shirt',
      hint: 's h _ r t',
      meaningTh: 'เสื้อ',
    ),
    EmojiSpeakItem(
      emoji: '📕',
      answer: 'Book',
      hint: 'b _ _ k',
      meaningTh: 'หนังสือ',
    ),
    EmojiSpeakItem(
      emoji: '👟',
      answer: 'Shoes',
      hint: 's h _ _ s',
      meaningTh: 'รองเท้า',
    ),
    EmojiSpeakItem(
      emoji: '🧢',
      answer: 'Hat',
      hint: 'h _ t',
      meaningTh: 'หมวก',
    ),
  ];

  /// Foundation Ch.5 — Food & Drinks (fixed 5; teach in Likes before unlock).
  static const _fndFoodDrinks = <EmojiSpeakItem>[
    EmojiSpeakItem(
      emoji: '☕',
      answer: 'Coffee',
      hint: 'c _ f f _ e',
      meaningTh: 'กาแฟ',
    ),
    EmojiSpeakItem(
      emoji: '🍵',
      answer: 'Tea',
      hint: 't _ a',
      meaningTh: 'ชา',
    ),
    EmojiSpeakItem(
      emoji: '🍕',
      answer: 'Pizza',
      hint: 'p _ z z a',
      meaningTh: 'พิซซ่า',
    ),
    EmojiSpeakItem(
      emoji: '🍣',
      answer: 'Sushi',
      hint: 's _ s h i',
      meaningTh: 'ซูชิ',
    ),
    EmojiSpeakItem(
      emoji: '💧',
      answer: 'Water',
      hint: 'w _ t _ r',
      meaningTh: 'น้ำ',
    ),
  ];

  /// Foundation Ch.5 — Daily Actions (fixed 5; match Daily Actions lesson).
  static const _fndDailyActions = <EmojiSpeakItem>[
    EmojiSpeakItem(
      emoji: '🛏️☀️',
      answer: 'Wake up',
      hint: 'w _ k e u p',
      meaningTh: 'ตื่นนอน',
    ),
    EmojiSpeakItem(
      emoji: '🍽️',
      answer: 'Eat',
      hint: 'e _ t',
      meaningTh: 'กิน',
    ),
    EmojiSpeakItem(
      emoji: '💼',
      answer: 'Work',
      hint: 'w _ r k',
      meaningTh: 'ทำงาน',
    ),
    EmojiSpeakItem(
      emoji: '📚',
      answer: 'Study',
      hint: 's t _ d y',
      meaningTh: 'เรียน',
    ),
    EmojiSpeakItem(
      emoji: '🌙😴',
      answer: 'Sleep',
      hint: 's l _ _ p',
      meaningTh: 'นอน',
    ),
  ];

  /// Foundation Ch.6 — Places & Transport (nouns only; left/right → Say It).
  static const _fndPlaces = <EmojiSpeakItem>[
    EmojiSpeakItem(
      emoji: '🚻',
      answer: 'Bathroom',
      hint: 'b _ t h r _ _ m',
      meaningTh: 'ห้องน้ำ',
    ),
    EmojiSpeakItem(
      emoji: '🚉',
      answer: 'Station',
      hint: 's t _ t _ _ n',
      meaningTh: 'สถานี',
    ),
    EmojiSpeakItem(
      emoji: '🏨',
      answer: 'Hotel',
      hint: 'h _ t _ l',
      meaningTh: 'โรงแรม',
    ),
    EmojiSpeakItem(
      emoji: '🚌',
      answer: 'Bus',
      hint: 'b _ s',
      meaningTh: 'รถบัส',
    ),
    EmojiSpeakItem(
      emoji: '🚕',
      answer: 'Taxi',
      hint: 't _ x i',
      meaningTh: 'แท็กซี่',
    ),
  ];

  /// Chapter 1 — Conversation review pool.
  static const _firstContact = <EmojiSpeakItem>[
    // Nouns
    EmojiSpeakItem(
      emoji: '👤',
      answer: 'Name',
      hint: 'N _ m e',
      meaningTh: 'ชื่อ',
    ),
    EmojiSpeakItem(
      emoji: '🧑',
      answer: 'Person',
      hint: 'P _ r s _ n',
      meaningTh: 'คน',
    ),
    EmojiSpeakItem(
      emoji: '🤝',
      answer: 'Friend',
      hint: 'F _ i _ n d',
      meaningTh: 'เพื่อน',
    ),
    EmojiSpeakItem(
      emoji: '🌍',
      answer: 'Country',
      hint: 'C _ u n t r y',
      meaningTh: 'ประเทศ',
    ),
    EmojiSpeakItem(
      emoji: '🏙️',
      answer: 'City',
      hint: 'C _ t y',
      meaningTh: 'เมือง',
    ),
    EmojiSpeakItem(
      emoji: '🏠',
      answer: 'Home',
      hint: 'H _ m e',
      meaningTh: 'บ้าน',
    ),
    EmojiSpeakItem(
      emoji: '💼',
      answer: 'Job',
      hint: 'J _ b',
      meaningTh: 'งาน',
    ),
    EmojiSpeakItem(
      emoji: '🏫',
      answer: 'School',
      hint: 'S _ h _ o l',
      meaningTh: 'โรงเรียน',
    ),
    // Verbs
    EmojiSpeakItem(
      emoji: '🏠',
      answer: 'Live',
      hint: 'L _ v e',
      meaningTh: 'อาศัยอยู่',
    ),
    EmojiSpeakItem(
      emoji: '💼',
      answer: 'Work',
      hint: 'W _ r k',
      meaningTh: 'ทำงาน',
    ),
    EmojiSpeakItem(
      emoji: '🤝',
      answer: 'Meet',
      hint: 'M _ e t',
      meaningTh: 'พบ / พบกัน',
    ),
    // Adjectives
    EmojiSpeakItem(
      emoji: '😊',
      answer: 'Nice',
      hint: 'N _ c e',
      meaningTh: 'ดี / น่ารัก',
    ),
    EmojiSpeakItem(
      emoji: '👍',
      answer: 'Good',
      hint: 'G _ o d',
      meaningTh: 'ดี',
    ),
    // Expressions
    EmojiSpeakItem(
      emoji: '👋',
      answer: 'Hello',
      hint: 'H _ l l _',
      meaningTh: 'สวัสดี',
    ),
    EmojiSpeakItem(
      emoji: '🙏',
      answer: 'Thank you',
      hint: 'T _ a n k Y _ u',
      meaningTh: 'ขอบคุณ',
    ),
  ];

  /// Chapter 2 — People Around You review pool.
  static const _peopleAroundYou = <EmojiSpeakItem>[
    // People & Family (Noun)
    EmojiSpeakItem(
      emoji: '👨',
      answer: 'Father',
      hint: 'F _ t h _ r',
      meaningTh: 'พ่อ',
    ),
    EmojiSpeakItem(
      emoji: '👩',
      answer: 'Mother',
      hint: 'M _ t h _ r',
      meaningTh: 'แม่',
    ),
    EmojiSpeakItem(
      emoji: '👦',
      answer: 'Brother',
      hint: 'B _ o t h _ r',
      meaningTh: 'พี่/น้องชาย',
    ),
    EmojiSpeakItem(
      emoji: '👧',
      answer: 'Sister',
      hint: 'S _ s t _ r',
      meaningTh: 'พี่/น้องสาว',
    ),
    EmojiSpeakItem(
      emoji: '👨‍👩‍👧',
      answer: 'Family',
      hint: 'F _ m _ l y',
      meaningTh: 'ครอบครัว',
    ),
    EmojiSpeakItem(
      emoji: '🧑',
      answer: 'Friend',
      hint: 'F _ i _ n d',
      meaningTh: 'เพื่อน',
    ),
    EmojiSpeakItem(
      emoji: '👨',
      answer: 'Man',
      hint: 'M _ n',
      meaningTh: 'ผู้ชาย',
    ),
    EmojiSpeakItem(
      emoji: '👩',
      answer: 'Woman',
      hint: 'W _ m _ n',
      meaningTh: 'ผู้หญิง',
    ),
    EmojiSpeakItem(
      emoji: '👦',
      answer: 'Boy',
      hint: 'B _ y',
      meaningTh: 'เด็กชาย',
    ),
    EmojiSpeakItem(
      emoji: '👧',
      answer: 'Girl',
      hint: 'G _ r l',
      meaningTh: 'เด็กหญิง',
    ),
    // Things (Noun)
    EmojiSpeakItem(
      emoji: '🎒',
      answer: 'Bag',
      hint: 'B _ g',
      meaningTh: 'กระเป๋า',
    ),
    EmojiSpeakItem(
      emoji: '📚',
      answer: 'Book',
      hint: 'B _ _ k',
      meaningTh: 'หนังสือ',
    ),
    EmojiSpeakItem(
      emoji: '📱',
      answer: 'Phone',
      hint: 'P _ o n e',
      meaningTh: 'โทรศัพท์',
    ),
    // Verbs
    EmojiSpeakItem(
      emoji: '👋',
      answer: 'Have',
      hint: 'H _ v e',
      meaningTh: 'มี',
    ),
    EmojiSpeakItem(
      emoji: '👉',
      answer: 'Is',
      hint: 'I _',
      meaningTh: 'เป็น / คือ',
    ),
    // Adjective / self
    EmojiSpeakItem(
      emoji: '👤',
      answer: 'Myself',
      hint: 'M _ s e l f',
      meaningTh: 'ตัวเอง',
    ),
  ];

  /// Chapter 3 — Numbers & Daily Utility review pool.
  static const _numbersDailyUtility = <EmojiSpeakItem>[
    // Numbers
    EmojiSpeakItem(
      emoji: '0️⃣',
      answer: 'Zero',
      hint: 'Z _ r _',
      meaningTh: 'ศูนย์',
    ),
    EmojiSpeakItem(
      emoji: '1️⃣',
      answer: 'One',
      hint: 'O _ e',
      meaningTh: 'หนึ่ง',
    ),
    EmojiSpeakItem(
      emoji: '2️⃣',
      answer: 'Two',
      hint: 'T _ o',
      meaningTh: 'สอง',
    ),
    EmojiSpeakItem(
      emoji: '3️⃣',
      answer: 'Three',
      hint: 'T _ r _ _',
      meaningTh: 'สาม',
    ),
    EmojiSpeakItem(
      emoji: '5️⃣',
      answer: 'Five',
      hint: 'F _ v e',
      meaningTh: 'ห้า',
    ),
    EmojiSpeakItem(
      emoji: '🔟',
      answer: 'Ten',
      hint: 'T _ n',
      meaningTh: 'สิบ',
    ),
    EmojiSpeakItem(
      emoji: '2️⃣0️⃣',
      answer: 'Twenty',
      hint: 'T _ e n t y',
      meaningTh: 'ยี่สิบ',
    ),
    EmojiSpeakItem(
      emoji: '💯',
      answer: 'One hundred',
      hint: 'O _ e H _ n d r _ d',
      meaningTh: 'หนึ่งร้อย',
    ),
    // Time
    EmojiSpeakItem(
      emoji: '🕛',
      answer: 'Noon',
      hint: 'N _ _ n',
      meaningTh: 'เที่ยงวัน',
    ),
    EmojiSpeakItem(
      emoji: '🌙🕛',
      answer: 'Midnight',
      hint: 'M _ d n _ g h t',
      meaningTh: 'เที่ยงคืน',
    ),
    EmojiSpeakItem(
      emoji: '⏰',
      answer: "O'clock",
      hint: "O ' c l _ c k",
      meaningTh: 'นาฬิกาตรง',
    ),
    EmojiSpeakItem(
      emoji: '🌅',
      answer: 'AM',
      hint: 'A M',
      promptTh: 'พูดประโยคเต็มตามการ์ด เช่น I wake up at 7 AM',
      meaningTh: 'ตอนเช้า (ก่อนเที่ยง)',
    ),
    EmojiSpeakItem(
      emoji: '🌙',
      answer: 'PM',
      hint: 'P M',
      promptTh: 'พูดประโยคเต็ม เช่น I go to sleep at 11 PM',
      meaningTh: 'ตอนเย็น/กลางคืน (หลังเที่ยง)',
    ),
    // Money
    EmojiSpeakItem(
      emoji: '💵',
      answer: 'Dollar',
      hint: 'D _ l l _ r',
      meaningTh: 'ดอลลาร์',
    ),
    EmojiSpeakItem(
      emoji: '💰',
      answer: 'Money',
      hint: 'M _ n e y',
      meaningTh: 'เงิน',
    ),
    EmojiSpeakItem(
      emoji: '🏷️',
      answer: 'Price',
      hint: 'P _ i c e',
      meaningTh: 'ราคา',
    ),
    EmojiSpeakItem(
      emoji: '🛍️',
      answer: 'Cheap',
      hint: 'C _ e a p',
      meaningTh: 'ถูก',
    ),
    EmojiSpeakItem(
      emoji: '💎',
      answer: 'Expensive',
      hint: 'E _ p e n s i v e',
      meaningTh: 'แพง',
    ),
  ];

  /// Chapter 4 — Expressing Yourself review pool.
  static const _expressingYourself = <EmojiSpeakItem>[
    // Nouns
    EmojiSpeakItem(
      emoji: '☕',
      answer: 'Coffee',
      hint: 'C _ f f _ e',
      meaningTh: 'กาแฟ',
    ),
    EmojiSpeakItem(
      emoji: '🍕',
      answer: 'Pizza',
      hint: 'P _ z z a',
      meaningTh: 'พิซซ่า',
    ),
    EmojiSpeakItem(
      emoji: '🍵',
      answer: 'Tea',
      hint: 'T _ a',
      meaningTh: 'ชา',
    ),
    EmojiSpeakItem(
      emoji: '💧',
      answer: 'Water',
      hint: 'W _ t e r',
      meaningTh: 'น้ำ',
    ),
    EmojiSpeakItem(
      emoji: '🐶',
      answer: 'Dog',
      hint: 'D _ g',
      meaningTh: 'สุนัข',
    ),
    EmojiSpeakItem(
      emoji: '🚗',
      answer: 'Car',
      hint: 'C _ r',
      meaningTh: 'รถยนต์',
    ),
    EmojiSpeakItem(
      emoji: '🚕',
      answer: 'Taxi',
      hint: 'T _ x i',
      meaningTh: 'แท็กซี่',
    ),
    EmojiSpeakItem(
      emoji: '🆘',
      answer: 'Help',
      hint: 'H _ l p',
      meaningTh: 'ความช่วยเหลือ',
    ),
    EmojiSpeakItem(
      emoji: '🚻',
      answer: 'Bathroom',
      hint: 'B _ t h r _ o m',
      meaningTh: 'ห้องน้ำ',
    ),
    EmojiSpeakItem(
      emoji: '👤',
      answer: 'Meeting',
      hint: 'M _ e t i n g',
      meaningTh: 'การประชุม',
    ),
    // Verbs
    EmojiSpeakItem(
      emoji: '❤️',
      answer: 'Like',
      hint: 'L _ k e',
      meaningTh: 'ชอบ',
    ),
    EmojiSpeakItem(
      emoji: '🙋',
      answer: 'Want',
      hint: 'W _ n t',
      meaningTh: 'อยากได้',
    ),
    EmojiSpeakItem(
      emoji: '⭐',
      answer: 'Need',
      hint: 'N _ e d',
      meaningTh: 'ต้องการ',
    ),
    EmojiSpeakItem(
      emoji: '🏊',
      answer: 'Swim',
      hint: 'S _ i m',
      meaningTh: 'ว่ายน้ำ',
    ),
    EmojiSpeakItem(
      emoji: '👨‍🍳',
      answer: 'Cook',
      hint: 'C _ o k',
      meaningTh: 'ทำอาหาร',
    ),
    EmojiSpeakItem(
      emoji: '🚗💨',
      answer: 'Drive',
      hint: 'D _ i v e',
      meaningTh: 'ขับรถ',
    ),
  ];

  /// About Me — 1.2 Food Speak (deal 8).
  /// About Me — Daily Routine review pool.
  static const _eeDailyRoutinePack = <EmojiSpeakItem>[
    EmojiSpeakItem(
      emoji: '⏰',
      answer: 'Wake up',
      hint: 'w _ _ e u _',
      meaningTh: 'ตื่นนอน',
    ),
    EmojiSpeakItem(
      emoji: '😴',
      answer: 'Sleep',
      hint: 's _ _ _ p',
      meaningTh: 'นอน',
    ),
    EmojiSpeakItem(
      emoji: '☕',
      answer: 'Coffee',
      hint: 'c _ _ _ _ e',
      meaningTh: 'กาแฟ',
    ),
    EmojiSpeakItem(
      emoji: '🌅',
      answer: 'Morning',
      hint: 'm _ _ _ _ _ g',
      meaningTh: 'เช้า',
    ),
    EmojiSpeakItem(
      emoji: '🌙',
      answer: 'Night',
      hint: 'n _ _ _ t',
      meaningTh: 'กลางคืน',
    ),
    EmojiSpeakItem(
      emoji: '🚿',
      answer: 'Shower',
      hint: 's _ _ _ _ r',
      meaningTh: 'อาบน้ำ',
    ),
    EmojiSpeakItem(
      emoji: '🦷',
      answer: 'Brush',
      hint: 'b _ _ _ h',
      meaningTh: 'แปรง (ฟัน)',
    ),
  ];

  static const _eeFoodPack = <EmojiSpeakItem>[
    EmojiSpeakItem(
      emoji: '🍎',
      answer: 'Apple',
      hint: 'a _ _ _ e',
      meaningTh: 'แอปเปิล',
    ),
    EmojiSpeakItem(
      emoji: '🍌',
      answer: 'Banana',
      hint: 'b _ _ _ _ a',
      meaningTh: 'กล้วย',
    ),
    EmojiSpeakItem(
      emoji: '🍕',
      answer: 'Pizza',
      hint: 'p _ _ _ a',
      meaningTh: 'พิซซ่า',
    ),
    EmojiSpeakItem(
      emoji: '🥛',
      answer: 'Milk',
      hint: 'm _ _ _',
      meaningTh: 'นม',
    ),
    EmojiSpeakItem(
      emoji: '🍞',
      answer: 'Bread',
      hint: 'b _ _ _ d',
      meaningTh: 'ขนมปัง',
    ),
    EmojiSpeakItem(
      emoji: '🍳',
      answer: 'Egg',
      hint: 'e _ _',
      meaningTh: 'ไข่',
    ),
    EmojiSpeakItem(
      emoji: '🍔',
      answer: 'Burger',
      hint: 'b _ _ _ _ r',
      meaningTh: 'เบอร์เกอร์',
    ),
    EmojiSpeakItem(
      emoji: '🍟',
      answer: 'Fries',
      hint: 'f _ _ _ s',
      meaningTh: 'มันฝรั่งทอด',
    ),
  ];

  /// About Me — 1.3 Home Speak (deal 8).
  static const _eeHomePack = <EmojiSpeakItem>[
    EmojiSpeakItem(
      emoji: '🛏️',
      answer: 'Bed',
      hint: 'b _ _',
      meaningTh: 'เตียง',
    ),
    EmojiSpeakItem(
      emoji: '🛋️',
      answer: 'Sofa',
      hint: 's _ _ a',
      meaningTh: 'โซฟา',
    ),
    EmojiSpeakItem(
      emoji: '🚪',
      answer: 'Door',
      hint: 'd _ _ r',
      meaningTh: 'ประตู',
    ),
    EmojiSpeakItem(
      emoji: '🪟',
      answer: 'Window',
      hint: 'w _ _ _ _ w',
      meaningTh: 'หน้าต่าง',
    ),
    EmojiSpeakItem(
      emoji: '💡',
      answer: 'Lamp',
      hint: 'l _ _ _',
      meaningTh: 'โคมไฟ',
    ),
    EmojiSpeakItem(
      emoji: '🪑',
      answer: 'Chair',
      hint: 'c _ _ _ r',
      meaningTh: 'เก้าอี้',
    ),
    EmojiSpeakItem(
      emoji: '🚿',
      answer: 'Shower',
      hint: 's _ _ _ _ r',
      meaningTh: 'ฝักบัว',
    ),
    EmojiSpeakItem(
      emoji: '🛁',
      answer: 'Bathtub',
      hint: 'b _ _ _ _ _ _ b',
      meaningTh: 'อ่างอาบน้ำ',
    ),
  ];

  /// About Me — 1.4 Jobs Speak (deal 8).
  static const _eeJobsPack = <EmojiSpeakItem>[
    EmojiSpeakItem(
      emoji: '👨‍⚕️',
      answer: 'Doctor',
      hint: 'd _ _ _ _ r',
      meaningTh: 'หมอ',
    ),
    EmojiSpeakItem(
      emoji: '👩‍🏫',
      answer: 'Teacher',
      hint: 't _ _ _ _ _ r',
      meaningTh: 'ครู',
    ),
    EmojiSpeakItem(
      emoji: '👨‍🍳',
      answer: 'Chef',
      hint: 'c _ _ _',
      meaningTh: 'เชฟ',
    ),
    EmojiSpeakItem(
      emoji: '👮',
      answer: 'Police',
      hint: 'p _ _ _ _ e',
      meaningTh: 'ตำรวจ',
    ),
    EmojiSpeakItem(
      emoji: '👨‍🌾',
      answer: 'Farmer',
      hint: 'f _ _ _ _ r',
      meaningTh: 'เกษตรกร',
    ),
    EmojiSpeakItem(
      emoji: '🚗',
      answer: 'Driver',
      hint: 'd _ _ _ _ r',
      meaningTh: 'คนขับ',
    ),
    EmojiSpeakItem(
      emoji: '👷',
      answer: 'Engineer',
      hint: 'e _ _ _ _ _ _ r',
      meaningTh: 'วิศวกร',
    ),
    EmojiSpeakItem(
      emoji: '🎨',
      answer: 'Designer',
      hint: 'd _ _ _ _ _ _ r',
      meaningTh: 'นักออกแบบ',
    ),
  ];

  /// About Me — 1.5 Activities Speak (deal 8).
  static const _eeActivitiesPack = <EmojiSpeakItem>[
    EmojiSpeakItem(
      emoji: '⚽',
      answer: 'Soccer',
      hint: 's _ _ _ _ r',
      meaningTh: 'ฟุตบอล',
    ),
    EmojiSpeakItem(
      emoji: '📖',
      answer: 'Read',
      hint: 'r _ _ d',
      meaningTh: 'อ่าน',
    ),
    EmojiSpeakItem(
      emoji: '🎨',
      answer: 'Draw',
      hint: 'd _ _ _',
      meaningTh: 'วาดรูป',
    ),
    EmojiSpeakItem(
      emoji: '🎧',
      answer: 'Music',
      hint: 'm _ _ _ c',
      meaningTh: 'เพลง',
    ),
    EmojiSpeakItem(
      emoji: '🏃',
      answer: 'Run',
      hint: 'r _ _',
      meaningTh: 'วิ่ง',
    ),
    EmojiSpeakItem(
      emoji: '🏊',
      answer: 'Swim',
      hint: 's _ _ m',
      meaningTh: 'ว่ายน้ำ',
    ),
    EmojiSpeakItem(
      emoji: '🚴',
      answer: 'Bicycle',
      hint: 'b _ _ _ _ _ e',
      meaningTh: 'จักรยาน',
    ),
    EmojiSpeakItem(
      emoji: '💃',
      answer: 'Dance',
      hint: 'd _ _ _ e',
      meaningTh: 'เต้น',
    ),
  ];

  /// About Me — 1.6 Animals Speak (deal 8).
  static const _eeAnimalsPack = <EmojiSpeakItem>[
    EmojiSpeakItem(
      emoji: '🐶',
      answer: 'Dog',
      hint: 'd _ _',
      meaningTh: 'หมา',
    ),
    EmojiSpeakItem(
      emoji: '🐱',
      answer: 'Cat',
      hint: 'c _ _',
      meaningTh: 'แมว',
    ),
    EmojiSpeakItem(
      emoji: '🐘',
      answer: 'Elephant',
      hint: 'e _ _ _ _ _ _ t',
      meaningTh: 'ช้าง',
    ),
    EmojiSpeakItem(
      emoji: '🐰',
      answer: 'Rabbit',
      hint: 'r _ _ _ _ t',
      meaningTh: 'กระต่าย',
    ),
    EmojiSpeakItem(
      emoji: '🦁',
      answer: 'Lion',
      hint: 'l _ _ n',
      meaningTh: 'สิงโต',
    ),
    EmojiSpeakItem(
      emoji: '🐵',
      answer: 'Monkey',
      hint: 'm _ _ _ _ y',
      meaningTh: 'ลิง',
    ),
    EmojiSpeakItem(
      emoji: '🐼',
      answer: 'Panda',
      hint: 'p _ _ _ a',
      meaningTh: 'แพนด้า',
    ),
    EmojiSpeakItem(
      emoji: '🦒',
      answer: 'Giraffe',
      hint: 'g _ _ _ _ _ e',
      meaningTh: 'ยีราฟ',
    ),
  ];

  /// About Me — 1.7 Personality Speak (deal 8).
  static const _eePersonalityPack = <EmojiSpeakItem>[
    EmojiSpeakItem(
      emoji: '😂',
      answer: 'Funny',
      hint: 'f _ _ _ y',
      meaningTh: 'ตลก',
    ),
    EmojiSpeakItem(
      emoji: '🙂',
      answer: 'Kind',
      hint: 'k _ _ _',
      meaningTh: 'ใจดี',
    ),
    EmojiSpeakItem(
      emoji: '😊',
      answer: 'Friendly',
      hint: 'f _ _ _ _ _ _ y',
      meaningTh: 'เป็นมิตร',
    ),
    EmojiSpeakItem(
      emoji: '😵',
      answer: 'Busy',
      hint: 'b _ _ _',
      meaningTh: 'ยุ่ง',
    ),
    EmojiSpeakItem(
      emoji: '🤓',
      answer: 'Smart',
      hint: 's _ _ _ t',
      meaningTh: 'ฉลาด',
    ),
    EmojiSpeakItem(
      emoji: '😄',
      answer: 'Happy',
      hint: 'h _ _ _ y',
      meaningTh: 'มีความสุข',
    ),
    EmojiSpeakItem(
      emoji: '😳',
      answer: 'Shy',
      hint: 's _ _',
      meaningTh: 'ขี้อาย',
    ),
    EmojiSpeakItem(
      emoji: '❤️',
      answer: 'Helpful',
      hint: 'h _ _ _ _ _ _ l',
      meaningTh: 'ชอบช่วยเหลือ',
    ),
  ];

  /// Everyday Life — 2.1 Clothes Speak.
  static const _eeClothesPack = <EmojiSpeakItem>[
    EmojiSpeakItem(
      emoji: '👕',
      answer: 'Shirt',
      hint: 's _ _ _ t',
      meaningTh: 'เสื้อเชิ้ต',
    ),
    EmojiSpeakItem(
      emoji: '👖',
      answer: 'Pants',
      hint: 'p _ _ _ s',
      meaningTh: 'กางเกง',
    ),
    EmojiSpeakItem(
      emoji: '👗',
      answer: 'Dress',
      hint: 'd _ _ _ s',
      meaningTh: 'เดรส',
    ),
    EmojiSpeakItem(
      emoji: '👟',
      answer: 'Shoes',
      hint: 's _ _ _ s',
      meaningTh: 'รองเท้า',
    ),
    EmojiSpeakItem(
      emoji: '🧢',
      answer: 'Cap',
      hint: 'c _ _',
      meaningTh: 'หมวก',
    ),
    EmojiSpeakItem(
      emoji: '🧥',
      answer: 'Jacket',
      hint: 'j _ _ _ _ t',
      meaningTh: 'แจ็กเก็ต',
    ),
    EmojiSpeakItem(
      emoji: '🧦',
      answer: 'Socks',
      hint: 's _ _ _ s',
      meaningTh: 'ถุงเท้า',
    ),
    EmojiSpeakItem(
      emoji: '👔',
      answer: 'Tie',
      hint: 't _ _',
      meaningTh: 'เนคไท',
    ),
    EmojiSpeakItem(
      emoji: '🩳',
      answer: 'Shorts',
      hint: 's _ _ _ _ s',
      meaningTh: 'กางเกงขาสั้น',
    ),
    EmojiSpeakItem(
      emoji: '🧤',
      answer: 'Gloves',
      hint: 'g _ _ _ _ s',
      meaningTh: 'ถุงมือ',
    ),
    EmojiSpeakItem(
      emoji: '🥾',
      answer: 'Boots',
      hint: 'b _ _ _ s',
      meaningTh: 'รองเท้าบูท',
    ),
    EmojiSpeakItem(
      emoji: '🧣',
      answer: 'Scarf',
      hint: 's _ _ _ f',
      meaningTh: 'ผ้าพันคอ',
    ),
  ];

  /// Everyday Life — 2.2 Menu Speak (no Ice Cream — use Cake / Sandwich / Pasta).
  static const _eeMenuPack = <EmojiSpeakItem>[
    EmojiSpeakItem(
      emoji: '🥗',
      answer: 'Salad',
      hint: 's _ _ _ d',
      meaningTh: 'สลัด',
    ),
    EmojiSpeakItem(
      emoji: '🍜',
      answer: 'Noodles',
      hint: 'n _ _ _ _ _ s',
      meaningTh: 'บะหมี่ / ก๋วยเตี๋ยว',
    ),
    EmojiSpeakItem(
      emoji: '🍛',
      answer: 'Curry',
      hint: 'c _ _ _ y',
      meaningTh: 'แกง',
    ),
    EmojiSpeakItem(
      emoji: '🍣',
      answer: 'Sushi',
      hint: 's _ _ _ i',
      meaningTh: 'ซูชิ',
    ),
    EmojiSpeakItem(
      emoji: '🍗',
      answer: 'Chicken',
      hint: 'c _ _ _ _ _ n',
      meaningTh: 'ไก่',
    ),
    EmojiSpeakItem(
      emoji: '🥩',
      answer: 'Steak',
      hint: 's _ _ _ k',
      meaningTh: 'สเต๊ก',
    ),
    EmojiSpeakItem(
      emoji: '🍚',
      answer: 'Rice',
      hint: 'r _ _ _',
      meaningTh: 'ข้าว',
    ),
    EmojiSpeakItem(
      emoji: '🍰',
      answer: 'Cake',
      hint: 'c _ _ _',
      meaningTh: 'เค้ก',
    ),
    EmojiSpeakItem(
      emoji: '🥪',
      answer: 'Sandwich',
      hint: 's _ _ _ _ _ _ h',
      meaningTh: 'แซนด์วิช',
    ),
    EmojiSpeakItem(
      emoji: '🍝',
      answer: 'Pasta',
      hint: 'p _ _ _ a',
      meaningTh: 'พาสต้า',
    ),
  ];

  /// Everyday Life — 2.3 Coffee Speak.
  static const _eeCoffeePack = <EmojiSpeakItem>[
    EmojiSpeakItem(
      emoji: '☕',
      answer: 'Coffee',
      hint: 'c _ _ _ _ e',
      meaningTh: 'กาแฟ',
    ),
    EmojiSpeakItem(
      emoji: '🥛',
      answer: 'Milk',
      hint: 'm _ _ _',
      meaningTh: 'นม',
    ),
    EmojiSpeakItem(
      emoji: '🍵',
      answer: 'Tea',
      hint: 't _ _',
      meaningTh: 'ชา',
    ),
    EmojiSpeakItem(
      emoji: '🧊',
      answer: 'Ice',
      hint: 'i _ _',
      meaningTh: 'น้ำแข็ง',
    ),
    EmojiSpeakItem(
      emoji: '🍯',
      answer: 'Honey',
      hint: 'h _ _ _ y',
      meaningTh: 'น้ำผึ้ง',
    ),
    EmojiSpeakItem(
      emoji: '🍬',
      answer: 'Sugar',
      hint: 's _ _ _ r',
      meaningTh: 'น้ำตาล',
    ),
    EmojiSpeakItem(
      emoji: '🥤',
      answer: 'Straw',
      hint: 's _ _ _ w',
      meaningTh: 'หลอด',
    ),
    EmojiSpeakItem(
      emoji: '🧋',
      answer: 'Bubble',
      hint: 'b _ _ _ _ e',
      meaningTh: 'ชานมไข่มุก',
    ),
    EmojiSpeakItem(
      emoji: '🫘',
      answer: 'Beans',
      hint: 'b _ _ _ s',
      meaningTh: 'เมล็ดกาแฟ',
    ),
    EmojiSpeakItem(
      emoji: '🥄',
      answer: 'Spoon',
      hint: 's _ _ _ n',
      meaningTh: 'ช้อน',
    ),
    EmojiSpeakItem(
      emoji: '🥤',
      answer: 'Cup',
      hint: 'c _ _',
      meaningTh: 'แก้ว',
    ),
    EmojiSpeakItem(
      emoji: '💵',
      answer: 'Bill',
      hint: 'b _ _ _',
      meaningTh: 'บิล / ใบเสร็จ',
    ),
  ];

  /// Everyday Life — 2.4 Places Speak.
  static const _eePlacesPack = <EmojiSpeakItem>[
    EmojiSpeakItem(
      emoji: '🏫',
      answer: 'School',
      hint: 's _ _ _ _ l',
      meaningTh: 'โรงเรียน',
    ),
    EmojiSpeakItem(
      emoji: '🏥',
      answer: 'Hospital',
      hint: 'h _ _ _ _ _ _ _',
      meaningTh: 'โรงพยาบาล',
    ),
    EmojiSpeakItem(
      emoji: '🏦',
      answer: 'Bank',
      hint: 'b _ _ _',
      meaningTh: 'ธนาคาร',
    ),
    EmojiSpeakItem(
      emoji: '🏪',
      answer: 'Store',
      hint: 's _ _ _ e',
      meaningTh: 'ร้านค้า',
    ),
    EmojiSpeakItem(
      emoji: '🍽️',
      answer: 'Restaurant',
      hint: 'r _ _ _ _ _ _ _ _ t',
      meaningTh: 'ร้านอาหาร',
    ),
    EmojiSpeakItem(
      emoji: '🏨',
      answer: 'Hotel',
      hint: 'h _ _ _ l',
      meaningTh: 'โรงแรม',
    ),
    EmojiSpeakItem(
      emoji: '☕',
      answer: 'Cafe',
      hint: 'c _ _ _',
      meaningTh: 'คาเฟ่',
    ),
    EmojiSpeakItem(
      emoji: '🎬',
      answer: 'Cinema',
      hint: 'c _ _ _ _ _ a',
      meaningTh: 'โรงหนัง',
    ),
    EmojiSpeakItem(
      emoji: '🌳',
      answer: 'Park',
      hint: 'p _ _ _',
      meaningTh: 'สวนสาธารณะ',
    ),
    EmojiSpeakItem(
      emoji: '🛒',
      answer: 'Market',
      hint: 'm _ _ _ _ t',
      meaningTh: 'ตลาด',
    ),
    EmojiSpeakItem(
      emoji: '✈️',
      answer: 'Airport',
      hint: 'a _ _ _ _ _ _ t',
      meaningTh: 'สนามบิน',
    ),
    EmojiSpeakItem(
      emoji: '🚉',
      answer: 'Station',
      hint: 's _ _ _ _ _ _ n',
      meaningTh: 'สถานี',
    ),
  ];

  /// Everyday Life — 2.5 Vehicles Speak.
  static const _eeVehiclesPack = <EmojiSpeakItem>[
    EmojiSpeakItem(
      emoji: '🚗',
      answer: 'Car',
      hint: 'c _ _',
      meaningTh: 'รถเก๋ง',
    ),
    EmojiSpeakItem(
      emoji: '🚌',
      answer: 'Bus',
      hint: 'b _ _',
      meaningTh: 'รถเมล์',
    ),
    EmojiSpeakItem(
      emoji: '🚕',
      answer: 'Taxi',
      hint: 't _ _ _',
      meaningTh: 'แท็กซี่',
    ),
    EmojiSpeakItem(
      emoji: '🚆',
      answer: 'Train',
      hint: 't _ _ _ _',
      meaningTh: 'รถไฟ',
    ),
    EmojiSpeakItem(
      emoji: '✈️',
      answer: 'Airplane',
      hint: 'a _ _ _ _ _ _ _',
      meaningTh: 'เครื่องบิน',
    ),
    EmojiSpeakItem(
      emoji: '🚲',
      answer: 'Bicycle',
      hint: 'b _ _ _ _ _ e',
      meaningTh: 'จักรยาน',
    ),
    EmojiSpeakItem(
      emoji: '🏍️',
      answer: 'Motorcycle',
      hint: 'm _ _ _ _ _ _ _ _ e',
      meaningTh: 'มอเตอร์ไซค์',
    ),
    EmojiSpeakItem(
      emoji: '🚤',
      answer: 'Boat',
      hint: 'b _ _ _',
      meaningTh: 'เรือ',
    ),
    EmojiSpeakItem(
      emoji: '🚢',
      answer: 'Ship',
      hint: 's _ _ _',
      meaningTh: 'เรือใหญ่',
    ),
    EmojiSpeakItem(
      emoji: '🚁',
      answer: 'Helicopter',
      hint: 'h _ _ _ _ _ _ _ _ r',
      meaningTh: 'เฮลิคอปเตอร์',
    ),
    EmojiSpeakItem(
      emoji: '🚐',
      answer: 'Van',
      hint: 'v _ _',
      meaningTh: 'รถตู้',
    ),
    EmojiSpeakItem(
      emoji: '🚚',
      answer: 'Truck',
      hint: 't _ _ _ _',
      meaningTh: 'รถบรรทุก',
    ),
  ];

  /// Everyday Life — 2.8 Airport Country Pack.
  static const _eeCountriesPack = <EmojiSpeakItem>[
    EmojiSpeakItem(
      emoji: '🇹🇭',
      answer: 'Thailand',
      hint: 'T _ _ _ _ _ _ _',
      meaningTh: 'ประเทศไทย',
    ),
    EmojiSpeakItem(
      emoji: '🇺🇸',
      answer: 'United States',
      hint: 'U _ _ _ _ _   S _ _ _ _ _',
      meaningTh: 'สหรัฐอเมริกา',
    ),
    EmojiSpeakItem(
      emoji: '🇬🇧',
      answer: 'United Kingdom',
      hint: 'U _ _ _ _ _   K _ _ _ _ _ _',
      meaningTh: 'สหราชอาณาจักร',
    ),
    EmojiSpeakItem(
      emoji: '🇯🇵',
      answer: 'Japan',
      hint: 'J _ _ _ _',
      meaningTh: 'ญี่ปุ่น',
    ),
    EmojiSpeakItem(
      emoji: '🇨🇳',
      answer: 'China',
      hint: 'C _ _ _ _',
      meaningTh: 'จีน',
    ),
    EmojiSpeakItem(
      emoji: '🇰🇷',
      answer: 'South Korea',
      hint: 'S _ _ _ _   K _ _ _ _',
      meaningTh: 'เกาหลีใต้',
    ),
    EmojiSpeakItem(
      emoji: '🇸🇬',
      answer: 'Singapore',
      hint: 'S _ _ _ _ _ _ _ _',
      meaningTh: 'สิงคโปร์',
    ),
    EmojiSpeakItem(
      emoji: '🇫🇷',
      answer: 'France',
      hint: 'F _ _ _ _ _',
      meaningTh: 'ฝรั่งเศส',
    ),
    EmojiSpeakItem(
      emoji: '🇩🇪',
      answer: 'Germany',
      hint: 'G _ _ _ _ _ _',
      meaningTh: 'เยอรมนี',
    ),
    EmojiSpeakItem(
      emoji: '🇦🇺',
      answer: 'Australia',
      hint: 'A _ _ _ _ _ _ _ _',
      meaningTh: 'ออสเตรเลีย',
    ),
    EmojiSpeakItem(
      emoji: '🇮🇳',
      answer: 'India',
      hint: 'I _ _ _ _',
      meaningTh: 'อินเดีย',
    ),
    EmojiSpeakItem(
      emoji: '🇨🇦',
      answer: 'Canada',
      hint: 'C _ _ _ _ _',
      meaningTh: 'แคนาดา',
    ),
  ];

  /// Everyday Life — lessons 2.7–2.9 (deal 7).
  static const _eeEverydayLife3 = <EmojiSpeakItem>[
    // Hotel
    EmojiSpeakItem(
      emoji: '📅',
      answer: 'Reservation',
      hint: 'R _ _ e _ _ _ _ _ _ n',
      meaningTh: 'การจอง',
    ),
    EmojiSpeakItem(
      emoji: '🛏️',
      answer: 'Room',
      hint: 'R _ o _',
      meaningTh: 'ห้อง',
    ),
    EmojiSpeakItem(
      emoji: '🔑',
      answer: 'Key',
      hint: 'K _ y',
      meaningTh: 'กุญแจ',
    ),
    EmojiSpeakItem(
      emoji: '🛂',
      answer: 'Passport',
      hint: 'P _ s _ _ o _ t',
      meaningTh: 'พาสปอร์ต',
    ),
    EmojiSpeakItem(
      emoji: '🏨',
      answer: 'Hotel',
      hint: 'H _ t _ l',
      meaningTh: 'โรงแรม',
    ),
    EmojiSpeakItem(
      emoji: '🛎️',
      answer: 'Reception',
      hint: 'R _ _ e _ _ _ _ n',
      meaningTh: 'แผนกต้อนรับ',
    ),
    EmojiSpeakItem(
      emoji: '🚪',
      answer: 'Door',
      hint: 'D _ o _',
      meaningTh: 'ประตู',
    ),
    // Airport
    EmojiSpeakItem(
      emoji: '🎫',
      answer: 'Boarding pass',
      hint: 'B _ _ r _ _ _ _ g P _ _ s',
      meaningTh: 'บัตรขึ้นเครื่อง',
    ),
    EmojiSpeakItem(
      emoji: '🚪5️⃣',
      answer: 'Gate',
      hint: 'G _ t _',
      meaningTh: 'เกต',
    ),
    EmojiSpeakItem(
      emoji: '🧳',
      answer: 'Baggage',
      hint: 'B _ _ g _ _ e',
      meaningTh: 'กระเป๋าเดินทาง',
    ),
    EmojiSpeakItem(
      emoji: '✈️',
      answer: 'Flight',
      hint: 'F _ i _ h t',
      meaningTh: 'เที่ยวบิน',
    ),
    EmojiSpeakItem(
      emoji: '🛫',
      answer: 'Airplane',
      hint: 'A _ _ p _ _ _ e',
      meaningTh: 'เครื่องบิน',
    ),
    EmojiSpeakItem(
      emoji: '🪑',
      answer: 'Seat',
      hint: 'S _ a _',
      meaningTh: 'ที่นั่ง',
    ),
    // Pharmacy
    EmojiSpeakItem(
      emoji: '💊',
      answer: 'Medicine',
      hint: 'M _ _ i _ _ _ e',
      meaningTh: 'ยา',
    ),
    EmojiSpeakItem(
      emoji: '🤕',
      answer: 'Headache',
      hint: 'H _ _ d _ _ _ h e',
      meaningTh: 'ปวดหัว',
    ),
    EmojiSpeakItem(
      emoji: '🌡️',
      answer: 'Fever',
      hint: 'F _ v _ r',
      meaningTh: 'ไข้',
    ),
    EmojiSpeakItem(
      emoji: '🏥',
      answer: 'Pharmacy',
      hint: 'P _ _ r _ _ _ c y',
      meaningTh: 'ร้านยา',
    ),
    EmojiSpeakItem(
      emoji: '🤒',
      answer: 'Sick',
      hint: 'S _ c _',
      meaningTh: 'ป่วย',
    ),
    EmojiSpeakItem(
      emoji: '🩹',
      answer: 'Bandage',
      hint: 'B _ _ d _ _ e',
      meaningTh: 'พลาสเตอร์ / ผ้าพันแผล',
    ),
  ];

  /// Stories 3.E1 — Adventure Pack (3.3 Vacation) · deal 8.
  static const _eeStories1 = <EmojiSpeakItem>[
    EmojiSpeakItem(
      emoji: '🥾',
      answer: 'hike',
      hint: 'H _ k e',
      meaningTh: 'เดินป่า',
    ),
    EmojiSpeakItem(
      emoji: '⛺',
      answer: 'camp',
      hint: 'C _ m p',
      meaningTh: 'ตั้งแคมป์',
    ),
    EmojiSpeakItem(
      emoji: '🧗',
      answer: 'climb',
      hint: 'C l _ m b',
      meaningTh: 'ปีน',
    ),
    EmojiSpeakItem(
      emoji: '🤿',
      answer: 'dive',
      hint: 'D _ v e',
      meaningTh: 'ดำน้ำ',
    ),
    EmojiSpeakItem(
      emoji: '🏄',
      answer: 'surf',
      hint: 'S _ r f',
      meaningTh: 'เล่นเซิร์ฟ',
    ),
    EmojiSpeakItem(
      emoji: '💦',
      answer: 'waterfall',
      hint: 'W _ t _ r f _ l l',
      meaningTh: 'น้ำตก',
    ),
    EmojiSpeakItem(
      emoji: '🏔️',
      answer: 'mountain',
      hint: 'M _ u n t _ _ n',
      meaningTh: 'ภูเขา',
    ),
    EmojiSpeakItem(
      emoji: '🏝️',
      answer: 'island',
      hint: '_ s l _ n d',
      meaningTh: 'เกาะ',
    ),
  ];

  /// Stories 3.E2 — Celebration Pack (3.4 Birthday) · deal 8.
  static const _eeStories2 = <EmojiSpeakItem>[
    EmojiSpeakItem(
      emoji: '🎂',
      answer: 'birthday',
      hint: 'B _ r t h d _ y',
      meaningTh: 'วันเกิด',
    ),
    EmojiSpeakItem(
      emoji: '🎉',
      answer: 'party',
      hint: 'P _ r t y',
      meaningTh: 'งานปาร์ตี้',
    ),
    EmojiSpeakItem(
      emoji: '🍰',
      answer: 'cake',
      hint: 'C _ k e',
      meaningTh: 'เค้ก',
    ),
    EmojiSpeakItem(
      emoji: '🎁',
      answer: 'gift',
      hint: 'G _ f t',
      meaningTh: 'ของขวัญ',
    ),
    EmojiSpeakItem(
      emoji: '🕯️',
      answer: 'candle',
      hint: 'C _ n d l e',
      meaningTh: 'เทียน',
    ),
    EmojiSpeakItem(
      emoji: '🎈',
      answer: 'balloon',
      hint: 'B _ l l _ o n',
      meaningTh: 'ลูกโป่ง',
    ),
    EmojiSpeakItem(
      emoji: '💌',
      answer: 'invite',
      hint: '_ n v _ t e',
      meaningTh: 'เชิญ',
    ),
    EmojiSpeakItem(
      emoji: '🥳',
      answer: 'celebrate',
      hint: 'C _ l _ b r _ t e',
      meaningTh: 'ฉลอง',
    ),
    EmojiSpeakItem(
      emoji: '😲',
      answer: 'surprise',
      hint: 'S u r p r _ s e',
      meaningTh: 'เซอร์ไพรส์',
    ),
    EmojiSpeakItem(
      emoji: '🃏',
      answer: 'card',
      hint: 'C _ r d',
      meaningTh: 'การ์ด',
    ),
    EmojiSpeakItem(
      emoji: '⭐',
      answer: 'wish',
      hint: 'W _ s h',
      meaningTh: 'อธิษฐาน',
    ),
    EmojiSpeakItem(
      emoji: '👤',
      answer: 'guest',
      hint: 'G u _ s t',
      meaningTh: 'แขก',
    ),
    EmojiSpeakItem(
      emoji: '🎀',
      answer: 'decorate',
      hint: 'D _ c _ r _ t e',
      meaningTh: 'ตกแต่ง',
    ),
    EmojiSpeakItem(
      emoji: '🎆',
      answer: 'fireworks',
      hint: 'F _ r _ w _ r k s',
      meaningTh: 'ดอกไม้ไฟ',
    ),
    EmojiSpeakItem(
      emoji: '🎊',
      answer: 'confetti',
      hint: 'C _ n f _ t t i',
      meaningTh: 'กระดาษโปรย',
    ),
  ];

  /// Stories 3.E3 — Feelings & Problems Pack (3.7 Bad Day) · deal 8.
  static const _eeStories3 = <EmojiSpeakItem>[
    EmojiSpeakItem(
      emoji: '😫',
      answer: 'tired',
      hint: 'T _ r _ d',
      meaningTh: 'เหนื่อย',
    ),
    EmojiSpeakItem(
      emoji: '🤒',
      answer: 'sick',
      hint: 'S _ c k',
      meaningTh: 'ป่วย',
    ),
    EmojiSpeakItem(
      emoji: '⏰',
      answer: 'late',
      hint: 'L _ t e',
      meaningTh: 'สาย',
    ),
    EmojiSpeakItem(
      emoji: '🗺️',
      answer: 'lost',
      hint: 'L _ s t',
      meaningTh: 'หลงทาง',
    ),
    EmojiSpeakItem(
      emoji: '🔧',
      answer: 'broken',
      hint: 'B r _ k _ n',
      meaningTh: 'พัง / เสีย',
    ),
    EmojiSpeakItem(
      emoji: '😟',
      answer: 'worried',
      hint: 'W _ r r _ e d',
      meaningTh: 'กังวล',
    ),
    EmojiSpeakItem(
      emoji: '😠',
      answer: 'angry',
      hint: '_ n g r y',
      meaningTh: 'โกรธ',
    ),
    EmojiSpeakItem(
      emoji: '😞',
      answer: 'upset',
      hint: 'U p s _ t',
      meaningTh: 'ไม่พอใจ / เศร้า',
    ),
    EmojiSpeakItem(
      emoji: '😰',
      answer: 'nervous',
      hint: 'N _ r v _ u s',
      meaningTh: 'ประหม่า',
    ),
    EmojiSpeakItem(
      emoji: '😨',
      answer: 'scared',
      hint: 'S c _ r _ d',
      meaningTh: 'กลัว',
    ),
    EmojiSpeakItem(
      emoji: '😢',
      answer: 'miss',
      hint: 'M _ s s',
      meaningTh: 'คิดถึง / พลาด',
    ),
    EmojiSpeakItem(
      emoji: '🤔',
      answer: 'forget',
      hint: 'F _ r g _ t',
      meaningTh: 'ลืม',
    ),
    EmojiSpeakItem(
      emoji: '🤕',
      answer: 'fall',
      hint: 'F _ l l',
      meaningTh: 'ล้ม',
    ),
    EmojiSpeakItem(
      emoji: '🩹',
      answer: 'hurt',
      hint: 'H _ r t',
      meaningTh: 'เจ็บ',
    ),
    EmojiSpeakItem(
      emoji: '🚧',
      answer: 'stuck',
      hint: 'S t _ c k',
      meaningTh: 'ติด / ไปไม่ได้',
    ),
  ];
}
