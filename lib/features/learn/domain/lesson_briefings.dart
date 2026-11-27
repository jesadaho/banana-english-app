import '../../../core/constants/app_constants.dart';
import 'basics_lessons.dart';
import 'everyday_english_course.dart';
import 'everyday_english_lessons.dart';
import 'foundation_path.dart';
import 'pronunciation_lessons.dart';

class LessonBriefing {
  const LessonBriefing({
    required this.lessonId,
    required this.iconAsset,
    required this.emoji,
    required this.goalEn,
    required this.goalTh,
    required this.outcomeEn,
    required this.outcomeTh,
    required this.estimatedMinutesMin,
    required this.estimatedMinutesMax,
    required this.targetPhrases,
  });

  final String lessonId;
  final String iconAsset;
  final String emoji;
  final String goalEn;
  final String goalTh;
  final String outcomeEn;
  final String outcomeTh;
  final int estimatedMinutesMin;
  final int estimatedMinutesMax;
  final List<String> targetPhrases;

  String goalFor({required bool english}) => english ? goalEn : goalTh;

  String outcomeFor({required bool english}) => english ? outcomeEn : outcomeTh;
}

abstract final class LessonBriefings {
  static const lessonCoverAsset = 'assets/images/learn/greetings_cover.webp';
  static const everydayEnglishCoverAsset =
      'assets/images/learn/everyday_english_banner.webp';

  static const pronunciationCoverAsset =
      'assets/images/learn/pronunciation_cover.webp';

  static const a2LessonCoverAsset =
      'assets/images/learn/a2_lesson_cover.webp';

  static bool isPronunciationLessonId(String lessonId) =>
      PronunciationLessons.byId(lessonId) != null ||
      lessonId.startsWith('pron_') ||
      lessonId.startsWith('fnd_v6_pron_') ||
      lessonId.startsWith('fnd_v7_pron_') ||
      (lessonId.startsWith('a2_') &&
          activeLearnPathFor(lessonId)?.nodeByContentId(lessonId)?.type ==
              FoundationNodeType.pronunciation);

  /// Cover / session-intro banner for a lesson.
  static String coverAssetFor(String lessonId) {
    if (isPronunciationLessonId(lessonId)) return pronunciationCoverAsset;
    if (lessonId.startsWith('ee_')) return everydayEnglishCoverAsset;
    if (lessonId.startsWith('a2_')) return a2LessonCoverAsset;
    return lessonCoverAsset;
  }

  /// Chat scene hero background (Teacher B). Falls back to classroom default.
  static const _sceneHeroBgAssets = <String, String>{
    'ee_about_me_people':
        'assets/images/learn/lessons/ee_about_me_people_hero_bg.webp',
    'ee_around_town_convenience':
        'assets/images/learn/lessons/ee_around_town_convenience_hero_bg.webp',
  };

  static String? sceneHeroBgAssetFor(String lessonId) {
    final perLesson = _sceneHeroBgAssets[lessonId];
    if (perLesson != null) return perLesson;
    if (lessonId.startsWith('a2_') && !isPronunciationLessonId(lessonId)) {
      return a2LessonChatBgAsset;
    }
    return EverydayEnglishCourse.chapterSceneHeroBgAssetForLesson(lessonId);
  }

  static const a2LessonChatBgAsset =
      'assets/images/learn/a2_lesson_chat_bg.webp';

  /// Lesson intro cover — Adventure A2 lessons share the Minnie classroom cover.
  static String introBannerAssetFor(
    String lessonId, {
    bool pronunciationStyle = false,
  }) {
    if (pronunciationStyle || isPronunciationLessonId(lessonId)) {
      return pronunciationCoverAsset;
    }
    if (lessonId.startsWith('a2_')) return a2LessonCoverAsset;
    if (EverydayEnglishCourse.chapterForLesson(lessonId) != null) {
      return sceneHeroBgAssetFor(lessonId) ??
          AppConstants.lessonClassroomBgAsset;
    }
    return coverAssetFor(lessonId);
  }

  static const greetings = LessonBriefing(
    lessonId: 'greetings',
    iconAsset: 'assets/images/learn/lessons/greetings.webp',
    emoji: '👋',
    goalEn: 'Learn how to greet people confidently.',
    goalTh: 'เรียนรู้การทักทายอย่างมั่นใจ',
    outcomeEn: 'You will be able to greet people at different times of day.',
    outcomeTh: 'คุณจะสามารถทักทายได้ตามช่วงเวลาต่างๆ ของวัน',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 7,
    targetPhrases: [
      'Hello',
      'Hi',
      'Good morning',
      'Good afternoon',
      'Good evening',
    ],
  );

  static const introductions = LessonBriefing(
    lessonId: 'introductions',
    iconAsset: 'assets/images/learn/lessons/introductions.webp',
    emoji: '🙋',
    goalEn: 'Introduce yourself confidently in English.',
    goalTh: 'แนะนำตัวเองเป็นภาษาอังกฤษได้อย่างมั่นใจ',
    outcomeEn:
        'You will be able to introduce your name, greet someone new, and say where you are from, where you live, and what you do.',
    outcomeTh:
        'คุณจะสามารถแนะนำชื่อ ทักทายคนใหม่ และบอกว่ามาจากไหน อยู่ที่ไหน และทำอะไร',
    estimatedMinutesMin: 3,
    estimatedMinutesMax: 4,
    targetPhrases: [
      'My name is...',
      "I'm...",
      'Nice to meet you.',
      'Nice to meet you too.',
      "I'm from...",
      'I live in...',
      'I work as...',
      "I'm a...",
    ],
  );

  static const meetPeople = LessonBriefing(
    lessonId: 'meet_people',
    iconAsset: 'assets/images/learn/lessons/meet_people.webp',
    emoji: '👤',
    goalEn:
        'Talk about yourself and the person you are speaking with using I am... and You are...',
    goalTh: 'พูดเกี่ยวกับตัวเองและคู่สนทนาด้วย I am... และ You are... ได้',
    outcomeEn:
        'You will be able to say sentences like I am Ben, I am a student, and You are my friend.',
    outcomeTh:
        'คุณจะสามารถพูดประโยคอย่าง I am Ben, I am a student และ You are my friend ได้',
    estimatedMinutesMin: 3,
    estimatedMinutesMax: 5,
    targetPhrases: [
      'I am...',
      'You are...',
      'I am Ben.',
      'I am a student.',
      'You are my friend.',
    ],
  );

  static const talkAboutGroups = LessonBriefing(
    lessonId: 'talk_about_groups',
    iconAsset: 'assets/images/learn/lessons/talk_about_groups.webp',
    emoji: '👥',
    goalEn:
        'Talk about other people and things using He is..., She is..., and It is...',
    goalTh: 'พูดถึงคนอื่นและสิ่งของด้วย He is..., She is..., และ It is... ได้',
    outcomeEn:
        'You will be able to say sentences like He is my father, She is my sister, and It is my bag.',
    outcomeTh:
        'คุณจะสามารถพูดประโยคอย่าง He is my father, She is my sister และ It is my bag ได้',
    estimatedMinutesMin: 3,
    estimatedMinutesMax: 5,
    targetPhrases: [
      'He is...',
      'She is...',
      'It is...',
      'He is my father.',
      'She is my sister.',
      'It is my bag.',
    ],
  );

  static const likesDislikes = LessonBriefing(
    lessonId: 'likes_dislikes',
    iconAsset: 'assets/images/learn/lessons/likes_dislikes.webp',
    emoji: '❤️',
    goalEn: 'Say what you like and what you do not like.',
    goalTh: 'บอกสิ่งที่ชอบและไม่ชอบได้',
    outcomeEn:
        'You will be able to say sentences like I like coffee and I don\'t like tea.',
    outcomeTh:
        'คุณจะสามารถพูดประโยคอย่าง I like coffee และ I don\'t like tea ได้',
    estimatedMinutesMin: 3,
    estimatedMinutesMax: 5,
    targetPhrases: [
      'I like...',
      "I don't like...",
      'I like coffee.',
      'I like pizza.',
      "I don't like tea.",
    ],
  );

  static const wantsNeeds = LessonBriefing(
    lessonId: 'wants_needs',
    iconAsset: 'assets/images/learn/lessons/wants_needs.webp',
    emoji: '🎯',
    goalEn: 'Say what you want, what you need, and what you have.',
    goalTh: 'บอกสิ่งที่อยากได้ สิ่งที่จำเป็น และสิ่งที่มีได้',
    outcomeEn:
        'You will be able to say sentences like I want water, I need help, and I have a dog.',
    outcomeTh:
        'คุณจะสามารถพูดประโยคอย่าง I want water, I need help และ I have a dog ได้',
    estimatedMinutesMin: 3,
    estimatedMinutesMax: 5,
    targetPhrases: [
      'I want...',
      'I need...',
      'I have...',
      'I want water.',
      'I want coffee.',
      'I need help.',
      'I need a taxi.',
      'I have a dog.',
      'I have a car.',
    ],
  );

  static const canCant = LessonBriefing(
    lessonId: 'can_cant',
    iconAsset: 'assets/images/learn/lessons/can_cant.webp',
    emoji: '💪',
    goalEn: 'Talk about what you can and cannot do.',
    goalTh: 'พูดถึงความสามารถได้',
    outcomeEn:
        'You will be able to say sentences like I can swim and I can\'t drive.',
    outcomeTh: 'คุณจะสามารถพูดประโยคอย่าง I can swim และ I can\'t drive ได้',
    estimatedMinutesMin: 3,
    estimatedMinutesMax: 5,
    targetPhrases: [
      'I can...',
      "I can't...",
      'I can swim.',
      'I can cook.',
      "I can't drive.",
    ],
  );

  static const askingForHelp = LessonBriefing(
    lessonId: 'asking_for_help',
    iconAsset: 'assets/images/learn/lessons/asking_for_help.webp',
    emoji: '🆘',
    goalEn:
        'Survive fast English with three rescue phrases: I don’t understand, Can you speak more slowly?, and What does that mean?',
    goalTh:
        'เอาตัวรอดเมื่อฝรั่งพูดเร็ว ด้วย 3 ประโยค: I don’t understand / Can you speak more slowly? / What does that mean?',
    outcomeEn:
        'You will be able to ask for help when you don’t understand, need slower speech, or want a word’s meaning.',
    outcomeTh:
        'คุณจะสามารถขอความช่วยเหลือเมื่อฟังไม่ทัน ขอให้พูดช้าลง หรือถามความหมายได้',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 5,
    targetPhrases: [
      "I don't understand.",
      'Can you speak more slowly?',
      'What does that mean?',
    ],
  );

  static const numbers = LessonBriefing(
    lessonId: 'numbers',
    iconAsset: 'assets/images/learn/lessons/numbers.webp',
    emoji: '🔢',
    goalEn: 'Recognize, read, and say numbers 0–20 confidently.',
    goalTh: 'ฟัง อ่าน และพูดตัวเลข 0–20 ได้อย่างมั่นใจ',
    outcomeEn:
        'You will be able to understand and say basic numbers from 0 to 20.',
    outcomeTh: 'คุณจะสามารถฟัง เข้าใจ และพูดตัวเลขพื้นฐานตั้งแต่ 0 ถึง 20 ได้',
    estimatedMinutesMin: 3,
    estimatedMinutesMax: 4,
    targetPhrases: [
      'zero',
      'one',
      'two',
      'three',
      'four',
      'five',
      'six',
      'seven',
      'eight',
      'nine',
      'ten',
      'eleven',
      'twelve',
      'thirteen',
      'fourteen',
      'fifteen',
      'sixteen',
      'seventeen',
      'eighteen',
      'nineteen',
      'twenty',
    ],
  );

