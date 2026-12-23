import 'story_talk.dart';

/// "We're Late!": Max's alarm rings, he grabs Teacher B instead of his bag, and
/// asks the learner the time, whose bag it is, and if they are ready.
/// It is only outside that they see the moon.
enum WakeUpClock {
  seven(0, 'seven', 'เจ็ดโมง', 'หนึ่งทุ่ม'),
  fifteen(15, 'seven fifteen', 'เจ็ดโมงสิบห้า', 'หนึ่งทุ่มสิบห้า'),
  thirty(30, 'seven thirty', 'เจ็ดโมงครึ่ง', 'หนึ่งทุ่มครึ่ง');

  const WakeUpClock(this.minute, this.en, this.th, this.nightTh);

  final int minute;
  final String en;
  final String th;

  /// The same clock face, in the evening.
  final String nightTh;
}

abstract final class WakeUpLines {
  static const late = StoryLine(
      'late',
      'Oh no! What time is it?',
      'แย่แล้ว! กี่โมงแล้วเนี่ย',
      '0000004656675676678777766453011112699300224898665557216853311210000');
  static const _seven = StoryLine(
      'seven',
      'Seven! Is this my bag?',
      'เจ็ดโมงแล้ว! นี่กระเป๋าฉันใช่ไหม',
      '000000111113767922353443520000000373110059721122223555653311466799887312200');
  static const _fifteen = StoryLine(
      'seven_fifteen',
      'Seven fifteen! Is this my bag?',
      'เจ็ดโมงสิบห้าแล้ว! นี่กระเป๋าฉันใช่ไหม',
      '00000111179788275510379400026644444555335200000039532110697841144756621008345566576242000');
  static const _thirty = StoryLine(
      'seven_thirty',
      'Seven thirty! Is this my bag?',
      'เจ็ดโมงครึ่งแล้ว! นี่กระเป๋าฉันใช่ไหม',
      '000001111385541544100087955533533300000017861111179952114444555445433159877664310000');
  static const sorry = StoryLine(
      'sorry',
      'Oh, sorry! Are you ready?',
      'อ้าว ขอโทษที! คุณพร้อมหรือยัง',
      '00000009896742111115589896352110000003653213564321165453455531000');
  static const _ready = StoryLine(
      'ready',
      "Great! Let's go!",
      'เยี่ยม! ไปกันเลย!',
      '000001101222236445320110010133875011110166799987532211000');
  static const _notReady = StoryLine(
      'not_ready',
      "No time! Let's go!",
      'ไม่มีเวลาแล้ว! ไปกันเลย!',
      '00000245476857313697565543200026866630100696667894311000');
  static const night = StoryLine(
      'night',
      'Oh… Good night!',
      'อ้าว… งั้นราตรีสวัสดิ์นะ!',
      '00000016999777410000001558742333333366687553210011000');

  static StoryLine isThisMyBag(WakeUpClock clock) => switch (clock) {
        WakeUpClock.seven => _seven,
        WakeUpClock.fifteen => _fifteen,
        WakeUpClock.thirty => _thirty,
      };

  static StoryLine letsGo({required bool ready}) => ready ? _ready : _notReady;

  static List<StoryLine> get all => [
        late,
        for (final clock in WakeUpClock.values) isThisMyBag(clock),
        sorry,
        _ready,
        _notReady,
        night,
      ];
}

StoryAnswer wakeUpAnswer(int step, WakeUpClock clock, {bool ready = true}) =>
    switch (step) {
      0 => (full: 'It is ${clock.en}.', start: 'It is …'),
      1 => (full: 'No, this is my bag.', start: 'No, this is …'),
      _ => (
          full: ready ? 'Yes, I am ready.' : 'No, I am not ready.',
          start: 'Yes, I am …\nNo, I am not …',
        ),
    };

/// What was wrong with an answer, so the retry can say something useful.
enum WakeUpMiss {
  /// Nothing that belongs to this question.
  other,

  /// The right words, without the rest of the sentence.
  fullSentence,

  /// Seven, but not where the long hand points.
  minutes,

  /// Another hour.
  hour,

  /// Gave the learner's own bag away.
  bag,
}

class WakeUpVerdict {
  const WakeUpVerdict.pass({this.ready}) : miss = null;
  const WakeUpVerdict.retry(WakeUpMiss this.miss) : ready = null;

  final WakeUpMiss? miss;

  /// Step 2 only: both answers are right, and Max replies to the one given.
  final bool? ready;
}

