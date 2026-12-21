import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config/content_locale.dart';

/// How a game round went, for Capy's sign and the headline.
enum UiV2GameTier { perfect, mixed, rough }

UiV2GameTier uiV2GameTierFor({required int correct, required int total}) {
  if (total > 0 && correct >= total) return UiV2GameTier.perfect;
  if (total <= 0 || correct * 2 < total) return UiV2GameTier.rough;
  return UiV2GameTier.mixed;
}

/// One result's words: the sign Capy holds and the line under it.
class UiV2GameResultCopy {
  const UiV2GameResultCopy({
    required this.sign,
    required this.headline,
    required this.rare,
  });

  final String sign;
  final String headline;

  /// Gold sign: about 1 result in 13, at any score.
  final bool rare;
}

/// Chance of a gold sign on any result.
const uiV2GoldSignChance = 0.075;

/// No gold sign for this many results in a row → the next one is gold.
const uiV2GoldSignPity = 30;

/// New learners see their first gold sign by this result at the latest.
const uiV2GoldSignFirstBy = 5;

const _signsTh = {
  UiV2GameTier.perfect: ['ตัวมัม', 'เริ่ด', 'ฉ่ำ', 'ปัง', 'ตึง', 'สับ'],
  UiV2GameTier.mixed: ['ก็ดี', 'ดีย์', 'โอเค', 'ใช้ได้', 'ทำถึง', 'มีของ'],
  UiV2GameTier.rough: ['ชิลๆ', 'สู้ๆ', 'ไหวอยู่', 'ใจฟู', 'วอร์ม', 'เอาใหม่'],
};

const _signsEn = {
  UiV2GameTier.perfect: ['SLAY', 'FIRE', 'ICONIC', 'GOATED', 'PERFECT'],
  UiV2GameTier.mixed: ['NICE', 'SOLID', 'GOOD', 'NOT BAD', 'OK!'],
  UiV2GameTier.rough: ['CHILL', 'OOPS', 'WARM UP', 'AGAIN!'],
};

/// `{u}` is the game's unit (ประโยค / คำ).
const _headlinesTh = {
  UiV2GameTier.perfect: [
    'เป๊ะเว่อร์!',
    'ปังไม่ไหว ตัวมัมมาก',
    'เริ่ดเกินต้าน!',
    'ฉ่ำมาก ไม่หลุดสักข้อ',
    'ตึงจัด ครูบียังต้องยอม',
    'ทำถึงมาก!',
    'สับทุก{u} ไม่มีพัง',
    'ฝรั่งยังต้องหันมามอง',
    'ไฟลุกทุก{u} 🔥',
    'ครูบีขอลาออกแป๊บ',
    'นี่มันตัวมัมชัดๆ',
    'สำเนียงนี้ บินไปนอกได้เลย',
  ],
  UiV2GameTier.mixed: [
    'ทำถึงอยู่นะ!',
    'เกือบเป๊ะแล้ว อีกนิ้ดเดียว',
    'ลิ้นเริ่มพลิ้วแล้วแก',
    'มีของอยู่นะเนี่ย',
    'ใกล้ตัวมัมแล้ว',
    'ปังแล้ว อีกนิดฉ่ำ',
    'ดีย์อยู่นะ ไปต่อ!',
    'เริ่มเข้าทางแล้วแก',
    'พลาดนิดเดียว ไม่มีใครเห็นหรอก',
    'ไปต่อแบบตึงๆ',
    'ฝรั่งเริ่มฟังรู้เรื่องแล้วแก',
    'เกือบเต็ม! เสียดายแบบงงๆ',
  ],
  UiV2GameTier.rough: [
    'ไม่เป็นไร ฝรั่งก็พูดผิด',
    'วันนี้ซ้อม พรุ่งนี้ปัง',
    'แค่วอร์ม ยังไม่เอาจริง',
    'พูดผิดยังดีกว่าไม่พูดนะแก',
    'ใจฟูไว้ รอบหน้าปัง',
    'ไม่ต้องดราม่า ลองใหม่ได้',
    'Capy ก็เคยพลาด (บ่อยด้วย)',
    'ทุกตัวมัมเคยเริ่มจากศูนย์',
    'ลุกขึ้นมาตึงใหม่',
    'วันนี้ลิ้นยังไม่ตื่น',
    'กล้าพูดก็ชนะไปครึ่งนึงแล้ว',
    'ลิ้นพันกันนิดหน่อย ไม่เป็นไร',
  ],
};

const _headlinesEn = {
  UiV2GameTier.perfect: [
    'Flawless!',
    'Not a single miss!',
    'Teacher B is shook',
    'Main character energy',
    'You ate that',
  ],
  UiV2GameTier.mixed: [
    'So close to perfect!',
    'You\'re getting there!',
    'Your tongue is warming up',
    'Solid round!',
    'Almost a full score!',
  ],
  UiV2GameTier.rough: [
    'Practice today, shine tomorrow',
    'Speaking beats silence',
    'Just a warm-up round',
    'Capy misses too (a lot)',
    'Shake it off, go again',
  ],
};