  static const everydayNumbers = LessonBriefing(
    lessonId: 'everyday_numbers',
    iconAsset: 'assets/images/learn/lessons/numbers.webp',
    emoji: '💯',
    goalEn: 'Read numbers 20–100 and understand the tens + ones pattern.',
    goalTh: 'อ่านตัวเลข 20–100 และเข้าใจรูปแบบหลักสิบ+หลักหน่วย',
    outcomeEn:
        'You will be able to read numbers 20–100 and understand how tens and ones combine.',
    outcomeTh:
        'คุณจะสามารถอ่านตัวเลข 20–100 และเข้าใจการรวมหลักสิบกับหลักหน่วยได้',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 5,
    targetPhrases: [
      'twenty',
      'thirty',
      'forty',
      'fifty',
      'sixty',
      'seventy',
      'eighty',
      'ninety',
      'one hundred',
      'thirty-five',
      'forty-two',
      'fifty-five',
      'sixty-three',
      'seventy-eight',
    ],
  );

  static const tellingTime = LessonBriefing(
    lessonId: 'telling_time',
    iconAsset: 'assets/images/learn/lessons/telling_time.webp',
    emoji: '🕒',
    goalEn:
        'Say digital times, use o\'clock, a.m./p.m., and understand noon and midnight.',
    goalTh:
        'พูดเวลาแบบดิจิทัล ใช้ o\'clock, a.m./p.m. และเข้าใจ noon กับ midnight',
    outcomeEn:
        'You will be able to say times like 7:30 a.m., use o\'clock, and know noon and midnight.',
    outcomeTh:
        'คุณจะสามารถพูดเวลาแบบดิจิทัล ใช้ o\'clock, a.m./p.m. และเข้าใจ noon กับ midnight ได้',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 5,
    targetPhrases: [
      "o'clock",
      "a.m.",
      "p.m.",
      'noon',
      'midnight',
      "It's six o'clock",
      "It's seven thirty",
      "It's nine fifteen",
      "It's ten forty-five",
      "It's seven a.m.",
      "It's nine p.m.",
    ],
  );

  static const daysOfWeek = LessonBriefing(
    lessonId: 'days_of_week',
    iconAsset: 'assets/images/learn/lessons/dates_days.webp',
    emoji: '📅',
    goalEn:
        'Say the days of the week, use today / tomorrow / yesterday, and answer simple day questions.',
    goalTh:
        'พูดวันในสัปดาห์ ใช้ today / tomorrow / yesterday และตอบคำถามเกี่ยวกับวันได้',
    outcomeEn:
        'You will be able to name all seven days and use today, tomorrow, and yesterday.',
    outcomeTh:
        'คุณจะสามารถพูดวันในสัปดาห์ครบ 7 วัน และใช้ today, tomorrow, yesterday ได้',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 5,
    targetPhrases: [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
      'today',
      'tomorrow',
      'yesterday',
      'Today is Monday',
    ],
  );

  static const datesMonths = LessonBriefing(
    lessonId: 'dates_days',
    iconAsset: 'assets/images/learn/lessons/dates_days.webp',
    emoji: '📅',
    goalEn:
        'Say all 12 months, say simple dates, and understand the Month + Date pattern.',
    goalTh:
        'พูดชื่อเดือนทั้ง 12 เดือน พูดวันที่แบบง่าย และเข้าใจรูปแบบ Month + Date',
    outcomeEn:
        'You will be able to name all 12 months and say dates like July 15th.',
    outcomeTh:
        'คุณจะสามารถพูดชื่อเดือนครบ 12 เดือน และพูดวันที่แบบ July 15th ได้',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 5,
    targetPhrases: [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
      'July 15th',
      'December 25th',
    ],
  );

  static const politeExpressions = LessonBriefing(
    lessonId: 'polite_expressions',
    iconAsset: 'assets/images/learn/lessons/polite_expressions.webp',
    emoji: '🙏',
    goalEn:
        'Use basic polite words and choose please, thank you, you\'re welcome, excuse me, and sorry for the right situations.',
    goalTh:
        'ใช้คำสุภาพพื้นฐาน และเลือก please, thank you, you\'re welcome, excuse me, sorry ได้ถูกสถานการณ์',
    outcomeEn:
        'You will be able to say simple polite phrases in everyday situations.',
    outcomeTh: 'คุณจะสามารถพูดประโยคสุภาพง่ายๆ ในชีวิตประจำวันได้',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 5,
    targetPhrases: [
      'please',
      'thank you',
      "you're welcome",
      'excuse me',
      'sorry',
      'Thank you very much',
      "You're welcome",
      "I'm sorry",
    ],
  );

  static const yesNoMaybe = LessonBriefing(
    lessonId: 'yes_no_maybe',
    iconAsset: 'assets/images/learn/lessons/yes_no_maybe.webp',
    emoji: '✅',
    goalEn:
        'Answer simple questions with Yes, No, and Maybe, including natural short answers.',
    goalTh:
        'ตอบคำถามง่ายๆ ด้วย Yes, No, Maybe และคำตอบสั้นๆ อย่าง Yes, I do. / No, I don\'t.',
    outcomeEn:
        'You will be able to answer basic questions confidently with Yes, No, Maybe, and short answers.',
    outcomeTh: 'คุณจะสามารถตอบคำถามพื้นฐานในบทสนทนาได้อย่างมั่นใจ',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 5,
    targetPhrases: [
      'Yes',
      'No',
      'Maybe',
      'Yes, I do.',
      "No, I don't.",
      'Maybe.',
    ],
  );

  static const askingQuestions = LessonBriefing(
    lessonId: 'asking_questions',
    iconAsset: 'assets/images/learn/lessons/asking_questions.webp',
    emoji: '❓',
    goalEn:
        'Ask basic everyday questions using What, Where, When, Who, and How.',
    goalTh: 'ถามคำถามพื้นฐานด้วย What, Where, When, Who และ How ได้อย่างมั่นใจ',
    outcomeEn:
        'You will be able to ask simple questions about things, places, times, people, and how.',
    outcomeTh:
        'คุณจะสามารถถามข้อมูลง่ายๆ เกี่ยวกับสิ่งของ สถานที่ เวลา คน และวิธีการได้',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 5,
    targetPhrases: [
      'What is this?',
      'Where is the bathroom?',
      'When is the meeting?',
      'Who is that?',
      'How are you?',
      'How much is it?',
    ],
  );

  static const moneyPrices = LessonBriefing(
    lessonId: 'money_prices',
    iconAsset: 'assets/images/learn/lessons/money_prices.webp',
    emoji: '💰',
    goalEn: r'Ask and say prices, and understand the basic money symbol ($).',
    goalTh: r'ถามราคา บอกราคา และเข้าใจสัญลักษณ์เงินพื้นฐาน ($) ได้',
    outcomeEn:
        'You will be able to ask "How much is it?" and say prices like "It\'s five dollars."',
    outcomeTh: 'คุณจะสามารถถามราคา บอกราคา และใช้คำว่า cheap/expensive ได้',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 5,
    targetPhrases: [
      'How much is it?',
      "It's five dollars.",
      "It's ten dollars.",
      'cheap',
      'expensive',
      "It's cheap.",
      "It's expensive.",
    ],
  );

  static const weather = LessonBriefing(
    lessonId: 'weather',
    iconAsset: 'assets/images/learn/lessons/weather.webp',
    emoji: '🌤',
    goalEn: 'Talk about basic weather in everyday English.',
    goalTh: 'พูดถึงสภาพอากาศพื้นฐานได้',
    outcomeEn:
        'You will be able to say sentences like It\'s sunny, It\'s raining, and It\'s hot.',
    outcomeTh:
        'คุณจะสามารถพูดประโยคอย่าง It\'s sunny, It\'s raining และ It\'s hot ได้',
    estimatedMinutesMin: 3,
    estimatedMinutesMax: 5,
    targetPhrases: [
      "It's sunny.",
      "It's raining.",
      "It's cloudy.",
      "It's hot.",
      "It's cold.",
      'How is the weather?',
    ],
  );

  static const directions = LessonBriefing(
    lessonId: 'directions',
    iconAsset: 'assets/images/learn/lessons/directions.webp',
    emoji: '🪧',
    goalEn: 'Ask for and give simple directions.',
    goalTh: 'ถามและบอกทางแบบง่ายได้',
    outcomeEn:
        'You will be able to say sentences like Go straight, Turn left, and Where is the station?',
    outcomeTh:
        'คุณจะสามารถพูดประโยคอย่าง Go straight, Turn left และ Where is the station? ได้',
    estimatedMinutesMin: 3,
    estimatedMinutesMax: 5,
    targetPhrases: [
      'Go straight.',
      'Turn left.',
      'Turn right.',
      'Where is the station?',
      "It's over there.",
    ],
  );

  static const shoppingBasics = LessonBriefing(
    lessonId: 'shopping_basics',
    iconAsset: 'assets/images/learn/lessons/shopping_basics.webp',
    emoji: '🛒',
    goalEn: 'Use simple English while shopping.',
    goalTh: 'ใช้ภาษาอังกฤษง่ายๆ ตอนซื้อของได้',
    outcomeEn:
        'You will be able to say sentences like I\'m just looking, Can I try this on?, and I\'ll take it.',
    outcomeTh:
        'คุณจะสามารถพูดประโยคอย่าง I\'m just looking, Can I try this on? และ I\'ll take it ได้',
    estimatedMinutesMin: 3,
    estimatedMinutesMax: 5,
    targetPhrases: [
      "I'm just looking.",
      'Can I try this on?',
      'Do you have this in medium?',
      "I'll take it.",
      'How much is this?',
    ],
  );

  // Foundation Path V2 lessons (IDs must match API /learn-path nodes).
  static const fndSayItAgain = LessonBriefing(
    lessonId: 'fnd_v2_say_it_again',
    iconAsset: 'assets/images/learn/lessons/asking_for_help.webp',
    emoji: '🔁',
    goalEn: 'Ask someone to repeat and ask how to say something in English.',
    goalTh: 'ขอให้พูดอีกครั้ง และถามว่าพูดว่าอะไรเป็นภาษาอังกฤษ',
    outcomeEn:
        'You will be able to say Can you say that again? and How do you say this in English?',
    outcomeTh:
        'คุณจะสามารถพูด Can you say that again? และ How do you say this in English? ได้',
    estimatedMinutesMin: 3,
    estimatedMinutesMax: 4,
    targetPhrases: [
      'Can you say that again?',
      'How do you say this in English?',
    ],
  );

