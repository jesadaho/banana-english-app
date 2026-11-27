import '../presentation/membership_theme.dart';

/// RevenueCat offerings. Banana packs stay on the `default` (current) offering.
abstract final class MembershipOfferings {
  static const membership = 'membership';
  static const earlyBird = 'early_bird';
  /// Invite V2: same Pro/Pro Max products with ~10% store promo offers.
  /// Create this offering + App Store / Play offers in the RC / store consoles.
  static const invite10 = 'invite_10';
}

const earlyBirdProductId = 'promax_yearly_earlybird';

/// Special Offer / Early Bird yearly price. Store / Remote Config must not
/// override this.
const earlyBirdPriceThb = 780;

/// Fallback Banana Pro Launch Offer prices when Remote Config
/// `pro_launch_offer` is missing. Prefer RC in production.
const proLaunchPriceThb = 299;

/// Struck-through “regular” yearly price fallback (RC `wasPriceThb`).
const proLaunchWasPriceThb = 1440;

enum MembershipPeriod { month1, month3, year1 }

extension MembershipPeriodX on MembershipPeriod {
  String get label => switch (this) {
        MembershipPeriod.month1 => '1 เดือน',
        MembershipPeriod.month3 => '3 เดือน',
        MembershipPeriod.year1 => '1 ปี',
      };

  int get months => switch (this) {
        MembershipPeriod.month1 => 1,
        MembershipPeriod.month3 => 3,
        MembershipPeriod.year1 => 12,
      };
}

class MembershipPlanInfo {
  const MembershipPlanInfo({
    required this.plan,
    required this.name,
    required this.allocation,
    required this.support,
    required this.prices,
    required this.productIds,
  });

  final MembershipPlan plan;
  final String name;
  final String allocation;
  final String support;

  /// Fallback THB price per period when the store price is unavailable.
  final Map<MembershipPeriod, int> prices;
  final Map<MembershipPeriod, String> productIds;

  static const pro = MembershipPlanInfo(
    plan: MembershipPlan.pro,
    name: 'Pro',
    allocation: 'กล้วยวันละ 24 ลูก',
    support: 'เติมโอกาสฝึกพูดให้ทุกวัน',
    prices: {
      MembershipPeriod.month1: 120,
      MembershipPeriod.month3: 240,
      // Store base price is ฿299 too (no first-year offer any more).
      MembershipPeriod.year1: 299,
    },
    productIds: {
      MembershipPeriod.month1: 'pro_monthly',
      MembershipPeriod.month3: 'pro_quarterly',
      MembershipPeriod.year1: 'pro_yearly',
    },
  );

  static const proMax = MembershipPlanInfo(
    plan: MembershipPlan.proMax,
    name: 'Pro Max',
    allocation: 'กล้วยไม่จำกัด*',
    support: 'ฝึกพูดต่อได้ ตามจังหวะของคุณ',
    prices: {
      MembershipPeriod.month1: 280,
      MembershipPeriod.month3: 380,
      MembershipPeriod.year1: 780,
    },
    productIds: {
      MembershipPeriod.month1: 'promax_monthly',
      MembershipPeriod.month3: 'promax_quarterly',
      MembershipPeriod.year1: 'promax_yearly',
    },
  );

  static MembershipPlanInfo of(MembershipPlan plan) =>
      plan == MembershipPlan.pro ? pro : proMax;

  /// Option subtitle from the mock: per-day for Pro yearly, else per-month.
  String perPeriodNote(MembershipPeriod period) {
    if (period == MembershipPeriod.month1) return 'ชำระสำหรับ 1 เดือน';
    final price = prices[period]!;
    if (plan == MembershipPlan.pro && period == MembershipPeriod.year1) {
      return 'เฉลี่ยเพียง ฿${(price / 365).toStringAsFixed(2)}/วัน';
    }
    final monthly = price / period.months;
    final approx = monthly % 1 != 0 ? '≈ ' : '';
    return 'เฉลี่ย $approx฿${monthly.round()}/เดือน';
  }
}

String formatThb(int value) {
  final s = value.toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return '฿$buf';
}