const _rareSignsTh = ['GOAT', 'ตัวพ่อ', 'ตัวแม่', 'ต๊าช'];
const _rareSignsEn = ['GOAT', 'LEGEND', 'ICON', 'MVP'];
const _rareHeadlinesTh = [
  'ป้ายทอง! ไม่ได้มีทุกวันนะแก',
  'ดวงดีแบบนี้ต้องแคปไว้',
  'Capy ไม่เคยให้ใครง่ายๆ นะ',
  'หายากกว่าคนตื่นเช้า',
];
const _rareHeadlinesEn = [
  'Gold sign! Not every day',
  'Lucky! Screenshot this',
  'Capy doesn\'t give these out',
  'Rarer than a morning person',
];

/// Counters kept on the device so gold signs feel fair.
class UiV2GoldSignState {
  const UiV2GoldSignState({
    this.results = 0,
    this.sinceGold = 0,
    this.everGold = false,
    this.lastSign,
    this.lastHeadline,
  });

  final int results;
  final int sinceGold;
  final bool everGold;
  final String? lastSign;
  final String? lastHeadline;
}

/// Gold when lucky, after [uiV2GoldSignPity] misses, or on a new learner's
/// [uiV2GoldSignFirstBy]th result if none came yet.
bool uiV2ShouldDropGold(UiV2GoldSignState state, double roll) {
  if (!state.everGold && state.results + 1 >= uiV2GoldSignFirstBy) return true;
  if (state.sinceGold + 1 >= uiV2GoldSignPity) return true;
  return roll < uiV2GoldSignChance;
}

UiV2GameResultCopy pickUiV2GameResultCopy({
  required UiV2GameTier tier,
  required ContentLocale locale,
  required String unit,
  required UiV2GoldSignState state,
  Random? random,
}) {
  final rng = random ?? Random();
  final en = ContentLocaleResolver.isEnglish(locale);
  final rare = uiV2ShouldDropGold(state, rng.nextDouble());
  final signs =
      rare ? (en ? _rareSignsEn : _rareSignsTh) : (en ? _signsEn : _signsTh)[tier]!;
  final lines = rare
      ? (en ? _rareHeadlinesEn : _rareHeadlinesTh)
      : (en ? _headlinesEn : _headlinesTh)[tier]!;
  return UiV2GameResultCopy(
    sign: _draw(signs, state.lastSign, rng),
    headline: _draw(lines, state.lastHeadline, rng).replaceAll('{u}', unit),
    rare: rare,
  );
}

/// Every sign Capy can hold, for layout checks.
List<String> uiV2AllGameSigns() => [
      for (final list in [..._signsTh.values, ..._signsEn.values]) ...list,
      ..._rareSignsTh,
      ..._rareSignsEn,
    ];

String _draw(List<String> pool, String? last, Random rng) {
  final options = pool.length > 1 ? pool.where((s) => s != last).toList() : pool;
  return options[rng.nextInt(options.length)];
}

const _kResults = 'ui_v2_game_result_count';
const _kSinceGold = 'ui_v2_game_since_gold';
const _kEverGold = 'ui_v2_game_ever_gold';
const _kLastSign = 'ui_v2_game_last_sign';
const _kLastHeadline = 'ui_v2_game_last_headline';

UiV2GoldSignState readUiV2GoldSignState(SharedPreferences prefs) =>
    UiV2GoldSignState(
      results: prefs.getInt(_kResults) ?? 0,
      sinceGold: prefs.getInt(_kSinceGold) ?? 0,
      everGold: prefs.getBool(_kEverGold) ?? false,
      lastSign: prefs.getString(_kLastSign),
      lastHeadline: prefs.getString(_kLastHeadline),
    );

/// Picks this result's copy and saves the counters for the next one.
UiV2GameResultCopy takeUiV2GameResultCopy({
  required SharedPreferences prefs,
  required UiV2GameTier tier,
  required ContentLocale locale,
  required String unit,
  Random? random,
}) {
  final state = readUiV2GoldSignState(prefs);
  final copy = pickUiV2GameResultCopy(
    tier: tier,
    locale: locale,
    unit: unit,
    state: state,
    random: random,
  );
  prefs
    ..setInt(_kResults, state.results + 1)
    ..setInt(_kSinceGold, copy.rare ? 0 : state.sinceGold + 1)
    ..setBool(_kEverGold, state.everGold || copy.rare)
    ..setString(_kLastSign, copy.sign)
    ..setString(_kLastHeadline, copy.headline);
  return copy;
}