  static const fndHowDoYouFeel = LessonBriefing(
    lessonId: 'fnd_v2_how_do_you_feel',
    iconAsset: 'assets/images/learn/lessons/everyday_sentences.webp',
    emoji: '😊',
    goalEn: "Ask and say basic feelings with How do you feel? / I'm...",
    goalTh: "ถามและบอกความรู้สึกพื้นฐานด้วย How do you feel? / I'm...",
    outcomeEn:
        "You will be able to ask How do you feel? and say I'm happy / tired / hungry.",
    outcomeTh:
        "คุณจะสามารถถาม How do you feel? และพูด I'm happy / tired / hungry ได้",
    estimatedMinutesMin: 3,
    estimatedMinutesMax: 5,
    targetPhrases: [
      "I'm happy.",
      "I'm sad.",
      "I'm tired.",
      "I'm hungry.",
      "I'm thirsty.",
      'How do you feel?',
    ],
  );

  static const fndWeThey = LessonBriefing(
    lessonId: 'fnd_v2_we_they',
    iconAsset: 'assets/images/learn/lessons/talk_about_groups.webp',
    emoji: '👥',
    goalEn: "Use We're... for your group and They're... for other people.",
    goalTh: "ใช้ We're... กับกลุ่มของเรา และ They're... กับคนกลุ่มอื่น",
    outcomeEn: "You will be able to say We're friends. and They're students.",
    outcomeTh: "คุณจะสามารถพูด We're friends. และ They're students. ได้",
    estimatedMinutesMin: 3,
    estimatedMinutesMax: 5,
    targetPhrases: [
      "We're friends.",
      "We're students.",
      "They're my friends.",
      "They're students.",
      "They're happy.",
    ],
  );

  static const fndNumbers1120 = LessonBriefing(
    lessonId: 'fnd_v2_numbers_11_20',
    iconAsset: 'assets/images/learn/lessons/numbers.webp',
    emoji: '🔢',
    goalEn: 'Recognize, read, and say numbers 11–20 confidently.',
    goalTh: 'ฟัง อ่าน และพูดตัวเลข 11–20 ได้อย่างมั่นใจ',
    outcomeEn: 'You will be able to say numbers from eleven to twenty.',
    outcomeTh: 'คุณจะสามารถพูดตัวเลขจาก eleven ถึง twenty ได้',
    estimatedMinutesMin: 3,
    estimatedMinutesMax: 4,
    targetPhrases: [
      'eleven',
      'twelve',
      'thirteen',
      'fourteen',
      'fifteen',
      'sixteen',
      'seventeen',
      'eighteen',
      'nineteen',
      'twenty',
    ],
  );

  static const fndBasicColors = LessonBriefing(
    lessonId: 'fnd_v2_basic_colors',
    iconAsset: 'assets/images/learn/lessons/likes_dislikes.webp',
    emoji: '🎨',
    goalEn: 'Name five basic colors and say which color you like.',
    goalTh: 'เรียกชื่อสีพื้นฐาน 5 สี และบอกสีที่ชอบ',
    outcomeEn: 'You will be able to name colors and say I like blue.',
    outcomeTh: 'คุณจะสามารถเรียกชื่อสี และพูด I like blue. ได้',
    estimatedMinutesMin: 3,
    estimatedMinutesMax: 5,
    targetPhrases: [
      'red',
      'blue',
      'yellow',
      'green',
      'black',
      'I like blue.',
    ],
  );

  static const fndShopThings = LessonBriefing(
    lessonId: 'fnd_v2_shop_things',
    iconAsset: 'assets/images/learn/lessons/shopping_basics.webp',
    emoji: '🛍️',
    goalEn: 'Name five things at a shop and say what you want.',
    goalTh: 'เรียกชื่อของในร้าน 5 อย่าง และบอกสิ่งที่อยากได้',
    outcomeEn: 'You will be able to name shop items and say I want a bag.',
    outcomeTh: 'คุณจะสามารถเรียกชื่อของในร้าน และพูด I want a bag. ได้',
    estimatedMinutesMin: 3,
    estimatedMinutesMax: 5,
    targetPhrases: [
      'bag',
      'shirt',
      'book',
      'shoes',
      'hat',
      'I want a bag.',
    ],
  );

  static const fndBuyingSomething = LessonBriefing(
    lessonId: 'fnd_v2_buying_something',
    iconAsset: 'assets/images/learn/lessons/shopping_basics.webp',
    emoji: '💳',
    goalEn: 'Say what you want and close a simple purchase in English.',
    goalTh: 'บอกสิ่งที่ต้องการและปิดการซื้อง่ายๆ เป็นภาษาอังกฤษ',
    outcomeEn: "You will be able to say I want this. and I'll take it.",
    outcomeTh: "คุณจะสามารถพูด I want this. และ I'll take it. ได้",
    estimatedMinutesMin: 3,
    estimatedMinutesMax: 5,
    targetPhrases: [
      'I want this.',
      'I want water.',
      'I want the blue bag.',
      "I'll take it.",
      "That's too expensive.",
    ],
  );

  static const fndDailyActions = LessonBriefing(
    lessonId: 'fnd_v2_daily_actions',
    iconAsset: 'assets/images/learn/lessons/daily_routine.webp',
    emoji: '☀️',
    goalEn: 'Say five common daily actions in simple sentences.',
    goalTh: 'พูดกิจวัตรประจำวัน 5 อย่างด้วยประโยคง่ายๆ',
    outcomeEn:
        'You will be able to say I wake up. / I eat. / I study. / I work. / I sleep.',
    outcomeTh:
        'คุณจะสามารถพูด I wake up. / I eat. / I study. / I work. / I sleep. ได้',
    estimatedMinutesMin: 3,
    estimatedMinutesMax: 5,
    targetPhrases: [
      'I wake up.',
      'I eat.',
      'I study.',
      'I work.',
      'I sleep.',
    ],
  );

  static const fndPlacesDirections = LessonBriefing(
    lessonId: 'fnd_v2_places_directions',
    iconAsset: 'assets/images/learn/lessons/directions.webp',
    emoji: '📍',
    goalEn:
        'Name useful places and transport, then ask for and give a simple direction.',
    goalTh: 'เรียกชื่อสถานที่และการเดินทาง พร้อมถามและบอกทางง่ายๆ',
    outcomeEn:
        'You will be able to ask Where is the bathroom? and say Go straight.',
    outcomeTh: 'คุณจะสามารถถาม Where is the bathroom? และพูด Go straight. ได้',
    estimatedMinutesMin: 3,
    estimatedMinutesMax: 5,
    targetPhrases: [
      'bathroom',
      'Where is the bathroom?',
      'Where is the hotel?',
      'taxi',
      'Go straight.',
      'Where is the station?',
    ],
  );

  static const fndGoodbyeClosing = LessonBriefing(
    lessonId: 'fnd_v2_goodbye_closing',
    iconAsset: 'assets/images/learn/lessons/greetings.webp',
    emoji: '👋',
    goalEn: 'Close a conversation with several friendly goodbye phrases.',
    goalTh: 'จบบทสนทนาด้วยคำกล่าวลาที่เป็นมิตรหลายแบบ',
    outcomeEn:
        'You will be able to say Goodbye, See you later, and Have a nice day.',
    outcomeTh: 'คุณจะสามารถพูด Goodbye, See you later และ Have a nice day ได้',
    estimatedMinutesMin: 3,
    estimatedMinutesMax: 4,
    targetPhrases: [
      'Goodbye.',
      'See you later.',
      'Nice talking to you.',
      'Have a nice day.',
    ],
  );

  static const family = LessonBriefing(
    lessonId: 'ee_about_me_family',
    iconAsset: 'assets/images/learn/lessons/family.webp',
    emoji: '👨‍👩‍👧',
    goalEn:
        'Introduce your family, talk about siblings, and say simple sentences about your family.',
    goalTh:
        'แนะนำครอบครัว พูดถึงพี่น้อง และพูดประโยคง่ายๆ เกี่ยวกับครอบครัวได้',
    outcomeEn:
        'You will be able to say sentences like This is my father and I have one brother.',
    outcomeTh:
        'คุณจะสามารถพูดประโยคอย่าง This is my father และ I have one brother ได้',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 5,
    targetPhrases: [
      'family',
      'father',
      'mother',
      'brother',
      'sister',
      'This is my...',
      'I have...',
      'This is my father.',
      'This is my sister.',
      'I have one brother.',
      'I have two sisters.',
    ],
  );

  static const home = LessonBriefing(
    lessonId: 'ee_about_me_home',
    iconAsset: 'assets/images/learn/lessons/home.webp',
    emoji: '🏠',
    goalEn:
        'Say where you live, who you live with, and your favorite place at home.',
    goalTh: 'บอกที่พัก คนที่อาศัยด้วย และมุมโปรดในบ้านได้',
    outcomeEn:
        'You will say I live in an apartment, I live with my family, and I like to relax in the living room.',
    outcomeTh:
        'คุณจะพูด I live in an apartment, I live with my family และ I like to relax in the living room ได้',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 5,
    targetPhrases: [
      'I live in an apartment.',
      'I live in a house.',
      'I live with my family.',
      'I live with friends.',
      'I live alone.',
      'I like to relax in the living room.',
    ],
  );

  static const workSchool = LessonBriefing(
    lessonId: 'ee_about_me_work_school',
    iconAsset: 'assets/images/learn/lessons/work_school.webp',
    emoji: '💼',
    goalEn:
        'Say whether you work or study, where, how it feels, and link with but.',
    goalTh:
        'บอกว่าทำงานหรือเรียน ที่ไหน บรรยากาศเป็นอย่างไร และเชื่อมด้วย but ได้',
    outcomeEn:
        'You will say I work, I work at an office, My work is busy, and My work is busy, but I enjoy it.',
    outcomeTh:
        'คุณจะพูด I work, I work at an office, My work is busy และ My work is busy, but I enjoy it ได้',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 5,
    targetPhrases: [
      'I work.',
      'I study.',
      'I work at an office.',
      'I study at school.',
      'My work is busy.',
      'School is fun.',
      'My work is busy, but I enjoy it.',
    ],
  );

  static const hobbies = LessonBriefing(
    lessonId: 'ee_about_me_hobbies',
    iconAsset: 'assets/images/learn/lessons/hobbies.webp',
    emoji: '🎨',
    goalEn:
        'Say a hobby, how often you do it, and what you usually do on weekends.',
    goalTh: 'บอกงานอดิเรก ความถี่ และสิ่งที่มักทำวันเสาร์–อาทิตย์ได้',
    outcomeEn:
        'You will say I watch movies, I often watch movies, On weekends, I usually exercise, and frequency words usually / sometimes.',
    outcomeTh:
        'คุณจะพูด I watch movies, I often watch movies, On weekends, I usually exercise และคำความถี่ usually / sometimes ได้',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 5,
    targetPhrases: [
      'I watch movies.',
      'I listen to music.',
      'I exercise.',
      'I often watch movies.',
      'I usually listen to music.',
      'On weekends, I usually exercise.',
      'usually',
      'sometimes',
    ],
  );

  static const pets = LessonBriefing(
    lessonId: 'ee_about_me_pets',
    iconAsset: 'assets/images/learn/lessons/pets.webp',
    emoji: '🐱',
    goalEn:
        'Say what pet you have, describe it with My, compliment with Your, and say two sentences together.',
    goalTh: 'บอกสัตว์เลี้ยง บรรยายด้วย My ชมด้วย Your และพูดสองประโยคติดกันได้',
    outcomeEn:
        'You will say I have a dog, My dog is very friendly, Your cat is very cute, and I have a dog. My dog is very friendly.',
    outcomeTh:
        'คุณจะพูด I have a dog, My dog is very friendly, Your cat is very cute และ I have a dog. My dog is very friendly ได้',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 5,
    targetPhrases: [
      'I have a cat.',
      'I have a dog.',
      'My cat is very cute.',
      'My dog is very friendly.',
      'Your dog is very friendly.',
      'Your cat is very cute.',
      'I have a dog. My dog is very friendly.',
      'my',
      'your',
    ],
  );