/// Everyday STT slips for short words said by Thai speakers.
const _aliases = <String, String>{
  'fifty': 'fifteen',
  'thirteen': 'thirty',
  'dirty': 'thirty',
  'thirsty': 'thirty',
  'beg': 'bag',
  'back': 'bag',
  'bags': 'bag',
  'bad': 'bag',
  'its': 'it',
  'eat': 'it',
  'im': 'i',
  'already': 'ready',
  'reddy': 'ready',
  'know': 'no',
  'yeah': 'yes',
  'yep': 'yes',
  'nope': 'no',
};

const _otherHours = {
  'one', 'two', 'three', 'four', 'five', 'six', //
  'eight', 'nine', 'ten', 'eleven', 'twelve',
};

const _digits = {
  '1': 'one', '2': 'two', '3': 'three', '4': 'four', '5': 'five', //
  '6': 'six', '7': 'seven', '8': 'eight', '9': 'nine', '10': 'ten',
  '11': 'eleven', '12': 'twelve', '15': 'fifteen', '30': 'thirty', '00': '',
};

Set<String> _words(String text) => text
    .toLowerCase()
    .replaceAll(RegExp('[’‘]'), "'")
    // Speech to text writes times as digits: "7:15", "7.15", "715".
    .replaceAllMapped(
        RegExp(r'\b(\d{1,2})[:.]?(\d{2})\b'), (m) => '${m[1]} ${m[2]}')
    .replaceAllMapped(RegExp(r'\d+'), (m) => _digits[m[0]] ?? 'number')
    .replaceAll(RegExp(r'half past seven'), 'seven thirty')
    .replaceAll(RegExp(r'quarter (past|after) seven'), 'seven fifteen')
    .replaceAll("n't", ' not')
    .replaceAll("'s", ' is')
    .replaceAll("'m", ' am')
    .replaceAll(RegExp('[^a-z ]+'), ' ')
    .split(RegExp(r'\s+'))
    .where((w) => w.isNotEmpty)
    .map((w) => _aliases[w] ?? w)
    .toSet();

/// Judges meaning, not a script: "It's 7:30", "No, it isn't" and "I'm ready"
/// all pass.
WakeUpVerdict judgeWakeUp(String transcript, int step, WakeUpClock clock) {
  final said = _words(transcript);
  bool any(List<String> words) => words.any(said.contains);
  final denies = any(['no', 'not']);
  switch (step) {
    case 0:
      if (!said.contains('seven')) {
        return WakeUpVerdict.retry(said.any(_otherHours.contains)
            ? WakeUpMiss.hour
            : WakeUpMiss.other);
      }
      final minute = said.contains('thirty')
          ? 30
          : said.contains('fifteen')
              ? 15
              : any(['number', 'forty', 'ten', 'five', 'twenty'])
                  ? -1
                  : 0;
      if (minute != clock.minute) {
        return const WakeUpVerdict.retry(WakeUpMiss.minutes);
      }
      return any(['it', 'is'])
          ? const WakeUpVerdict.pass()
          : const WakeUpVerdict.retry(WakeUpMiss.fullSentence);
    case 1:
      final points = any(['this', 'it', 'that', 'is']);
      final mine =
          said.contains('mine') || said.contains('my') && said.contains('bag');
      // "Not my bag" gives it away as much as "your bag" does.
      final gives = said.contains('yes') ||
          mine && said.contains('not') ||
          any(['your', 'yours']) && !said.contains('not');
      if (gives) return const WakeUpVerdict.retry(WakeUpMiss.bag);
      if (points && (mine || denies)) return const WakeUpVerdict.pass();
      return WakeUpVerdict.retry(mine || denies || said.contains('bag')
          ? WakeUpMiss.fullSentence
          : WakeUpMiss.other);
    default:
      final ready = said.contains('ready');
      final speaker = any(['i', 'we']);
      if (speaker &&
          (ready || said.contains('am') && (denies || said.contains('yes')))) {
        return WakeUpVerdict.pass(ready: !denies);
      }
      return WakeUpVerdict.retry(ready || denies || said.contains('yes')
          ? WakeUpMiss.fullSentence
          : WakeUpMiss.other);
  }
}

StoryText wakeUpNudge(WakeUpMiss miss, String heard) => switch (miss) {
      WakeUpMiss.fullSentence => (
          en: 'Nice! Now say the whole sentence',
          th: 'ใกล้แล้ว! ลองพูดทั้งประโยค',
        ),
      WakeUpMiss.minutes => (
          en: 'Close! Look at the long hand',
          th: 'ใกล้แล้ว! ดูเข็มยาวอีกทีนะ',
        ),
      WakeUpMiss.hour => (
          en: 'Look at the short hand again',
          th: 'ลองดูเข็มสั้นอีกทีนะ',
        ),
      WakeUpMiss.bag => (
          en: 'Look at the name on the bag',
          th: 'ลองดูป้ายชื่อบนกระเป๋าอีกทีนะ',
        ),
      WakeUpMiss.other => heardNudge(heard),
    };
