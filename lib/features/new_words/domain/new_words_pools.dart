import 'dart:math';

import 'package:dio/dio.dart';

/// One New Words card: emoji + English + Thai reading + Thai meaning.
class NewWordsItem {
  const NewWordsItem({
    required this.emoji,
    required this.answer,
    required this.reading,
    required this.meaningTh,
    this.acceptedAnswers = const [],
    this.level,
    this.detail,
    this.usage,
  });

  factory NewWordsItem.fromJson(Map<String, dynamic> json) => NewWordsItem(
        emoji: json['emoji'] as String? ?? '',
        answer: json['answer'] as String? ?? '',
        reading: json['reading'] as String? ?? '',
        meaningTh: json['meaningTh'] as String? ?? '',
        acceptedAnswers: (json['acceptedAnswers'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(growable: false),
        level: (json['level'] as num?)?.toInt(),
        detail: json['detail'] as String?,
        usage: json['usage'] as String?,
      );

  final String emoji;
  final String answer;
  final String reading;
  final String meaningTh;

  /// Synonyms graded as correct in addition to [answer].
  final List<String> acceptedAnswers;

  /// List view: filled bars out of [NewWordsPools.listLevelMax].
  final int? level;

  /// List view: short label in place of the bars (e.g. `05:00–06:00`).
  final String? detail;

  /// List view: how the word is used (e.g. `at dawn`).
  final String? usage;
}

/// How a pack is taught: one card at a time, or every word as a list row.
class NewWordsPackStyle {
  const NewWordsPackStyle({
    this.isList = false,
    this.note,
    this.example,
    this.stars = false,
  });

  final bool isList;

  /// Draw levels as rating stars instead of bars.
  final bool stars;

  /// Footnote under the list (e.g. what the bars mean).
  final String? note;

  /// Sentence with `___` filled by the highlighted word.
  final String? example;
}

/// Static pools keyed by Foundation / debug ids (e.g. `new_words_demo`).
abstract final class NewWordsPools {
  static const minPackSize = 3;
  static const maxPackSize = 4;
  static const listLevelMax = 5;
  static const demoPoolId = 'new_words_demo';
  static const bananaCost = 1;
  static const iconAsset = 'assets/images/new_words/game_icon.webp';
  static const headerBannerAsset = 'assets/images/new_words/header_banner.jpg';

  static const Map<String, List<NewWordsItem>> _byPoolId = {
    demoPoolId: _demo,
    'new_words_how_i_feel': _howIFeel,
    'new_words_more_feelings': _moreFeelings,
    'new_words_people_around_me': _peopleAroundMe,
    'new_words_family_words': _familyWords,
    'new_words_more_family': _moreFamily,
    'new_words_everyday_objects': _everydayObjects,
    'new_words_more_everyday_things': _moreEverydayThings,
    'new_words_colours_1': _colours1,
    'new_words_colours_2': _colours2,
    'new_words_personal_things': _personalThings,
    'new_words_more_personal_things': _morePersonalThings,
    'new_words_days_1': _days1,
    'new_words_days_2': _days2,
    'new_words_drinks': _drinks,
    'new_words_food': _food,
    'new_words_action_words': _actionWords,
    'new_words_more_actions': _moreActions,
    'new_words_daily_actions': _dailyActions,
    'new_words_more_daily_actions': _moreDailyActions,
    'new_words_actions_happening_now': _actionsHappeningNow,
    'new_words_question_clues_1': _questionClues1,
    'new_words_question_clues_2': _questionClues2,
    'new_words_around_the_room': _aroundTheRoom,
    'new_words_places_and_fixtures': _placesAndFixtures,
    'new_words_places_1': _places1,
    'new_words_places_2': _places2,
    'new_words_transport': _transport,
    'new_words_more_ways_to_go': _moreWaysToGo,
    'new_words_what_who': _whatWho,
    'new_words_where_here_there': _whereHereThere,
    'new_words_months_1': _months1,
    'new_words_months_2': _months2,
    'new_words_how_much_how_many': _howMuchHowMany,
    'new_words_months_3': _months3,
  };

  /// Packs served by the API (Adventure A2) once fetched this session.
  static final Map<String, List<NewWordsItem>> _remoteByPoolId = {};
  static final Map<String, NewWordsPackStyle> _remoteStyleByPoolId = {};

  static NewWordsPackStyle style(String poolId) =>
      _remoteStyleByPoolId[poolId] ?? const NewWordsPackStyle();

  static List<NewWordsItem> items(String poolId) {
    final pool = _byPoolId[poolId] ?? _remoteByPoolId[poolId];
    if (pool == null || pool.isEmpty) return const [];
    return List<NewWordsItem>.from(pool);
  }

  static bool hasPool(String poolId) =>
      _byPoolId.containsKey(poolId) || _remoteByPoolId.containsKey(poolId);

  /// Bundled pack, else `GET /mini-games/new-words/:poolId/deal` (cached).
  static Future<List<NewWordsItem>> load(Dio dio, String poolId) async {
    final local = items(poolId);
    if (local.isNotEmpty) return local;
    final response = await dio.get<Map<String, dynamic>>(
      '/mini-games/new-words/$poolId/deal',
    );
    final pack = (response.data?['items'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(NewWordsItem.fromJson)
        .where((item) => item.emoji.isNotEmpty && item.answer.isNotEmpty)
        .toList(growable: false);
    if (pack.isNotEmpty) {
      _remoteByPoolId[poolId] = pack;
      final note = (response.data?['note'] as String?)?.trim();
      final example = (response.data?['example'] as String?)?.trim();
      _remoteStyleByPoolId[poolId] = NewWordsPackStyle(
        isList: response.data?['layout'] == 'list',
        note: note == null || note.isEmpty ? null : note,
        example: example == null || example.isEmpty ? null : example,
        stars: response.data?['levelStyle'] == 'stars',
      );
    }
    return List<NewWordsItem>.from(pack);
  }

  static bool isDemoPool(String poolId) => poolId == demoPoolId;

  /// Three recall options: the target plus two other pack words, shuffled.
  static List<NewWordsItem> recallChoices(
    NewWordsItem target, {
    required List<NewWordsItem> pack,
    Random? random,
  }) {
    final needle = target.answer.trim().toLowerCase();
    final others = pack
        .where((item) => item.answer.trim().toLowerCase() != needle)
        .toList()
      ..shuffle(random);
    final choices = <NewWordsItem>[target, ...others.take(2)];
    choices.shuffle(random);
    return choices;
  }

  static const _demo = [
    NewWordsItem(
      emoji: "🍎",
      answer: "apple",
      reading: "แอพ-เปิล",
      meaningTh: "แอปเปิล",
    ),
    NewWordsItem(
      emoji: "📘",
      answer: "book",
      reading: "บุ๊ค",
      meaningTh: "หนังสือ",
    ),
    NewWordsItem(
      emoji: "💧",
      answer: "water",
      reading: "วอ-เตอร์",
      meaningTh: "น้ำ",
    ),
  ];

  static const _howIFeel = [
    NewWordsItem(
      emoji: "😊",
      answer: "happy",
      reading: "แฮป-ปี้",
      meaningTh: "มีความสุข",
    ),
    NewWordsItem(
      emoji: "😴",
      answer: "tired",
      reading: "ไท-เอิร์ด",
      meaningTh: "เหนื่อย",
    ),
    NewWordsItem(
      emoji: "😋",
      answer: "hungry",
      reading: "ฮัง-กรี้",
      meaningTh: "หิว",
    ),
  ];

  static const _moreFeelings = [
    NewWordsItem(
      emoji: "🥵",
      answer: "hot",
      reading: "ฮ็อท",
      meaningTh: "ร้อน",
    ),
    NewWordsItem(
      emoji: "🥶",
      answer: "cold",
      reading: "โคลด์",
      meaningTh: "หนาว",
    ),
    NewWordsItem(
      emoji: "🤒",
      answer: "sick",
      reading: "ซิก",
      meaningTh: "ป่วย",
    ),
  ];

  static const _peopleAroundMe = [
    NewWordsItem(
      emoji: "🧑‍🏫",
      answer: "teacher",
      reading: "ที-เชอร์",
      meaningTh: "ครู",
    ),
    NewWordsItem(
      emoji: "🧑‍🎓",
      answer: "student",
      reading: "สตัด-เด็นท์",
      meaningTh: "นักเรียน",
    ),
    NewWordsItem(
      emoji: "🧑‍⚕️",
      answer: "doctor",
      reading: "ด็อก-เตอร์",
      meaningTh: "หมอ",
    ),
  ];

  static const _familyWords = [
    NewWordsItem(
      emoji: "👩",
      answer: "mother",
      reading: "มา-เธอร์",
      meaningTh: "แม่",
    ),
    NewWordsItem(
      emoji: "👨",
      answer: "father",
      reading: "ฟา-เธอร์",
      meaningTh: "พ่อ",
    ),
    NewWordsItem(
      emoji: "👧",
      answer: "sister",
      reading: "ซิส-เตอร์",
      meaningTh: "พี่สาวหรือน้องสาว",
    ),
    NewWordsItem(
      emoji: "👦",
      answer: "brother",
      reading: "บรา-เธอร์",
      meaningTh: "พี่ชายหรือน้องชาย",
    ),
  ];

  static const _moreFamily = [
    NewWordsItem(
      emoji: "👩‍🦱",
      answer: "aunt",
      reading: "อ๊านท์",
      meaningTh: "ป้าหรือน้า",
    ),
    NewWordsItem(
      emoji: "👨‍🦱",
      answer: "uncle",
      reading: "อัง-เคิล",
      meaningTh: "ลุงหรืออา",
    ),
    NewWordsItem(
      emoji: "🧒",
      answer: "cousin",
      reading: "คัส-ซิน",
      meaningTh: "ลูกพี่ลูกน้อง",
    ),
  ];

  static const _everydayObjects = [
    NewWordsItem(
      emoji: "📖",
      answer: "book",
      reading: "บุ๊ค",
      meaningTh: "หนังสือ",
    ),
    NewWordsItem(
      emoji: "🎒",
      answer: "bag",
      reading: "แบ็ก",
      meaningTh: "กระเป๋า",
    ),
    NewWordsItem(
      emoji: "🖊️",
      answer: "pen",
      reading: "เพน",
      meaningTh: "ปากกา",
    ),
    NewWordsItem(
      emoji: "🍎",
      answer: "apple",
      reading: "แอพ-เปิล",
      meaningTh: "แอปเปิล",
    ),
  ];

  static const _moreEverydayThings = [
    NewWordsItem(
      emoji: "🥤",
      answer: "cup",
      reading: "คัพ",
      meaningTh: "ถ้วย",
    ),
    NewWordsItem(
      emoji: "📱",
      answer: "phone",
      reading: "โฟน",
      meaningTh: "โทรศัพท์",
    ),
    NewWordsItem(
      emoji: "🔑",
      answer: "key",
      reading: "คีย์",
      meaningTh: "กุญแจ",
    ),
  ];

  static const _colours1 = [
    NewWordsItem(
      emoji: "🔴",
      answer: "red",
      reading: "เรด",
      meaningTh: "สีแดง",
    ),
    NewWordsItem(
      emoji: "🔵",
      answer: "blue",
      reading: "บลู",
      meaningTh: "สีน้ำเงิน",
    ),
    NewWordsItem(
      emoji: "🟢",
      answer: "green",
      reading: "กรีน",
      meaningTh: "สีเขียว",
    ),
  ];

  static const _colours2 = [
    NewWordsItem(
      emoji: "🟡",
      answer: "yellow",
      reading: "เยล-โล่",
      meaningTh: "สีเหลือง",
    ),
    NewWordsItem(
      emoji: "⚫",
      answer: "black",
      reading: "แบล็ก",
      meaningTh: "สีดำ",
    ),
    NewWordsItem(
      emoji: "⚪",
      answer: "white",
      reading: "ไวท์",
      meaningTh: "สีขาว",
    ),
  ];

  static const _personalThings = [
    NewWordsItem(
      emoji: "📱",
      answer: "phone",
      reading: "โฟน",
      meaningTh: "โทรศัพท์",
    ),
    NewWordsItem(
      emoji: "🔑",
      answer: "key",
      reading: "คีย์",
      meaningTh: "กุญแจ",
    ),
    NewWordsItem(
      emoji: "👕",
      answer: "shirt",
      reading: "เชิร์ต",
      meaningTh: "เสื้อ",
    ),
    NewWordsItem(
      emoji: "🎒",
      answer: "bag",
      reading: "แบ็ก",
      meaningTh: "กระเป๋า",
    ),
  ];

  static const _morePersonalThings = [
    NewWordsItem(
      emoji: "🧢",
      answer: "hat",
      reading: "แฮท",
      meaningTh: "หมวก",
    ),
    NewWordsItem(
      emoji: "⌚",
      answer: "watch",
      reading: "ว็อทช์",
      meaningTh: "นาฬิกาข้อมือ",
    ),
    NewWordsItem(
      emoji: "☂️",
      answer: "umbrella",
      reading: "อัม-เบรล-ล่า",
      meaningTh: "ร่ม",
    ),
  ];

  static const _whatWho = [
    NewWordsItem(
      emoji: "❓",
      answer: "what",
      reading: "ว็อท",
      meaningTh: "อะไร (ในตัวอย่างถามว่าสิ่งนั้นคืออะไร)",
    ),
    NewWordsItem(
      emoji: "👤",
      answer: "who",
      reading: "ฮู",
      meaningTh: "ใคร (ถามตัวตน)",
    ),
  ];

  static const _whereHereThere = [
    NewWordsItem(
      emoji: "📍",
      answer: "where",
      reading: "แวร์",
      meaningTh: "ที่ไหน",
    ),
    NewWordsItem(
      emoji: "⬇️",
      answer: "here",
      reading: "เฮียร์",
      meaningTh: "ที่นี่",
    ),
    NewWordsItem(
      emoji: "➡️",
      answer: "there",
      reading: "แดร์",
      meaningTh: "ที่นั่น",
    ),
  ];

  static const _months1 = [
    NewWordsItem(
      emoji: "1️⃣",
      answer: "January",
      reading: "แจน-ยู-อะ-รี",
      meaningTh: "มกราคม",
    ),
    NewWordsItem(
      emoji: "2️⃣",
      answer: "February",
      reading: "เฟบ-รู-อะ-รี",
      meaningTh: "กุมภาพันธ์",
    ),
    NewWordsItem(
      emoji: "3️⃣",
      answer: "March",
      reading: "มาร์ช",
      meaningTh: "มีนาคม",
    ),
    NewWordsItem(
      emoji: "4️⃣",
      answer: "April",
      reading: "เอ-พริล",
      meaningTh: "เมษายน",
    ),
  ];

  static const _months2 = [
    NewWordsItem(
      emoji: "5️⃣",
      answer: "May",
      reading: "เมย์",
      meaningTh: "พฤษภาคม",
    ),
    NewWordsItem(
      emoji: "6️⃣",
      answer: "June",
      reading: "จูน",
      meaningTh: "มิถุนายน",
    ),
    NewWordsItem(
      emoji: "7️⃣",
      answer: "July",
      reading: "จู-ลาย",
      meaningTh: "กรกฎาคม",
    ),
    NewWordsItem(
      emoji: "8️⃣",
      answer: "August",
      reading: "ออ-กัสต์",
      meaningTh: "สิงหาคม",
    ),
  ];

  static const _howMuchHowMany = [
    NewWordsItem(
      emoji: "💰",
      answer: "how much",
      reading: "ฮาว มัช",
      meaningTh: "เท่าไร (ราคา ในบริบทซื้อของ)",
    ),
    NewWordsItem(
      emoji: "🔢",
      answer: "how many",
      reading: "ฮาว เมนี่",
      meaningTh: "กี่ (จำนวน)",
    ),
  ];

  static const _months3 = [
    NewWordsItem(
      emoji: "9️⃣",
      answer: "September",
      reading: "เซป-เทม-เบอร์",
      meaningTh: "กันยายน",
    ),
    NewWordsItem(
      emoji: "🔟",
      answer: "October",
      reading: "อ็อก-โท-เบอร์",
      meaningTh: "ตุลาคม",
    ),
    NewWordsItem(
      emoji: "1️⃣1️⃣",
      answer: "November",
      reading: "โน-เวม-เบอร์",
      meaningTh: "พฤศจิกายน",
    ),
    NewWordsItem(
      emoji: "1️⃣2️⃣",
      answer: "December",
      reading: "ดี-เซม-เบอร์",
      meaningTh: "ธันวาคม",
    ),
  ];

  static const _days1 = [
    NewWordsItem(
      emoji: "1️⃣",
      answer: "Monday",
      reading: "มัน-เดย์",
      meaningTh: "วันจันทร์",
    ),
    NewWordsItem(
      emoji: "2️⃣",
      answer: "Tuesday",
      reading: "ทิวส์-เดย์",
      meaningTh: "วันอังคาร",
    ),
    NewWordsItem(
      emoji: "3️⃣",
      answer: "Wednesday",
      reading: "เวนส์-เดย์",
      meaningTh: "วันพุธ",
    ),
    NewWordsItem(
      emoji: "4️⃣",
      answer: "Thursday",
      reading: "เธิร์ส-เดย์",
      meaningTh: "วันพฤหัสบดี",
    ),
  ];

  static const _days2 = [
    NewWordsItem(
      emoji: "5️⃣",
      answer: "Friday",
      reading: "ไฟร-เดย์",
      meaningTh: "วันศุกร์",
    ),
    NewWordsItem(
      emoji: "6️⃣",
      answer: "Saturday",
      reading: "แซท-เทอร์-เดย์",
      meaningTh: "วันเสาร์",
    ),
    NewWordsItem(
      emoji: "7️⃣",
      answer: "Sunday",
      reading: "ซัน-เดย์",
      meaningTh: "วันอาทิตย์",
    ),
  ];

  static const _drinks = [
    NewWordsItem(
      emoji: "💧",
      answer: "water",
      reading: "วอ-เตอร์",
      meaningTh: "น้ำ",
    ),
    NewWordsItem(
      emoji: "🍵",
      answer: "tea",
      reading: "ที",
      meaningTh: "ชา",
    ),
    NewWordsItem(
      emoji: "☕",
      answer: "coffee",
      reading: "คอฟ-ฟี่",
      meaningTh: "กาแฟ",
    ),
  ];

  static const _food = [
    NewWordsItem(
      emoji: "🍚",
      answer: "rice",
      reading: "ไรซ์",
      meaningTh: "ข้าว",
    ),
    NewWordsItem(
      emoji: "🍜",
      answer: "noodles",
      reading: "นู-เดิลส์",
      meaningTh: "ก๋วยเตี๋ยว",
    ),
    NewWordsItem(
      emoji: "🍞",
      answer: "bread",
      reading: "เบรด",
      meaningTh: "ขนมปัง",
    ),
  ];

  static const _actionWords = [
    NewWordsItem(
      emoji: "🏊",
      answer: "swim",
      reading: "สวิม",
      meaningTh: "ว่ายน้ำ",
    ),
    NewWordsItem(
      emoji: "📖",
      answer: "read",
      reading: "รีด",
      meaningTh: "อ่าน",
    ),
    NewWordsItem(
      emoji: "🧑‍🍳",
      answer: "cook",
      reading: "คุก",
      meaningTh: "ทำอาหาร",
    ),
    NewWordsItem(
      emoji: "🪑",
      answer: "sit",
      reading: "ซิต",
      meaningTh: "นั่ง",
    ),
  ];

  static const _moreActions = [
    NewWordsItem(
      emoji: "🎤",
      answer: "sing",
      reading: "ซิง",
      meaningTh: "ร้องเพลง",
    ),
    NewWordsItem(
      emoji: "💃",
      answer: "dance",
      reading: "แดนซ์",
      meaningTh: "เต้น",
    ),
    NewWordsItem(
      emoji: "✏️",
      answer: "draw",
      reading: "ดรอ",
      meaningTh: "วาดรูป",
    ),
  ];

  static const _dailyActions = [
    NewWordsItem(
      emoji: "⏰",
      answer: "wake up",
      reading: "เวค อัพ",
      meaningTh: "ตื่นนอน",
    ),
    NewWordsItem(
      emoji: "🍽️",
      answer: "eat",
      reading: "อีท",
      meaningTh: "กิน",
    ),
    NewWordsItem(
      emoji: "💼",
      answer: "work",
      reading: "เวิร์ก",
      meaningTh: "ทำงาน",
    ),
    NewWordsItem(
      emoji: "😴",
      answer: "sleep",
      reading: "สลีป",
      meaningTh: "นอน",
    ),
  ];

  static const _moreDailyActions = [
    NewWordsItem(
      emoji: "📚",
      answer: "study",
      reading: "สตัด-ดี้",
      meaningTh: "เรียน",
    ),
    NewWordsItem(
      emoji: "🏠",
      answer: "go home",
      reading: "โก โฮม",
      meaningTh: "กลับบ้าน",
    ),
    NewWordsItem(
      emoji: "📺",
      answer: "watch TV",
      reading: "ว็อทช์ ทีวี",
      meaningTh: "ดูทีวี",
    ),
  ];

  static const _actionsHappeningNow = [
    NewWordsItem(
      emoji: "🚶",
      answer: "walk",
      reading: "วอล์ก",
      meaningTh: "เดิน",
    ),
    NewWordsItem(
      emoji: "💬",
      answer: "talk",
      reading: "ทอล์ก",
      meaningTh: "พูด",
    ),
    NewWordsItem(
      emoji: "⏳",
      answer: "wait",
      reading: "เวท",
      meaningTh: "รอ",
    ),
  ];

  static const _questionClues1 = [
    NewWordsItem(
      emoji: "❓",
      answer: "what",
      reading: "ว็อท",
      meaningTh: "อะไร",
    ),
    NewWordsItem(
      emoji: "👤",
      answer: "who",
      reading: "ฮู",
      meaningTh: "ใคร",
    ),
    NewWordsItem(
      emoji: "📍",
      answer: "where",
      reading: "แวร์",
      meaningTh: "ที่ไหน",
    ),
  ];

  static const _questionClues2 = [
    NewWordsItem(
      emoji: "🗓️",
      answer: "when",
      reading: "เวน",
      meaningTh: "เมื่อไร",
    ),
    NewWordsItem(
      emoji: "💰",
      answer: "how much",
      reading: "ฮาว มัช",
      meaningTh: "ราคาเท่าไร",
    ),
    NewWordsItem(
      emoji: "🔢",
      answer: "how many",
      reading: "ฮาว เมนี่",
      meaningTh: "กี่ชิ้น",
    ),
  ];

  static const _aroundTheRoom = [
    NewWordsItem(
      emoji: "🍽️",
      answer: "table",
      reading: "เท-เบิล",
      meaningTh: "โต๊ะ",
    ),
    NewWordsItem(
      emoji: "🪑",
      answer: "chair",
      reading: "แชร์",
      meaningTh: "เก้าอี้",
    ),
    NewWordsItem(
      emoji: "🪟",
      answer: "window",
      reading: "วิน-โดว์",
      meaningTh: "หน้าต่าง",
    ),
  ];

  static const _placesAndFixtures = [
    NewWordsItem(
      emoji: "🚪",
      answer: "door",
      reading: "ดอร์",
      meaningTh: "ประตู",
    ),
    NewWordsItem(
      emoji: "🛏️",
      answer: "bed",
      reading: "เบด",
      meaningTh: "เตียง",
    ),
    NewWordsItem(
      emoji: "🚻",
      answer: "bathroom",
      reading: "บาธ-รูม",
      meaningTh: "ห้องน้ำ",
    ),
  ];

  static const _places1 = [
    NewWordsItem(
      emoji: "🏫",
      answer: "school",
      reading: "สคูล",
      meaningTh: "โรงเรียน",
    ),
    NewWordsItem(
      emoji: "☕",
      answer: "café",
      reading: "คา-เฟ่",
      meaningTh: "คาเฟ่",
    ),
    NewWordsItem(
      emoji: "🏪",
      answer: "shop",
      reading: "ช็อป",
      meaningTh: "ร้านค้า",
    ),
  ];

  static const _places2 = [
    NewWordsItem(
      emoji: "🚉",
      answer: "station",
      reading: "สเต-ชั่น",
      meaningTh: "สถานี",
    ),
    NewWordsItem(
      emoji: "🏥",
      answer: "hospital",
      reading: "ฮอส-พิ-ทัล",
      meaningTh: "โรงพยาบาล",
    ),
    NewWordsItem(
      emoji: "🛍️",
      answer: "market",
      reading: "มาร์-เก็ต",
      meaningTh: "ตลาด",
    ),
  ];

  static const _transport = [
    NewWordsItem(
      emoji: "🚌",
      answer: "bus",
      reading: "บัส",
      meaningTh: "รถเมล์",
    ),
    NewWordsItem(
      emoji: "🚆",
      answer: "train",
      reading: "เทรน",
      meaningTh: "รถไฟ",
    ),
    NewWordsItem(
      emoji: "🚕",
      answer: "taxi",
      reading: "แท็ก-ซี่",
      meaningTh: "แท็กซี่",
    ),
  ];

  static const _moreWaysToGo = [
    NewWordsItem(
      emoji: "🚗",
      answer: "car",
      reading: "คาร์",
      meaningTh: "รถยนต์",
    ),
    NewWordsItem(
      emoji: "🚶",
      answer: "walk",
      reading: "วอล์ก",
      meaningTh: "เดิน",
    ),
    NewWordsItem(
      emoji: "🚲",
      answer: "bike",
      reading: "ไบก์",
      meaningTh: "จักรยาน",
    ),
  ];
}