  static const food = LessonBriefing(
    lessonId: 'ee_about_me_food',
    iconAsset: 'assets/images/learn/lessons/food.webp',
    emoji: '🍔',
    goalEn:
        'Say a favorite food, describe it, pair a drink, and recall with Emoji Quiz.',
    goalTh:
        'บอกอาหารโปรด อธิบายรสชาติ คู่เครื่องดื่ม และทบทวนด้วย Emoji Quiz ได้',
    outcomeEn:
        'You will say I like pizza, Pizza is delicious, I drink iced tea with pizza, and pass a short Emoji Quiz.',
    outcomeTh:
        'คุณจะพูด I like pizza, Pizza is delicious, I drink iced tea with pizza และผ่าน Emoji Quiz สั้นๆ ได้',
    estimatedMinutesMin: 3,
    estimatedMinutesMax: 5,
    targetPhrases: [
      'I like pizza.',
      'I like sushi.',
      'I like somtam.',
      'Pizza is delicious.',
      'Sushi is fresh.',
      'Somtam is spicy.',
      'I drink iced tea with pizza.',
    ],
  );

  static const dailyRoutine = LessonBriefing(
    lessonId: 'ee_about_me_daily_routine',
    iconAsset: 'assets/images/learn/lessons/daily_routine.webp',
    emoji: '⏰',
    goalEn: 'Say your wake/sleep times and one everyday activity.',
    goalTh: 'บอกเวลาตื่น นอน และกิจกรรมที่ทำทุกวันได้',
    outcomeEn:
        'You will say I wake up at 7 AM, I go to sleep at 11 o\'clock, and I drink coffee every day — then combine them.',
    outcomeTh:
        'คุณจะพูด I wake up at 7 AM, I go to sleep at 11 o\'clock และ I drink coffee every day แล้วรวมประโยคได้',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 5,
    targetPhrases: [
      "I'm ready",
      'wake up',
      "I wake up at 7 o'clock.",
      "I go to sleep at 11 o'clock.",
      'I wake up at 7 AM.',
      'I drink coffee every day.',
      'I wake up at 7 AM every day.',
    ],
  );

  static const aboutMeWeather = LessonBriefing(
    lessonId: 'ee_about_me_weather',
    iconAsset: 'assets/images/learn/lessons/weather.webp',
    emoji: '☀️',
    goalEn: "Talk about today's weather and say what weather you like.",
    goalTh: 'พูดถึงสภาพอากาศวันนี้ และบอกอากาศที่ชอบได้',
    outcomeEn:
        'You will say Hot, The weather is very cold today, and I like sunny/rainy/cold weather.',
    outcomeTh:
        'คุณจะพูด Hot, The weather is very cold today และ I like sunny/rainy/cold weather ได้',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 5,
    targetPhrases: [
      'hot',
      'sunny',
      'rainy',
      'cold',
      'The weather is very hot today.',
      'The weather is very cold today.',
      'I like sunny weather.',
      'I like rainy weather.',
      'I like cold weather.',
    ],
  );

  static const aboutMeFavorites = LessonBriefing(
    lessonId: 'ee_about_me_favorites',
    iconAsset: 'assets/images/learn/lessons/likes_dislikes.webp',
    emoji: '⭐',
    goalEn: 'Talk about preferences, opinions, and what friends like.',
    goalTh: 'พูดเรื่องของโปรด ความคิดเห็น และสิ่งที่เพื่อนชอบ',
    outcomeEn:
        "You will say I prefer..., I think it's..., They like..., and We..., then chat about movies.",
    outcomeTh:
        'คุณจะพูด I prefer..., I think it\'s..., They like..., We... แล้วคุยเรื่องหนังได้',
    estimatedMinutesMin: 5,
    estimatedMinutesMax: 7,
    targetPhrases: [
      'pizza',
      'sushi',
      'burger',
      'I prefer pizza.',
      "I think it's delicious.",
      'They like pizza.',
      'We eat together.',
      'I prefer action movies.',
      "I think they're exciting.",
      'They like comedy movies.',
      'Yes, we do.',
    ],
  );

  static const friends = LessonBriefing(
    lessonId: 'ee_about_me_friends',
    iconAsset: 'assets/images/learn/lessons/friends.webp',
    emoji: '🍻',
    goalEn:
        'Choose a friend activity with We … together, apply eat out, learn They … together, then quick-check hang out and They eat out.',
    goalTh:
        'เลือกกิจกรรมกับเพื่อนด้วย We … together, ฝึก eat out, เรียน They … together แล้วควิซ hang out และ They eat out',
    outcomeEn:
        'You will say We play games together, We eat out together, They play games together, We hang out together, and They eat out together.',
    outcomeTh:
        'คุณจะพูด We play games together, We eat out together, They play games together, We hang out together และ They eat out together ได้',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 5,
    targetPhrases: [
      'play games',
      'eat out',
      'hang out',
      'We play games together.',
      'We eat out together.',
      'We hang out together.',
      'They play games together.',
      'They eat out together.',
    ],
  );

  static const peopleInMyLife = LessonBriefing(
    lessonId: 'ee_about_me_people',
    iconAsset: 'assets/images/learn/lessons/talking_about_people.webp',
    emoji: '👤',
    goalEn:
        'Introduce a sibling, say their job, describe personality with He/She, and recall He/She sentences.',
    goalTh:
        'แนะนำพี่น้อง บอกอาชีพ บรรยายนิสัยด้วย He/She และทบทวนประโยค He/She ได้',
    outcomeEn:
        'You will say My brother, My brother is an engineer, He is very funny, and She is very nice.',
    outcomeTh:
        'คุณจะพูด My brother, My brother is an engineer, He is very funny และ She is very nice ได้',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 5,
    targetPhrases: [
      'My brother.',
      'My sister.',
      'My brother is an engineer.',
      'My sister is a designer.',
      'He is very funny.',
      'She is very nice.',
      'He is very busy.',
      'engineer',
      'designer',
      'business owner',
    ],
  );

  static const aboutMeReview = LessonBriefing(
    lessonId: 'ee_about_me_review',
    iconAsset: 'assets/images/learn/lessons/chapter_review.webp',
    emoji: '📘',
    goalEn:
        'Discover Verb to be, Present Simple, and Frequency from sentences you already said.',
    goalTh:
        'ค้นพบ Verb to be, Present Simple และ Frequency จากประโยคที่คุณเคยพูดไปแล้ว',
    outcomeEn:
        'You will celebrate Chapter Complete, reveal 3 grammars, and finish short spoken quizzes (am/is/are, live/like/have, sometimes).',
    outcomeTh:
        'คุณจะฉลองจบบท เปิดเผย Grammar 3 อย่าง แล้วจบด้วยควิซพูดสั้น ๆ (am/is/are, live/like/have, sometimes)',
    estimatedMinutesMin: 5,
    estimatedMinutesMax: 8,
    targetPhrases: [
      'am',
      'is',
      'are',
      'live',
      'like',
      'have',
      'sometimes',
      'never',
      'I am a student.',
      'I live in Bangkok.',
      'I like coffee.',
      'I have a dog.',
    ],
  );

  static const aroundTownShopping = LessonBriefing(
    lessonId: 'ee_around_town_shopping',
    iconAsset: 'assets/images/learn/lessons/shopping_basics.webp',
    emoji: '🛍️',
    goalEn: 'Buy clothes, ask the price, and talk to a shop assistant.',
    goalTh: 'ซื้อของ ถามราคา และคุยกับพนักงานได้',
    outcomeEn:
        "You will say I'm looking for..., pick a size, and ask How much is this?",
    outcomeTh:
        'คุณจะพูด I\'m looking for... เลือกไซส์ และถาม How much is this? ได้',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: [
      'shirt',
      'pants',
      'shoes',
      'cap',
      "I'm looking for a shirt.",
      "I'm looking for pants.",
      "I'm looking for shoes.",
      "I'm looking for a cap.",
      'Small',
      'Medium',
      'Large',
      'How much is this?',
    ],
  );

  static const aroundTownRestaurant = LessonBriefing(
    lessonId: 'ee_around_town_restaurant',
    iconAsset: 'assets/images/learn/lessons/food.webp',
    emoji: '🍽️',
    goalEn: 'Order simple food at a restaurant.',
    goalTh: 'สั่งอาหารง่ายๆ',
    outcomeEn:
        "You will order with I'd like..., ask What do you recommend?, and talk to staff.",
    outcomeTh:
        'คุณจะสั่งด้วย I\'d like... ถาม What do you recommend? และคุยกับพนักงานได้',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: [
      'chicken',
      'rice',
      'water',
      'pizza',
      "I'd like chicken.",
      "I'd like rice.",
      "I'd like water.",
      'What do you recommend?',
    ],
  );

  static const aroundTownCoffee = LessonBriefing(
    lessonId: 'ee_around_town_coffee',
    iconAsset: 'assets/images/learn/lessons/food.webp',
    emoji: '☕',
    goalEn: 'Order coffee at a cafe.',
    goalTh: 'สั่งกาแฟ',
    outcomeEn:
        'You will order with Can I get…, pick latte/cappuccino/espresso, and say hot or iced.',
    outcomeTh: 'คุณจะสั่งด้วย Can I get… เลือกประเภทกาแฟ และบอก hot/iced ได้',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: [
      'coffee',
      'tea',
      'milk',
      'cake',
      'Can I get a coffee?',
      'Can I get tea?',
      'Can I get cake?',
      'latte',
      'cappuccino',
      'espresso',
      'Hot',
      'Iced',
    ],
  );

  static const aroundTownConvenience = LessonBriefing(
    lessonId: 'ee_around_town_convenience',
    iconAsset: 'assets/images/learn/lessons/directions.webp',
    emoji: '🗺️',
    goalEn: 'Ask for places in the city in English.',
    goalTh: 'ถามหาสถานที่เป็นภาษาอังกฤษ',
    outcomeEn:
        "You will say I'm looking for the..., Where is...?, and Excuse me.",
    outcomeTh:
        'คุณจะพูด I\'m looking for the..., Where is...? และ Excuse me. ได้',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: [
      'museum',
      'park',
      'temple',
      'map',
      "I'm looking for the museum.",
      "I'm looking for the park.",
      'Where is Big Ben?',
      'Excuse me.',
      'Thank you.',
    ],
  );

  static const aroundTownTransport = LessonBriefing(
    lessonId: 'ee_around_town_transport',
    iconAsset: 'assets/images/learn/lessons/directions.webp',
    emoji: '🚆',
    goalEn: 'Buy a ticket and say where you are going.',
    goalTh: 'ซื้อตั๋วและบอกว่าจะไปที่ไหน',
    outcomeEn:
        "You will say I'm going to... (destination) and I'm taking... (transport), then buy a ticket.",
    outcomeTh:
        'คุณจะพูด I\'m going to... (ปลายทาง) และ I\'m taking... (วิธีเดินทาง) แล้วซื้อตั๋วได้',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: [
      'Bangkok',
      'Chiang Mai',
      'Phuket',
      'Pattaya',
      'train',
      'bus',
      'taxi',
      'plane',
      "I'm going to Bangkok.",
      "I'm taking the train.",
      'Where are you going?',
      'How are you traveling?',
      'One ticket?',
      'Yes, please.',
    ],
  );

