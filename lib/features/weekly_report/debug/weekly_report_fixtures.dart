import '../domain/weekly_report.dart';

const _interview = WeeklyAddonView(
  kind: 'interview',
  title: 'ผ่านสัมภาษณ์ John',
  desc: 'Final Interview',
  route: '/train',
  icon: 'mic',
);
const _badge = WeeklyAddonView(
  kind: 'badge',
  title: 'ปลดล็อก First Steps',
  desc: 'ความสำเร็จใหม่',
  route: '/journey',
  icon: 'badge',
);
const _vocab = WeeklyAddonView(
  kind: 'vocab',
  title: 'คำศัพท์ใหม่ 23 คำ',
  desc: 'จาก 3 บทเรียน',
  route: '/games',
  icon: 'book',
);
const _streak = WeeklyAddonView(
  kind: 'streak',
  title: 'ไฟติด 7 วัน',
  desc: 'ไม่หลุดเลย',
  route: '/train',
  icon: 'fire',
);
const _perfect = WeeklyAddonView(
  kind: 'perfect',
  title: 'ดาว Perfect 3 ดวง',
  desc: 'เล่นเป๊ะทั้งรอบ',
  route: '/games',
  icon: 'star',
);
const _rank = WeeklyAddonView(
  kind: 'leaderboard_top',
  title: 'อันดับ #2 Word Cards',
  desc: 'ตารางอันดับรายสัปดาห์',
  route: '/games',
  icon: 'medal',
);

WeeklyReportView _base({
  required String segment,
  required int sentences,
  required bool firstWeek,
  required bool compare,
  required List<WeeklyAddonView> addons,
  int words = 23,
  int activeDayCount = 7,
  String activeDays = '1111111',
  bool chapterComplete = false,
  int remaining = 2,
}) {
  return WeeklyReportView(
    weekKey: '2026-W44',
    segment: segment,
    templateId: segment == 'first_week'
        ? 'title_first+open_01+close_01'
        : 'open_01+add_interview+close_01',
    locale: 'th',
    title: firstWeek ? 'สรุปสัปดาห์แรกของคุณ' : 'สรุปอาทิตย์นี้มาแล้ว',
    body: 'อาทิตย์นี้พูดอังกฤษไป $sentences ประโยค เก่งเกิ๊น',
    dateLabel: '26 ต.ค. – 1 พ.ย.',
    displayName: 'มะลิ',
    languageLevel: 'A1',
    sentences: sentences,
    minutes: 48,
    words: words,
    speakSessions: 28,
    lessonsCompleted: 6,
    activeDays: activeDays,
    activeDayCount: activeDayCount,
    streakDays: 7,
    streakRecord: true,
    addons: addons,
    firstWeek: firstWeek,
    compare: compare,
    deltas: compare
        ? const WeeklyDeltas(
            minutes: 12,
            speakSessions: 8,
            words: 5,
            lessonsCompleted: 2,
          )
        : const WeeklyDeltas(),
    chapter: 4,
    chapterName: 'At the Café',
    chapterProgress: chapterComplete ? 100 : 67,
    remainingLessons: remaining,
    chapterComplete: chapterComplete,
  );
}

final weeklyReportFixtures = <String, WeeklyReportView>{
  'active': _base(
    segment: 'active',
    sentences: 142,
    firstWeek: false,
    compare: true,
    addons: [_interview, _badge, _vocab, _streak, _perfect, _rank],
  ),
  'light': _base(
    segment: 'light',
    sentences: 6,
    firstWeek: false,
    compare: true,
    addons: [_vocab],
    words: 8,
    activeDayCount: 3,
    activeDays: '1010100',
  ),
  'first': _base(
    segment: 'first_week',
    sentences: 18,
    firstWeek: true,
    compare: false,
    addons: [_vocab],
    words: 12,
    activeDayCount: 4,
    activeDays: '1111000',
  ),
  'vocab': _base(
    segment: 'idle_app',
    sentences: 0,
    firstWeek: false,
    compare: false,
    addons: const [],
    words: 12,
    activeDayCount: 3,
    activeDays: '1010100',
  ),
  'complete': _base(
    segment: 'active',
    sentences: 142,
    firstWeek: false,
    compare: true,
    addons: [_interview, _badge, _vocab, _streak, _perfect],
    chapterComplete: true,
    remaining: 0,
  ),
  'archive': _base(
    segment: 'active',
    sentences: 96,
    firstWeek: false,
    compare: false,
    addons: [_badge],
    words: 11,
    activeDayCount: 5,
    activeDays: '1111100',
  ),
};

const weeklyInboxLatest = WeeklyInboxCardData(
  title: 'สรุปสัปดาห์นี้ · 26 ต.ค. – 1 พ.ย.',
  body: 'อาทิตย์นี้พูดอังกฤษไป 142 ประโยค แถมผ่านสัมภาษณ์ John อีก เก่งเกิ๊น',
  route: '/weekly-report/2026-W44',
  segment: 'active',
  templateId: 'open_01+add_interview+close_01',
  weekKey: '2026-W44',
  sentences: 142,
  minutes: 48,
  words: 23,
  activeDays: '1111111',
);

const weeklyInboxArchive = WeeklyInboxCardData(
  title: 'สรุปสัปดาห์นี้ · 19 – 25 ต.ค.',
  body: 'อาทิตย์ที่แล้วคุณพูดไป 96 ประโยค แถมได้ badge First Steps อีก',
  route: '/weekly-report/2026-W43',
  segment: 'active',
  templateId: 'open_02+add_badge+close_02',
  weekKey: '2026-W43',
  sentences: 96,
  minutes: 31,
  words: 11,
  archive: true,
);

const weeklyInboxIdle = WeeklyInboxCardData(
  title: 'สัปดาห์นี้ไม่มีความคืบหน้าเลยนะ',
  body: 'คิดถึงอะ ว่างเมื่อไหร่แวะมาคุยกันหน่อยนะ',
  route: '/train',
  segment: 'idle',
  templateId: 'idle_02',
  weekKey: '2026-W44',
);

const weeklyDebugStates = [
  'inbox',
  'push',
  'active',
  'light',
  'first',
  'vocab',
  'complete',
  'archive',
  'loading',
  'error',
];