  static const aroundTownSmartShopper = LessonBriefing(
    lessonId: 'ee_around_town_smart_shopper',
    iconAsset: 'assets/images/learn/lessons/shopping_basics.webp',
    emoji: '🛍️',
    goalEn: 'Compare items and decide what to buy.',
    goalTh: 'เปรียบเทียบของแล้วตัดสินใจซื้อ',
    outcomeEn:
        "You will say Which one is…, This one is…, and I'll take… when choosing in a shop.",
    outcomeTh:
        'คุณจะพูด Which one is…, This one is… และ I\'ll take… เวลาเลือกของในร้านได้',
    estimatedMinutesMin: 5,
    estimatedMinutesMax: 8,
    targetPhrases: [
      'cheaper',
      'bigger',
      'better',
      'Which one is cheaper?',
      'This one is bigger.',
      "I'll take this one.",
      'The blue one is cheaper.',
      "I'll take the blue shirt.",
    ],
  );

  static const aroundTownHotel = LessonBriefing(
    lessonId: 'ee_around_town_hotel',
    iconAsset: 'assets/images/missions/hotel_checkin_easy.webp',
    emoji: '🏨',
    goalEn: 'Check in at a hotel.',
    goalTh: 'เช็กอินโรงแรม',
    outcomeEn:
        'You will check in with I have a reservation / I\'d like to check in, then use your / his / her passport.',
    outcomeTh:
        'คุณจะเช็กอินด้วย I have a reservation / I\'d like to check in แล้วใช้ your / his / her passport ได้',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: [
      'reservation',
      'passport',
      'room',
      'I have a reservation.',
      "I'd like to check in.",
      'Your passport.',
      'His passport.',
      'Her passport.',
    ],
  );

  static const aroundTownAirport = LessonBriefing(
    lessonId: 'ee_around_town_airport',
    iconAsset: 'assets/images/missions/airport_checkin_easy.webp',
    emoji: '✈️',
    goalEn: 'Get through the airport.',
    goalTh: 'ผ่านสนามบิน',
    outcomeEn:
        "You will say I'd like to check in (for my flight) and Here is my passport / boarding pass.",
    outcomeTh:
        'คุณจะพูด I\'d like to check in (for my flight) และ Here is my passport / boarding pass ได้',
    estimatedMinutesMin: 8,
    estimatedMinutesMax: 10,
    targetPhrases: [
      'passport',
      'boarding pass',
      'gate',
      'baggage',
      'flight',
      "I'd like to check in.",
      'Here is my passport.',
      'Here is my boarding pass.',
    ],
  );

  static const aroundTownPharmacy = LessonBriefing(
    lessonId: 'ee_around_town_pharmacy',
    iconAsset: 'assets/images/missions/pharmacy_easy.webp',
    emoji: '💊',
    goalEn: 'Ask for basic help at a pharmacy.',
    goalTh: 'ขอความช่วยเหลือเบื้องต้น',
    outcomeEn:
        "You will say I have a headache / fever and answer What's wrong?",
    outcomeTh: 'คุณจะพูด I have a headache / fever และตอบ What\'s wrong? ได้',
    estimatedMinutesMin: 8,
    estimatedMinutesMax: 10,
    targetPhrases: [
      'medicine',
      'headache',
      'fever',
      'pharmacy',
      'I have a headache.',
      'I have a fever.',
      "What's wrong?",
    ],
  );

  static const aroundTownSurvival = LessonBriefing(
    lessonId: 'ee_around_town_survival',
    iconAsset: 'assets/images/missions/ask_help_easy.webp',
    emoji: '🆘',
    goalEn: 'Use short survival lines when something goes wrong.',
    goalTh: 'ใช้ประโยคเอาตัวรอดสั้นๆ เมื่อเกิดเรื่องฉุกเฉิน',
    outcomeEn:
        "You will say I can't find my…, Can you help me?, and Can you speak slowly?, then play Emoji Speak.",
    outcomeTh:
        'คุณจะพูด I can\'t find my…, Can you help me?, Can you speak slowly? แล้วลุยเกม Emoji Speak ได้',
    estimatedMinutesMin: 5,
    estimatedMinutesMax: 7,
    targetPhrases: [
      'bag',
      'phone',
      'wallet',
      "I can't find my phone.",
      "I can't find my wallet.",
      'Can you help me?',
      'Can you speak slowly?',
    ],
  );

  static const aroundTownReview = LessonBriefing(
    lessonId: 'ee_around_town_review',
    iconAsset: 'assets/images/learn/lessons/chapter_review.webp',
    emoji: '📘',
    goalEn:
        'Discover Present Continuous, useful Questions, Imperatives, and Possessives from Around Town.',
    goalTh:
        'ค้นพบ Present Continuous, คำถามที่ใช้บ่อย, Imperatives และ Possessives จาก Around Town',
    outcomeEn:
        'You will celebrate Around Town complete, review key grammars, and finish Thai→English quizzes — ready for the next chapter.',
    outcomeTh:
        'คุณจะฉลองจบ Around Town ทบทวน Grammar สำคัญ และจบด้วยควิซไทย→อังกฤษ พร้อมไป Chapter ถัดไป',
    estimatedMinutesMin: 5,
    estimatedMinutesMax: 9,
    targetPhrases: [
      "I'm looking for a shirt.",
      "I'm checking in.",
      'How much',
      'What',
      'Where',
      'How much is this?',
      'What do you recommend?',
      'Where is the station?',
      "What's wrong?",
      'Go straight.',
      'Turn right.',
      'His passport.',
      'Her room.',
    ],
  );

  static const storiesYesterday = LessonBriefing(
    lessonId: 'ee_stories_yesterday',
    iconAsset: 'assets/images/learn/lessons/dates_days.webp',
    emoji: '📅',
    goalEn: 'Talk about what you did yesterday using Past Simple.',
    goalTh: 'เล่าสิ่งที่ทำเมื่อวานด้วย Past Simple',
    outcomeEn: 'You will say what you ate and did yesterday.',
    outcomeTh: 'คุณจะพูดได้ว่าเมื่อวานกินอะไรและทำอะไร',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: [
      'yesterday',
      'breakfast',
      'last night',
      'work',
      'I ate breakfast this morning.',
      'I ate breakfast yesterday.',
      'I went to work yesterday.',
      'What did you do yesterday?',
      'Did you eat breakfast yesterday?',
    ],
  );

  static const storiesLastWeekend = LessonBriefing(
    lessonId: 'ee_stories_last_weekend',
    iconAsset: 'assets/images/learn/lessons/hobbies.webp',
    emoji: '🌴',
    goalEn: 'Talk about last weekend activities.',
    goalTh: 'เล่ากิจกรรมสุดสัปดาห์ที่แล้ว',
    outcomeEn: 'You will talk about the beach, shopping, and if you had fun.',
    outcomeTh: 'คุณจะเล่าเรื่องชายหาด ช้อปปิ้ง และว่าสนุกไหม',
    estimatedMinutesMin: 3,
    estimatedMinutesMax: 4,
    targetPhrases: [
      'weekend',
      'I went to the beach.',
      'I went shopping.',
      'Did you have fun?',
      'Yes, I did.',
    ],
  );

  static const storiesVacation = LessonBriefing(
    lessonId: 'ee_stories_vacation',
    iconAsset: 'assets/images/missions/hotel_checkin_easy.webp',
    emoji: '✈️',
    goalEn: 'Talk about a vacation in the past.',
    goalTh: 'เล่าเรื่องท่องเที่ยวในอดีต',
    outcomeEn: 'You will say where you went and what you did on vacation.',
    outcomeTh: 'คุณจะพูดได้ว่าไปเที่ยวที่ไหนและทำอะไร',
    estimatedMinutesMin: 3,
    estimatedMinutesMax: 4,
    targetPhrases: [
      'vacation',
      'I went to Japan.',
      'I went to Korea.',
      'I stayed at a hotel.',
      'I took many photos.',
    ],
  );

  static const storiesBirthday = LessonBriefing(
    lessonId: 'ee_stories_birthday',
    iconAsset: 'assets/images/learn/lessons/friends.webp',
    emoji: '🎂',
    goalEn: 'Talk about a birthday party in the past.',
    goalTh: 'เล่างานวันเกิดในอดีต',
    outcomeEn: 'You will talk about a party, gifts, and celebrating together.',
    outcomeTh: 'คุณจะเล่าเรื่องงานปาร์ตี้ ของขวัญ และการฉลอง',
    estimatedMinutesMin: 3,
    estimatedMinutesMax: 4,
    targetPhrases: [
      'birthday',
      'I had a birthday party.',
      'I got a gift.',
      'We ate cake and celebrated together.',
    ],
  );

  static const storiesSchool = LessonBriefing(
    lessonId: 'ee_stories_school',
    iconAsset: 'assets/images/learn/lessons/work_school.webp',
    emoji: '🏫',
    goalEn: 'Talk about school memories with Past Simple.',
    goalTh: 'เล่าความทรงจำโรงเรียนด้วย Past Simple',
    outcomeEn: 'You will say what you studied and liked or didn’t like.',
    outcomeTh: 'คุณจะพูดได้ว่าเรียนอะไร และชอบหรือไม่ชอบอะไร',
    estimatedMinutesMin: 3,
    estimatedMinutesMax: 4,
    targetPhrases: [
      'school',
      'I studied English.',
      'I played football.',
      "I didn't like homework.",
      'I liked English.',
    ],
  );

  static const storiesFunny = LessonBriefing(
    lessonId: 'ee_stories_funny',
    iconAsset: 'assets/images/learn/lessons/everyday_sentences.webp',
    emoji: '😂',
    goalEn: 'Tell a short funny story with first / then.',
    goalTh: 'เล่าเรื่องตลกสั้นๆ ด้วย first / then',
    outcomeEn: 'You will sequence a funny story with First and Then.',
    outcomeTh: 'คุณจะเล่าเรื่องตลกด้วย First และ Then ได้',
    estimatedMinutesMin: 3,
    estimatedMinutesMax: 4,
    targetPhrases: [
      'funny',
      'First, I forgot my bag.',
      'Then, I lost my phone.',
      'Everyone laughed.',
      'It was funny.',
    ],
  );

  static const storiesBadDay = LessonBriefing(
    lessonId: 'ee_stories_bad_day',
    iconAsset: 'assets/images/learn/lessons/weather.webp',
    emoji: '🌧️',
    goalEn: 'Explain a bad day with because and so.',
    goalTh: 'เล่าวันที่แย่ด้วย because และ so',
    outcomeEn: 'You will explain problems with because and so.',
    outcomeTh: 'คุณจะอธิบายปัญหาด้วย because และ so ได้',
    estimatedMinutesMin: 3,
    estimatedMinutesMax: 4,
    targetPhrases: [
      'late',
      'I was tired because of the rain.',
      'I was late because of traffic.',
      'It rained, so I took the bus.',
    ],
  );

  static const storiesFirstTime = LessonBriefing(
    lessonId: 'ee_stories_first_time',
    iconAsset: 'assets/images/missions/airport_checkin_easy.webp',
    emoji: '✨',
    goalEn: 'Talk about a first-time experience.',
    goalTh: 'เล่าประสบการณ์ครั้งแรก',
    outcomeEn: 'You will talk about a first time and say if you enjoyed it.',
    outcomeTh: 'คุณจะเล่าเรื่องครั้งแรก และบอกว่าสนุกไหม',
    estimatedMinutesMin: 3,
    estimatedMinutesMax: 4,
    targetPhrases: [
      'first time',
      'It was my first time.',
      'It was my first time on an airplane.',
      'Did you enjoy it?',
      'Yes, I did.',
    ],
  );

  static const storiesFavorite = LessonBriefing(
    lessonId: 'ee_stories_favorite',
    iconAsset: 'assets/images/learn/lessons/family.webp',
    emoji: '💛',
    goalEn: 'Share a favorite memory from the past.',
    goalTh: 'เล่าความทรงจำโปรด',
    outcomeEn: 'You will share a favorite memory and why you were happy.',
    outcomeTh: 'คุณจะเล่าความทรงจำโปรด และเหตุผลที่มีความสุข',
    estimatedMinutesMin: 3,
    estimatedMinutesMax: 4,
    targetPhrases: [
      'memory',
      'My favorite memory was our family trip.',
      'We were happy because we were together.',
    ],
  );

  static const storiesLastNight = LessonBriefing(
    lessonId: 'ee_stories_last_night',
    iconAsset: 'assets/images/learn/lessons/telling_time.webp',
    emoji: '🌙',
    goalEn:
        'Talk about what you were doing and what happened using Past Continuous.',
    goalTh: 'เล่าว่าเมื่อคืนกำลังทำอะไร และเกิดอะไรขึ้น ด้วย Past Continuous',
    outcomeEn:
        'You will say I was / He was / They were … and use when-clauses to tell what happened last night.',
    outcomeTh:
        'คุณจะพูด I was / He was / They were … และใช้ when เล่าเหตุการณ์เมื่อคืนได้',
    estimatedMinutesMin: 5,
    estimatedMinutesMax: 7,
    targetPhrases: [
      'I was watching TV.',
      'He was cooking.',
      'They were eating.',
      'I was watching TV when my friend called.',
      'What were you doing last night?',
    ],
  );

  static const storiesReview = LessonBriefing(
    lessonId: 'ee_stories_review',
    iconAsset: 'assets/images/learn/lessons/chapter_review.webp',
    emoji: '📘',
    goalEn:
        'Discover Past Simple, was/were, did/didn\'t, and connectors because / so / first / then from Stories.',
    goalTh:
        'ค้นพบ Past Simple, was/were, did/didn\'t และ because / so / first / then จาก Stories',
    outcomeEn:
        'You will celebrate Stories complete, review Past Simple grammar, and finish Thai→English quizzes.',
    outcomeTh: 'คุณจะฉลองจบ Stories ทบทวน Past Simple และจบด้วยควิซไทย→อังกฤษ',
    estimatedMinutesMin: 5,
    estimatedMinutesMax: 9,
    targetPhrases: [
      'I went to work.',
      'I was happy.',
      'Yes, I did.',
      "No, I didn't.",
      'I was late because of traffic.',
      'It rained, so I took the bus.',
      'First, I forgot my bag.',
    ],
  );

  static const pronTh1 = LessonBriefing(
    lessonId: 'pron_th_1',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn: 'Say the voiceless TH sound clearly in common words.',
    goalTh: 'ออกเสียง TH แบบไม่มีเสียงชัดในคำที่ใช้บ่อย',
    outcomeEn:
        'You will listen, get one mouth tip, then say think, thank and three — and finish with a quick TH drill.',
    outcomeTh:
        'คุณจะฟัง รับทิปปากหนึ่งข้อ แล้วฝึกพูด think, thank, three และจบด้วยดริล TH สั้น ๆ',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: [
      'think',
      'thank',
      'three',
    ],
  );

  static const pronTh2 = LessonBriefing(
    lessonId: 'pron_th_2',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn: 'Say the voiced TH sound clearly in common words.',
    goalTh: 'ออกเสียง TH แบบมีเสียงชัดในคำที่ใช้บ่อย',
    outcomeEn:
        'You will listen, get one mouth tip, then say this, that, they and those — and finish with a quick drill.',
    outcomeTh:
        'คุณจะฟัง รับทิปปากหนึ่งข้อ แล้วฝึกพูด this, that, they, those และจบด้วยดริลสั้น ๆ',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: [
      'this',
      'that',
      'they',
      'those',
    ],
  );

  static const pronW1 = LessonBriefing(
    lessonId: 'pron_w_1',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn: 'Say the W sound clearly without turning it into a V.',
    goalTh: 'ออกเสียง W ให้ชัด ไม่กลายเป็นเสียง V',
    outcomeEn:
        'You will listen, get one mouth tip, then say we, water, window and work — and finish with a quick drill.',
    outcomeTh:
        'คุณจะฟัง รับทิปปากหนึ่งข้อ แล้วฝึกพูด we, water, window, work และจบด้วยดริลสั้น ๆ',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: [
      'we',
      'water',
      'window',
      'work',
    ],
  );

  static const pronV1 = LessonBriefing(
    lessonId: 'pron_v_1',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn: 'Say the V sound clearly without turning it into a W.',
    goalTh: 'ออกเสียง V ให้ชัด ไม่กลายเป็นเสียง W',
    outcomeEn:
        'You will listen, get one mouth tip, then say very, voice, visit and move — and finish with a quick drill.',
    outcomeTh:
        'คุณจะฟัง รับทิปปากหนึ่งข้อ แล้วฝึกพูด very, voice, visit, move และจบด้วยดริลสั้น ๆ',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: [
      'very',
      'voice',
      'visit',
      'move',
    ],
  );

  static const pronRl1 = LessonBriefing(
    lessonId: 'pron_rl_1',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn: 'Hear and say the difference between R and L.',
    goalTh: 'แยกและออกเสียง R กับ L ให้ต่างกันชัดเจน',
    outcomeEn:
        'You will listen, get one mouth tip, then say the pairs right/light, road/load and really/lily — and finish with a quick drill.',
    outcomeTh:
        'คุณจะฟัง รับทิปปากหนึ่งข้อ แล้วฝึกพูดคู่คำ right/light, road/load, really/lily และจบด้วยดริลสั้น ๆ',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: [
      'right',
      'light',
      'road',
      'load',
      'really',
      'lily',
    ],
  );

  static const pronEndT1 = LessonBriefing(
    lessonId: 'pron_end_t_1',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn: 'Finish words with a clear ending T.',
    goalTh: 'ปิดท้ายคำด้วยเสียง T ให้ชัด',
    outcomeEn:
        'You will listen, get one mouth tip, then say cat, sit, want and not — and finish with a quick drill.',
    outcomeTh:
        'คุณจะฟัง รับทิปปากหนึ่งข้อ แล้วฝึกพูด cat, sit, want, not และจบด้วยดริลสั้น ๆ',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: [
      'cat',
      'sit',
      'want',
      'not',
    ],
  );

  static const pronEndD1 = LessonBriefing(
    lessonId: 'pron_end_d_1',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn: 'Finish words with a clear ending D.',
    goalTh: 'ปิดท้ายคำด้วยเสียง D ให้ชัด',
    outcomeEn:
        'You will listen, get one mouth tip, then say need, good, friend and called — and finish with a quick drill.',
    outcomeTh:
        'คุณจะฟัง รับทิปปากหนึ่งข้อ แล้วฝึกพูด need, good, friend, called และจบด้วยดริลสั้น ๆ',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: [
      'need',
      'good',
      'friend',
      'called',
    ],
  );

  static const pronReview1 = LessonBriefing(
    lessonId: 'pron_review_1',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn: 'Say all five sounds from this course clearly in one round.',
    goalTh: 'ออกเสียงทั้งห้ากลุ่มของคอร์สนี้ให้ชัดในรอบเดียว',
    outcomeEn:
        'You will run one round of TH, W, V, R/L and ending T/D — and finish with a mixed drill.',
    outcomeTh:
        'คุณจะทวน TH, W, V, R/L และ T/D ท้ายคำ อย่างละหนึ่งรอบ แล้วจบด้วยดริลรวม',
    estimatedMinutesMin: 5,
    estimatedMinutesMax: 7,
    targetPhrases: [
      'think',
      'water',
      'very',
      'right',
      'light',
      'cat',
      'need',
    ],
  );

  static const pronNoAdd1 = LessonBriefing(
    lessonId: 'pron_no_add_1',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn:
        'Stop adding an extra Thai syllable before English consonant clusters.',
    goalTh: 'เลิกเติมพยางค์ไทยข้างหน้าคลัสเตอร์พยัญชนะภาษาอังกฤษ',
    outcomeEn:
        'You will hear wrong vs right, get one tip, then say stop, school and spring — and finish with a drill.',
    outcomeTh:
        'คุณจะฟังแบบผิดกับถูก รับทิปหนึ่งข้อ แล้วฝึกพูด stop, school, spring และจบด้วยดริล',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: ['stop', 'school', 'spring'],
  );

  static const pronEndL1 = LessonBriefing(
    lessonId: 'pron_end_l_1',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn: 'Keep a clear L at the end of a word instead of turning it into N.',
    goalTh: 'ออกเสียง L ท้ายคำให้ชัด ไม่เปลี่ยนเป็นเสียง น',
    outcomeEn:
        'You will hear wrong vs right, get one tip, then say call, people and email — and finish with a drill.',
    outcomeTh:
        'คุณจะฟังแบบผิดกับถูก รับทิปหนึ่งข้อ แล้วฝึกพูด call, people, email และจบด้วยดริล',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: ['call', 'people', 'email'],
  );

  static const pronNoDrop1 = LessonBriefing(
    lessonId: 'pron_no_drop_1',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn: 'Keep the final consonant — do not cut it off.',
    goalTh: 'ออกเสียงพยัญชนะท้ายคำให้ครบ อย่าตัดทิ้ง',
    outcomeEn:
        'You will hear wrong vs right, get one tip, then say want, first and next — and finish with a drill.',
    outcomeTh:
        'คุณจะฟังแบบผิดกับถูก รับทิปหนึ่งข้อ แล้วฝึกพูด want, first, next และจบด้วยดริล',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: ['want', 'first', 'next'],
  );

  static const pronFinalS1 = LessonBriefing(
    lessonId: 'pron_final_s_1',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn: 'Say the final S clearly on plurals and verbs.',
    goalTh: 'ออกเสียง S ท้ายคำให้ชัด ทั้งพหูพจน์และกริยา',
    outcomeEn:
        'You will hear wrong vs right, get one tip, then say books, likes and needs — and finish with a drill.',
    outcomeTh:
        'คุณจะฟังแบบผิดกับถูก รับทิปหนึ่งข้อ แล้วฝึกพูด books, likes, needs และจบด้วยดริล',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: ['books', 'likes', 'needs'],
  );

  static const pronTricky1 = LessonBriefing(
    lessonId: 'pron_tricky_1',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn:
        'Say common words the way native speakers say them — not letter by letter.',
    goalTh: 'พูดคำที่ใช้บ่อยแบบเจ้าของภาษา ไม่สะกดทีละตัว',
    outcomeEn:
        'You will hear wrong vs right, get one tip, then say comfortable, vegetable and chocolate — and finish with a drill.',
    outcomeTh:
        'คุณจะฟังแบบผิดกับถูก รับทิปหนึ่งข้อ แล้วฝึกพูด comfortable, vegetable, chocolate และจบด้วยดริล',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: ['comfortable', 'vegetable', 'chocolate'],
  );

  static const pronSilent1 = LessonBriefing(
    lessonId: 'pron_silent_1',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn: 'Skip silent letters instead of pronouncing every letter you see.',
    goalTh: 'ข้ามตัวอักษรที่ไม่อ่าน แทนที่จะอ่านทุกตัวที่เห็น',
    outcomeEn:
        'You will hear wrong vs right, get one tip, then say Wednesday, know and listen — and finish with a drill.',
    outcomeTh:
        'คุณจะฟังแบบผิดกับถูก รับทิปหนึ่งข้อ แล้วฝึกพูด Wednesday, know, listen และจบด้วยดริล',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: ['Wednesday', 'know', 'listen'],
  );

  static const pronEd1 = LessonBriefing(
    lessonId: 'pron_ed_1',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn: 'Say -ed endings the natural way — /t/, /d/, or /ɪd/.',
    goalTh: 'ออกเสียง ED ท้ายคำให้ถูกจังหวะ — /t/, /d/ หรือ /ɪd/',
    outcomeEn:
        'You will hear wrong vs right, get one tip, then say worked, played and wanted — and finish with a drill.',
    outcomeTh:
        'คุณจะฟังแบบผิดกับถูก รับทิปหนึ่งข้อ แล้วฝึกพูด worked, played, wanted และจบด้วยดริล',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: ['worked', 'played', 'wanted'],
  );

  static const pronReview2 = LessonBriefing(
    lessonId: 'pron_review_2',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn: 'Fix all five speaking habits from this chapter in one round.',
    goalTh: 'แก้ทั้งห้านิสัยของแชปเตอร์นี้ในรอบเดียว',
    outcomeEn:
        'You will run one round of the five habits — and finish with a mixed drill.',
    outcomeTh: 'คุณจะทวนห้านิสัยหลักของแชปเตอร์นี้ แล้วจบด้วยดริลรวม',
    estimatedMinutesMin: 5,
    estimatedMinutesMax: 7,
    targetPhrases: [
      'stop',
      'want',
      'books',
      'comfortable',
      'Wednesday',
    ],
  );

  static const pronStress1 = LessonBriefing(
    lessonId: 'pron_stress_1',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn: 'Stress the first syllable of common two-syllable words.',
    goalTh: 'เน้นเสียงพยางค์แรกของคำสองพยางค์ที่ใช้บ่อย',
    outcomeEn:
        'You will listen to table, window, and doctor, get a rhythm tip, then practice each one — with coach feedback, not a pass/fail score.',
    outcomeTh:
        'คุณจะฟัง table, window, doctor ได้ทิปจังหวะ แล้วฝึกทีละคำ — แบบโค้ช ไม่มีการตัดสินผ่าน/ไม่ผ่าน',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: ['table', 'window', 'doctor'],
  );

  static const pronStress2 = LessonBriefing(
    lessonId: 'pron_stress_2',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn: 'Stress the later syllable in words like hotel and guitar.',
    goalTh: 'เน้นพยางค์หลังในคำอย่าง hotel และ guitar',
    outcomeEn:
        'You will listen to hotel, guitar, and banana, get a rhythm tip, then practice each one with coach tips.',
    outcomeTh:
        'คุณจะฟัง hotel, guitar, banana ได้ทิปจังหวะ แล้วฝึกทีละคำพร้อมคำแนะนำจากโค้ช',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: ['hotel', 'guitar', 'banana'],
  );

  static const pronSentStress1 = LessonBriefing(
    lessonId: 'pron_sent_stress_1',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn: 'Make the key content words louder in a short sentence.',
    goalTh: 'ทำให้คำสำคัญดังขึ้นในประโยคสั้น ๆ',
    outcomeEn:
        'You will listen to three short lines, get a tip on stressing key words, then practice each one with coach feedback.',
    outcomeTh:
        'คุณจะฟังสามประโยคสั้น ๆ ได้ทิปการเน้นคำสำคัญ แล้วฝึกทีละประโยคพร้อมคำแนะนำจากโค้ช',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: ['I love coffee', 'I like pizza', 'She is happy'],
  );

  static const pronWeak1 = LessonBriefing(
    lessonId: 'pron_weak_1',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn:
        'Keep short grammar words soft and quick while content words stand out.',
    goalTh: 'พูดคำไวยากรณ์สั้น ๆ ให้เบาและเร็ว คำสำคัญยังเด่นอยู่',
    outcomeEn:
        'You will listen to three phrases with soft can, to, and a, get a rhythm tip, then practice each one with coach tips.',
    outcomeTh:
        'คุณจะฟังสามประโยคที่ can, to, a พูดเบา ได้ทิปจังหวะ แล้วฝึกทีละประโยคพร้อมคำแนะนำจากโค้ช',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: ['I can swim', 'I want to go', 'I have a dog'],
  );

  static const pronRhythm1 = LessonBriefing(
    lessonId: 'pron_rhythm_1',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn:
        'Keep natural English rhythm by stressing key words and grouping the rest.',
    goalTh: 'รักษาจังหวะภาษาอังกฤษด้วยการเน้นคำสำคัญและจัดกลุ่มคำที่เหลือ',
    outcomeEn:
        'You will listen to three beat-friendly sentences, get a rhythm tip, then practice each one with coach feedback.',
    outcomeTh:
        'คุณจะฟังสามประโยคที่จังหวะชัด ได้ทิปจังหวะ แล้วฝึกทีละประโยคพร้อมคำแนะนำจากโค้ช',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: ['I love coffee', 'She likes pizza', 'We play football'],
  );

  static const pronReview3 = LessonBriefing(
    lessonId: 'pron_review_3',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn: 'Practice word stress, sentence stress, and rhythm together.',
    goalTh: 'ฝึกเน้นคำ เน้นประโยค และจังหวะรวมกัน',
    outcomeEn:
        'You will mix word stress, sentence stress, and rhythm in one coach-led round — then finish with a drill.',
    outcomeTh:
        'คุณจะทวน Word Stress, Sentence Stress และ Rhythm ในรอบเดียวแบบโค้ช แล้วจบด้วยดริล',
    estimatedMinutesMin: 5,
    estimatedMinutesMax: 7,
    targetPhrases: ['banana', 'I love coffee', 'We play football'],
  );

  static const pronLink1 = LessonBriefing(
    lessonId: 'pron_link_1',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn: 'Link a final consonant into the next vowel so speech flows.',
    goalTh: 'เชื่อมเสียงพยัญชนะท้ายกับสระถัดไปให้พูดลื่น',
    outcomeEn:
        'You will listen twice to pick it up, turn it on, and take it easy, get a linking tip, then practice each phrase with coach feedback.',
    outcomeTh:
        'คุณจะฟัง pick it up, turn it on, take it easy สองรอบ ได้ทิปการเชื่อมเสียง แล้วฝึกทีละวลีแบบโค้ช',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: ['pick it up', 'turn it on', 'take it easy'],
  );

  static const pronLink2 = LessonBriefing(
    lessonId: 'pron_link_2',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn: 'Link vowel-to-vowel phrases so they sound like one unit.',
    goalTh: 'เชื่อมสระกับสระให้ฟังเหมือนคำเดียว',
    outcomeEn:
        'You will listen twice to go out, do it, and see it, get a continuity tip, then practice each phrase with coach tips.',
    outcomeTh:
        'คุณจะฟัง go out, do it, see it สองรอบ ได้ทิปการพูดต่อเนื่อง แล้วฝึกทีละวลีพร้อมคำแนะนำจากโค้ช',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: ['go out', 'do it', 'see it'],
  );

  static const pronReduce1 = LessonBriefing(
    lessonId: 'pron_reduce_1',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn: 'Recognize and imitate common reduced forms like gonna and wanna.',
    goalTh: 'ฟังและเลียนแบบรูปที่ลดเสียงอย่าง gonna และ wanna',
    outcomeEn:
        'You will hear going to / want to / got to, then gonna / wanna / gotta, get a tip, and practice the reduced forms with coach feedback.',
    outcomeTh:
        'คุณจะฟัง going to / want to / got to แล้วตามด้วย gonna / wanna / gotta ได้ทิป แล้วฝึกรูปลดเสียงแบบโค้ช',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: ['gonna', 'wanna', 'gotta'],
  );

  static const pronNatural1 = LessonBriefing(
    lessonId: 'pron_natural_1',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn: 'Say common natural phrases as one smooth unit.',
    goalTh: 'พูดประโยคธรรมชาติที่ใช้บ่อยให้ลื่นต่อเนื่อง',
    outcomeEn:
        "You will listen twice to I don't know, Let me see, and Sounds good, get a tip, then practice each phrase with coach tips.",
    outcomeTh:
        "คุณจะฟัง I don't know, Let me see, Sounds good สองรอบ ได้ทิป แล้วฝึกทีละประโยคพร้อมคำแนะนำจากโค้ช",
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: ["I don't know", 'Let me see', 'Sounds good'],
  );

  static const pronFlow1 = LessonBriefing(
    lessonId: 'pron_flow_1',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn: 'Speak real everyday lines with natural connected flow.',
    goalTh: 'พูดประโยคจริงในชีวิตประจำวันให้ลื่นแบบกำลังคุย',
    outcomeEn:
        "You will listen twice to everyday lines, get a tip to sound conversational, then practice each one with coach feedback.",
    outcomeTh:
        'คุณจะฟังประโยคจริงสองรอบ ได้ทิปให้พูดเหมือนกำลังคุย แล้วฝึกทีละประโยคแบบโค้ช',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: [
      'Can I have a coffee',
      "I'd like some water",
      'See you later',
    ],
  );

  static const pronReview4 = LessonBriefing(
    lessonId: 'pron_review_4',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn: 'Practice linking, reductions, and natural phrases together.',
    goalTh: 'ฝึก Linking, Reductions และ Natural Phrases รวมกัน',
    outcomeEn:
        'You will mix linking, reductions, and natural phrases in one coach-led round — then finish with a drill.',
    outcomeTh:
        'คุณจะทวน Linking, Reductions และ Natural Phrases ในรอบเดียวแบบโค้ช แล้วจบด้วยดริล',
    estimatedMinutesMin: 5,
    estimatedMinutesMax: 7,
    targetPhrases: ['pick it up', 'gonna', "I don't know"],
  );

  static const pronShortI1 = LessonBriefing(
    lessonId: 'pron_short_i_1',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn: 'Tell apart /ɪ/ and /iː/ in common minimal pairs.',
    goalTh: 'แยกเสียง /ɪ/ กับ /iː/ ในคู่คำที่ใช้บ่อย',
    outcomeEn:
        'You will listen to ship/sheep then sit/seat, get a tip on vowel length, then practice all four words.',
    outcomeTh:
        'คุณจะฟัง ship/sheep แล้ว sit/seat ได้ทิปเรื่องความยาวของเสียง แล้วฝึกทั้งสี่คำ',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: ['ship', 'sheep', 'sit', 'seat'],
  );

  static const pronShortU1 = LessonBriefing(
    lessonId: 'pron_short_u_1',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn: 'Tell apart short and long U sounds in pairs like full and fool.',
    goalTh: 'แยกเสียง U สั้นกับยาวในคู่คำอย่าง full และ fool',
    outcomeEn:
        'You will listen to full/fool then pull/pool, get a tip, then practice all four words.',
    outcomeTh: 'คุณจะฟัง full/fool แล้ว pull/pool ได้ทิป แล้วฝึกทั้งสี่คำ',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: ['full', 'fool', 'pull', 'pool'],
  );

  static const pronEA1 = LessonBriefing(
    lessonId: 'pron_e_a_1',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn: 'Tell apart E and A sounds in pairs like pen and pan.',
    goalTh: 'แยกเสียง E กับ A ในคู่คำอย่าง pen และ pan',
    outcomeEn:
        'You will listen to pen/pan then bed/bad, get a tip on mouth opening, then practice all four words.',
    outcomeTh:
        'คุณจะฟัง pen/pan แล้ว bed/bad ได้ทิปเรื่องการเปิดปาก แล้วฝึกทั้งสี่คำ',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: ['pen', 'pan', 'bed', 'bad'],
  );

  static const pronO1 = LessonBriefing(
    lessonId: 'pron_o_1',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn: 'Tell apart short and long O sounds in pairs like not and note.',
    goalTh: 'แยกเสียง O สั้นกับยาวในคู่คำอย่าง not และ note',
    outcomeEn:
        'You will listen to not/note then hop/hope, get a tip, then practice all four words.',
    outcomeTh: 'คุณจะฟัง not/note แล้ว hop/hope ได้ทิป แล้วฝึกทั้งสี่คำ',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: ['not', 'note', 'hop', 'hope'],
  );

  static const pronDiph1 = LessonBriefing(
    lessonId: 'pron_diph_1',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn: 'Feel diphthongs glide from one vowel toward another.',
    goalTh: 'รู้สึกถึงเสียงสระคู่ที่ไหลจากสระหนึ่งไปอีกสระ',
    outcomeEn:
        'You will listen to day/boy/now then face/choice/house, get a tip on gliding, then practice day, boy, and now.',
    outcomeTh:
        'คุณจะฟัง day/boy/now แล้ว face/choice/house ได้ทิปเรื่องการไหลของเสียง แล้วฝึก day, boy, now',
    estimatedMinutesMin: 4,
    estimatedMinutesMax: 6,
    targetPhrases: ['day', 'boy', 'now'],
  );

  static const pronReview5 = LessonBriefing(
    lessonId: 'pron_review_5',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🗣️',
    goalEn: 'Practice all the vowel contrasts from this chapter together.',
    goalTh: 'ฝึกทุกคู่เสียงจากแชปเตอร์นี้รวมกัน',
    outcomeEn:
        'You will mix ship/sheep, full/fool, pen/pan, and not/note in one round — then finish with a drill.',
    outcomeTh:
        'คุณจะทวน ship/sheep, full/fool, pen/pan และ not/note ในรอบเดียว แล้วจบด้วยดริล',
    estimatedMinutesMin: 5,
    estimatedMinutesMax: 7,
    targetPhrases: [
      'ship',
      'sheep',
      'full',
      'fool',
      'pen',
      'pan',
      'not',
      'note',
    ],
  );

  static const _byId = <String, LessonBriefing>{
    'pron_th_1': pronTh1,
    'pron_th_2': pronTh2,
    'pron_w_1': pronW1,
    'pron_v_1': pronV1,
    'pron_rl_1': pronRl1,
    'pron_end_t_1': pronEndT1,
    'pron_end_d_1': pronEndD1,
    'pron_review_1': pronReview1,
    'pron_no_add_1': pronNoAdd1,
    'pron_end_l_1': pronEndL1,
    'pron_no_drop_1': pronNoDrop1,
    'pron_final_s_1': pronFinalS1,
    'pron_tricky_1': pronTricky1,
    'pron_silent_1': pronSilent1,
    'pron_ed_1': pronEd1,
    'pron_review_2': pronReview2,
    'pron_stress_1': pronStress1,
    'pron_stress_2': pronStress2,
    'pron_sent_stress_1': pronSentStress1,
    'pron_weak_1': pronWeak1,
    'pron_rhythm_1': pronRhythm1,
    'pron_review_3': pronReview3,
    'pron_link_1': pronLink1,
    'pron_link_2': pronLink2,
    'pron_reduce_1': pronReduce1,
    'pron_natural_1': pronNatural1,
    'pron_flow_1': pronFlow1,
    'pron_review_4': pronReview4,
    'pron_short_i_1': pronShortI1,
    'pron_short_u_1': pronShortU1,
    'pron_e_a_1': pronEA1,
    'pron_o_1': pronO1,
    'pron_diph_1': pronDiph1,
    'pron_review_5': pronReview5,
    'greetings': greetings,
    'introductions': introductions,
    'numbers': numbers,
    'everyday_numbers': everydayNumbers,
    'telling_time': tellingTime,
    'days_of_week': daysOfWeek,
    'dates_days': datesMonths,
    'meet_people': meetPeople,
    'talk_about_groups': talkAboutGroups,
    'likes_dislikes': likesDislikes,
    'wants_needs': wantsNeeds,
    'can_cant': canCant,
    'asking_for_help': askingForHelp,
    'polite_expressions': politeExpressions,
    'yes_no_maybe': yesNoMaybe,
    'asking_questions': askingQuestions,
    'money_prices': moneyPrices,
    'weather': weather,
    'directions': directions,
    'shopping_basics': shoppingBasics,
    'fnd_v2_say_it_again': fndSayItAgain,
    'fnd_v2_how_do_you_feel': fndHowDoYouFeel,
    'fnd_v2_we_they': fndWeThey,
    'fnd_v2_numbers_11_20': fndNumbers1120,
    'fnd_v2_basic_colors': fndBasicColors,
    'fnd_v2_shop_things': fndShopThings,
    'fnd_v2_buying_something': fndBuyingSomething,
    'fnd_v2_daily_actions': fndDailyActions,
    'fnd_v2_places_directions': fndPlacesDirections,
    'fnd_v2_goodbye_closing': fndGoodbyeClosing,
    'ee_about_me_family': family,
    'ee_about_me_daily_routine': dailyRoutine,
    'ee_about_me_friends': friends,
    'ee_about_me_people': peopleInMyLife,
    'ee_about_me_food': food,
    'ee_about_me_home': home,
    'ee_about_me_work_school': workSchool,
    'ee_about_me_hobbies': hobbies,
    'ee_about_me_pets': pets,
    'ee_about_me_weather': aboutMeWeather,
    'ee_about_me_favorites': aboutMeFavorites,
    'ee_about_me_review': aboutMeReview,
    'ee_around_town_shopping': aroundTownShopping,
    'ee_around_town_restaurant': aroundTownRestaurant,
    'ee_around_town_coffee': aroundTownCoffee,
    'ee_around_town_convenience': aroundTownConvenience,
    'ee_around_town_transport': aroundTownTransport,
    'ee_around_town_smart_shopper': aroundTownSmartShopper,
    'ee_around_town_hotel': aroundTownHotel,
    'ee_around_town_airport': aroundTownAirport,
    'ee_around_town_pharmacy': aroundTownPharmacy,
    'ee_around_town_survival': aroundTownSurvival,
    'ee_around_town_review': aroundTownReview,
    'ee_stories_yesterday': storiesYesterday,
    'ee_stories_last_weekend': storiesLastWeekend,
    'ee_stories_vacation': storiesVacation,
    'ee_stories_birthday': storiesBirthday,
    'ee_stories_school': storiesSchool,
    'ee_stories_funny': storiesFunny,
    'ee_stories_bad_day': storiesBadDay,
    'ee_stories_first_time': storiesFirstTime,
    'ee_stories_favorite': storiesFavorite,
    'ee_stories_last_night': storiesLastNight,
    'ee_stories_review': storiesReview,
  };

  static LessonBriefing? byId(String lessonId) =>
      _byId[lessonId] ??
      _phonicsFallback(lessonId) ??
      _foundationFallback(lessonId);

  static bool isPlayable(String lessonId) => byId(lessonId) != null;

  static LessonBriefing? _phonicsFallback(String lessonId) {
    if (!lessonId.startsWith('pron_phonics_')) return null;
    return LessonBriefing(
      lessonId: lessonId,
      iconAsset: 'assets/images/learn/speaking.webp',
      emoji: '🗣️',
      goalEn: 'Read and say familiar words, then try a new combination.',
      goalTh: 'อ่านและพูดคำที่คุ้น แล้วลองอ่านคำใหม่ก่อนฟังเฉลย',
      outcomeEn:
          'You will hear modeled words, say them, then try one new word on your own.',
      outcomeTh: 'คุณจะฟังคำตัวอย่าง พูดตาม แล้วลองอ่านคำใหม่ด้วยตัวเองหนึ่งคำ',
      estimatedMinutesMin: 3,
      estimatedMinutesMax: 5,
      targetPhrases: const [],
    );
  }

  static LessonBriefing? _foundationFallback(String lessonId) {
    if (!lessonId.startsWith('fnd_v6_') &&
        !lessonId.startsWith('fnd_v7_') &&
        !lessonId.startsWith('a2_')) {
      return null;
    }
    final pronunciation = isPronunciationLessonId(lessonId);
    return LessonBriefing(
      lessonId: lessonId,
      iconAsset: pronunciation
          ? 'assets/images/learn/speaking.webp'
          : 'assets/images/learn/lessons/greetings.webp',
      emoji: pronunciation ? '🗣️' : '🍌',
      goalEn: pronunciation
          ? 'Listen, then repeat the target sounds.'
          : 'Learn this pattern and say it out loud.',
      goalTh: pronunciation
          ? 'ฟังแล้วพูดตามเสียงเป้าหมาย'
          : 'เรียนรู้รูปแบบนี้ แล้วพูดออกเสียง',
      outcomeEn: pronunciation
          ? 'You will listen, get one tip, then repeat the target items.'
          : 'You will see the pattern, try it, then say it on your own.',
      outcomeTh: pronunciation
          ? 'คุณจะฟัง รับทิปหนึ่งข้อ แล้วพูดตาม'
          : 'คุณจะเห็นรูปแบบ ลองพูด แล้วพูดเอง',
      estimatedMinutesMin: 4,
      estimatedMinutesMax: pronunciation ? 6 : 5,
      targetPhrases: const [],
    );
  }

  /// Next playable lesson in the same chapter catalog.
  static BasicsLesson? nextPlayableAfter(String lessonId) {
    if (isPronunciationLessonId(lessonId) ||
        PronunciationLessons.byId(lessonId) != null) {
      return PronunciationLessons.nextAfter(lessonId);
    }
    final catalogs = [
      BasicsLessons.lessons,
      EverydayEnglishLessons.lessons,
    ];
    for (final catalog in catalogs) {
      final index = catalog.indexWhere((l) => l.id == lessonId);
      if (index < 0) continue;
      for (var i = index + 1; i < catalog.length; i++) {
        final lesson = catalog[i];
        if (isPlayable(lesson.id)) return lesson;
      }
      return null;
    }
    return null;
  }
}
