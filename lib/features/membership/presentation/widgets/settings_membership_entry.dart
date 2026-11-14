import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../referral/data/referral_repository.dart';
import '../../domain/presale_config.dart';
import '../../membership_providers.dart';
import '../membership_routes.dart';
import '../membership_theme.dart';

/// Membership card under the Settings profile card: reservation (04),
/// Early Bird launch banner (05) or upgrade menu (07), depending on phase.
class SettingsMembershipEntry extends ConsumerWidget {
  const SettingsMembershipEntry({
    super.key,
    required this.gap,
    this.compact = false,
  });

  /// Space placed after the entry when it is shown.
  final double gap;

  /// Home screen: one slim strip instead of the full card, so the path stays
  /// in view. Settings keeps the full card.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phase = ref.watch(presalePhaseProvider);
    final config = ref.watch(presaleConfigProvider);
    final reserved = ref.watch(earlyBirdReservationProvider).reserved;
    final specialEligible = ref.watch(specialOfferEligibleProvider);
    final Widget? entry = compact
        ? HomeMembershipStrip.forPhase(
            phase: phase,
            config: config,
            reserved: reserved,
            specialOfferEligible: specialEligible,
          )
        : switch (phase) {
            PresalePhase.off => null,
            // Reserve phase: only people who reserved see their card; others get
            // the full-screen post-lesson offer instead.
            PresalePhase.reserve =>
              reserved ? EarlyBirdReservationCard(config: config) : null,
            PresalePhase.earlyBird =>
              EarlyBirdLaunchBanner(config: config, reserved: reserved),
            // Special Offer is post-lesson only — no Settings campaign card.
            PresalePhase.specialOffer => null,
            PresalePhase.normal => const MembershipUpgradeMenuButton(),
          };
    if (entry == null) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(bottom: gap),
      child: entry,
    );
  }
}

const _gold = Color(0xFFFFDD79);
const _goldBright = Color(0xFFFFDE83);
const _cardText = Color(0xFFD5D0C8);
const _muted = Color(0xFFA9A49C);

TextStyle _text(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = Colors.white,
  double? height,
  double? letterSpacing,
}) =>
    membershipText(
      size,
      weight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );

/// Home screen strip (one row, ~60 px): price + time left, tap opens the
/// same destination as the full card.
class HomeMembershipStrip extends StatelessWidget {
  const HomeMembershipStrip({
    super.key,
    required this.title,
    required this.subtitle,
    this.cta,
    this.onTap,
    this.progress,
  });

  final String title;
  final Widget subtitle;
  final String? cta;
  final VoidCallback? onTap;

  /// Thin countdown bar under the row (Early Bird window).
  final Widget? progress;

  static Widget? forPhase({
    required PresalePhase phase,
    required PresaleConfig config,
    required bool reserved,
    bool specialOfferEligible = false,
  }) {
    final price = '฿${config.priceThb}/ปี';
    return switch (phase) {
      PresalePhase.off => null,
      // Reserve phase: the full-screen post-lesson offer is enough; no strip.
      PresalePhase.reserve => null,
      PresalePhase.earlyBird => Builder(
          builder: (context) => HomeMembershipStrip(
            title: 'Pro Max Early Bird $price',
            subtitle: config.showCountdown && config.saleClosesAt != null
                ? _StripCountdown(
                    until: config.saleClosesAt!,
                    prefix: 'เหลือ',
                    doneLabel: 'หมดเขตแล้ว',
                  )
                : _stripSub('ราคาพิเศษช่วงเวลาจำกัด'),
            // Reserved learners redeem what they booked; others claim the deal.
            cta: reserved ? 'ใช้สิทธิ์' : 'รับสิทธิ์',
            onTap: () => context.push(MembershipRoutes.buy),
            progress: config.showCountdown &&
                    config.saleOpensAt != null &&
                    config.saleClosesAt != null
                ? _StripProgress(
                    opens: config.saleOpensAt!, closes: config.saleClosesAt!)
                : null,
          ),
        ),
      PresalePhase.specialOffer => specialOfferEligible
          ? Builder(
              builder: (context) => HomeMembershipStrip(
                title: 'Pro Max Special Offer $price',
                subtitle: _stripSub('ราคาพิเศษสำหรับสมาชิกใหม่'),
                cta: 'รับสิทธิ์',
                onTap: () => context.push(MembershipRoutes.buy),
              ),
            )
          : null,
      // Normal sale: Settings + the out-of-bananas sheet carry the upgrade;
      // no strip on Home.
      PresalePhase.normal => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final gold = MembershipPalette.proMax.gradient;
    return Semantics(
      button: onTap != null,
      label: title,
      child: Material(
        color: const Color(0xFF1C1B1C),
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFC99F43)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                  child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: gold,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '✦',
                    style: _text(14,
                        weight: FontWeight.w700,
                        color: MembershipColors.onAccent),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _text(13, weight: FontWeight.w700, height: 1.3),
                      ),
                      const SizedBox(height: 2),
                      subtitle,
                    ],
                  ),
                ),
                if (cta != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      gradient: gold,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      cta!,
                      style: _text(11.5,
                          weight: FontWeight.w700,
                          color: MembershipColors.onAccent),
                    ),
                  ),
                ],
              ],
                  ),
                ),
                // Edge to edge along the bottom of the strip.
                if (progress != null) progress!,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Last-day accent for the Home strip (text + bar).
const _urgent = Color(0xFFFF7A45);

/// Time left in the Early Bird window as a shrinking bar; gold, then orange
/// on the last day.
class _StripProgress extends StatelessWidget {
  const _StripProgress({required this.opens, required this.closes});

  final DateTime opens;
  final DateTime closes;

  @override
  Widget build(BuildContext context) {
    final total = closes.difference(opens);
    return _Countdown(
      until: closes,
      doneLabel: '',
      builder: (_, remaining) {
        final fraction = total.inSeconds <= 0
            ? 0.0
            : (remaining.inSeconds / total.inSeconds).clamp(0.0, 1.0).toDouble();
        final lastDay = remaining.inDays < 1;
        return SizedBox(
            height: 3,
            child: Stack(
              children: [
                const Positioned.fill(
                  child: ColoredBox(color: Color(0xFF3A352C)),
                ),
                FractionallySizedBox(
                  widthFactor: fraction,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: lastDay ? _urgent : null,
                      gradient:
                          lastDay ? null : MembershipPalette.proMax.gradient,
                    ),
                  ),
                ),
              ],
            ),
        );
      },
    );
  }
}

Widget _stripSub(String text) => Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: _text(10.5, color: _cardText),
    );

/// "เหลือ 15 วัน" → on the last day "เหลือ 5 ชม. 12 นาที" in gold.
class _StripCountdown extends StatelessWidget {
  const _StripCountdown({
    required this.until,
    required this.prefix,
    required this.doneLabel,
  });

  final DateTime until;
  final String prefix;
  final String doneLabel;

  @override
  Widget build(BuildContext context) {
    return _Countdown(
      until: until,
      doneLabel: doneLabel,
      builder: (_, remaining) {
        if (remaining == Duration.zero) return _stripSub(doneLabel);
        final lastDay = remaining.inDays < 1;
        String two(int v) => v.toString().padLeft(2, '0');
        final clock = '${two(remaining.inHours % 24)}:'
            '${two(remaining.inMinutes % 60)}:${two(remaining.inSeconds % 60)}';
        // Ticks every second: "เหลือ 15 วัน 13:05:31", last day "เหลือ 05:12:33".
        final label = lastDay
            ? '$prefix $clock'
            : '$prefix ${remaining.inDays} วัน $clock';
        return Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _text(10.5,
              weight: lastDay ? FontWeight.w700 : FontWeight.w400,
              color: lastDay ? _urgent : _cardText),
        );
      },
    );
  }
}

/// 04 · reserved, sale not open yet.
class EarlyBirdReservationCard extends StatelessWidget {
  const EarlyBirdReservationCard({super.key, required this.config});

  final PresaleConfig config;

  @override
  Widget build(BuildContext context) {
    final opens = config.saleOpensAt;
    return _DarkCard(
      border: const Color(0xFFC99F43),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '✓ EARLY BIRD RESERVED',
            style: _text(9,
                weight: FontWeight.w700,
                color: const Color(0xFFF6D46E),
                letterSpacing: 1),
          ),
          const SizedBox(height: 7),
          Text('สิทธิ์ที่จองไว้',
              style: _text(18, weight: FontWeight.w700, height: 1.3)),
          const SizedBox(height: 4),
          Text('Banana Pro Max · ราคาพิเศษ Early Bird',
              style: _text(11, color: _cardText, height: 1.6)),
          const SizedBox(height: 12),
          _PriceLine(priceThb: config.priceThb, size: 20, color: _gold),
          const SizedBox(height: 9),
          Text('จองสิทธิ์แล้ว',
              style: _text(10, color: const Color(0xFFBFBAB0))),
          if (opens != null) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.only(top: 12),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Color(0xFF6A5736))),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('เริ่มขายในอีก',
                      style: _text(11, color: _cardText, height: 1.6)),
                  const SizedBox(height: 3),
                  _Countdown(
                    until: opens,
                    doneLabel: 'เปิดขายแล้ว',
                    builder: (label, _) => Text(
                      label,
                      style: _text(19,
                          weight: FontWeight.w700, color: _gold, height: 1.3),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text('วันเปิดขาย: ${formatThaiDateTime(opens)}',
                      style: _text(9, color: _muted)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Reserve phase, not reserved yet: lets the learner reserve from Settings.
class EarlyBirdReserveEntry extends StatelessWidget {
  const EarlyBirdReserveEntry({super.key, required this.config});

  final PresaleConfig config;

  @override
  Widget build(BuildContext context) {
    return _DarkCard(
      border: const Color(0xFFC99F43),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '✦ EARLY BIRD',
            style: _text(9,
                weight: FontWeight.w700,
                color: const Color(0xFFF6D46E),
                letterSpacing: 1),
          ),
          const SizedBox(height: 7),
          Text('จองสิทธิ์ Pro Max ราคาพิเศษ',
              style: _text(18, weight: FontWeight.w700, height: 1.3)),
          const SizedBox(height: 4),
          Text('จองฟรี ยังไม่ต้องชำระเงิน',
              style: _text(11, color: _cardText, height: 1.6)),
          const SizedBox(height: 12),
          _PriceLine(priceThb: config.priceThb, size: 20, color: _gold),
          const SizedBox(height: 14),
          _GoldButton(
            label: 'จองสิทธิ์ฟรี',
            onPressed: () =>
                context.push(MembershipRoutes.offerFor('settings')),
          ),
        ],
      ),
    );
  }
}

/// 05 · Early Bird sale is open.
class EarlyBirdLaunchBanner extends StatelessWidget {
  const EarlyBirdLaunchBanner({
    super.key,
    required this.config,
    required this.reserved,
  });

  final PresaleConfig config;
  final bool reserved;

  @override
  Widget build(BuildContext context) {
    final opens = config.saleOpensAt;
    final closes = config.saleClosesAt;
    final showDeadline = config.showCountdown && closes != null;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFBD8F38)),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF29221A), Color(0xFF171719)],
          stops: [0, .72],
        ),
        boxShadow: const [
          BoxShadow(
              color: Color(0x229F6A2B), blurRadius: 24, offset: Offset(0, 9)),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: -3,
            top: -11,
            child: Text('✦', style: _text(39, color: const Color(0x66FFDA6C))),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '✦ EARLY BIRD เปิดขายแล้ว',
                style: _text(10,
                    weight: FontWeight.w700,
                    color: _goldBright,
                    letterSpacing: .8),
              ),
              const SizedBox(height: 8),
              Text(
                reserved
                    ? 'สิทธิ์ Pro Max\nของคุณพร้อมแล้ว'
                    : 'Pro Max ราคาพิเศษ\nเปิดขายแล้ว',
                style: _text(20, weight: FontWeight.w700, height: 1.3),
              ),
              const SizedBox(height: 5),
              Text(
                reserved
                    ? 'ใช้ราคาพิเศษที่คุณจองไว้'
                    : 'ราคา Early Bird ในช่วงเวลาจำกัด',
                style: _text(11, color: const Color(0xFFE8DDC7), height: 1.6),
              ),
              const SizedBox(height: 9),
              _PriceLine(
                  priceThb: config.priceThb, size: 21, color: _goldBright),
              const SizedBox(height: 12),
              if (showDeadline) ...[
                Text('เวลาใช้สิทธิ์ที่เหลือ',
                    style: _text(10, color: const Color(0xFFE8DDC7))),
                const SizedBox(height: 2),
                _Countdown(
                  until: closes,
                  doneLabel: 'หมดเขตใช้สิทธิ์',
                  builder: (label, remaining) {
                    final total = opens == null
                        ? null
                        : closes.difference(opens).inMilliseconds;
                    final fraction = total == null || total <= 0
                        ? 1.0
                        : (remaining.inMilliseconds / total).clamp(0.0, 1.0);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label,
                            style: _text(14,
                                weight: FontWeight.w700, color: _goldBright)),
                        const SizedBox(height: 7),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(5),
                          child: SizedBox(
                            height: 5,
                            child: Stack(
                              children: [
                                const Positioned.fill(
                                  child: ColoredBox(color: Color(0xFF6D5E42)),
                                ),
                                FractionallySizedBox(
                                  widthFactor: fraction,
                                  heightFactor: 1,
                                  child: const DecoratedBox(
                                    decoration: BoxDecoration(
                                      borderRadius:
                                          BorderRadius.all(Radius.circular(5)),
                                      gradient: LinearGradient(colors: [
                                        Color(0xFFFFB83E),
                                        Color(0xFFFFE28A),
                                      ]),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 6),
                Text('ใช้สิทธิ์ได้ถึง ${formatThaiDateTime(closes)}',
                    style: _text(8, color: const Color(0xFFC1B7A5))),
                const SizedBox(height: 14),
              ],
              _GoldButton(
                label: 'ใช้สิทธิ์ Pro Max',
                onPressed: () => context.push(MembershipRoutes.buy),
              ),
              const SizedBox(height: 10),
              Center(
                child: Text('ตรวจสอบรายละเอียดก่อนชำระเงิน',
                    style: _text(9, color: const Color(0xFFC1B7A5))),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 07 · normal sale: opens the Pro / Pro Max sales screen.
/// Pro Max gold (same gradient as the sales CTA) with a looping shine.
class MembershipUpgradeMenuButton extends ConsumerStatefulWidget {
  const MembershipUpgradeMenuButton({super.key, this.onTap});

  /// Defaults to pushing the sales screen. Sheets pass their own so they can
  /// close before navigating.
  final VoidCallback? onTap;

  @override
  ConsumerState<MembershipUpgradeMenuButton> createState() =>
      _MembershipUpgradeMenuButtonState();
}

class _MembershipUpgradeMenuButtonState
    extends ConsumerState<MembershipUpgradeMenuButton>
    with SingleTickerProviderStateMixin {
  static const _ink = Color(0xFF1D1D1B);
  static final _gold = MembershipPalette.proMax.gradient;

  // Kept clear of the crown + label (middle band of the tab).
  static const _stars = <MembershipShineStar>[
    (0.17, 0.17, 4.5, 0.20),
    (0.04, 0.83, 3.5, 0.60),
    (0.55, 0.85, 3.0, 0.05),
    (0.80, 0.24, 6.0, 0.45),
    (0.88, 0.74, 4.0, 0.85),
  ];

  late final AnimationController _shine = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _shine.stop();
    } else if (!_shine.isAnimating) {
      _shine.repeat();
    }
  }

  @override
  void dispose() {
    _shine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final coupon = ref.watch(inviteCouponProvider);
    final locale = ref.watch(contentLocaleProvider);
    return Semantics(
      button: true,
      label: 'อัปเกรดเป็น Pro Max ดูแพ็กเกจ Pro และ Pro Max',
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: const Color(0xFF242426),
            borderRadius: BorderRadius.circular(17),
            clipBehavior: Clip.antiAlias,
            elevation: 0,
            child: InkWell(
              onTap: widget.onTap ??
                  () => context.push(MembershipRoutes.plansFor()),
              child: SizedBox(
                height: 66,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: _ArrowTabPainter(
                            gradient: _gold,
                            shine: reduce ? null : _shine,
                            stars: _stars,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 19),
                            child: Row(
                              children: [
                                const CustomPaint(
                                  size: Size(27, 24),
                                  painter: _CrownPainter(_ink),
                                ),
                                const SizedBox(width: 12),
                                Flexible(
                                  child: Text(
                                    'อัปเกรดเป็น Pro Max',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: _text(16,
                                        weight: FontWeight.w700, color: _ink),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    // 19 px of this column sits under the arrow tip.
                    Padding(
                      padding: const EdgeInsets.only(left: 13),
                      child: SizedBox(
                        width: 52,
                        child: Center(
                          child: Container(
                            width: 35,
                            height: 35,
                            decoration: BoxDecoration(
                                gradient: _gold, shape: BoxShape.circle),
                            child: const Icon(Icons.chevron_right_rounded,
                                color: _ink, size: 26),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (coupon.active)
            Positioned(
              top: -8,
              right: 8,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF1AD),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2BD43)),
                ),
                child: Text(
                  ContentLocaleResolver.referralCouponBadge(locale),
                  style: _text(10,
                      weight: FontWeight.w700, color: const Color(0xFF503A26)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Crown from the mock's SVG (viewBox 32 × 28).
class _CrownPainter extends CustomPainter {
  const _CrownPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 32, size.height / 28);
    final crown = Path()
      ..moveTo(3, 8.5)
      ..lineTo(9, 13)
      ..lineTo(16, 4)
      ..lineTo(23, 13)
      ..lineTo(29, 8.5)
      ..lineTo(26, 23.5)
      ..lineTo(6, 23.5)
      ..close();
    canvas.drawPath(crown, Paint()..color = color);
    canvas.drawLine(
      const Offset(7, 26),
      const Offset(25, 26),
      Paint()
        ..color = color
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_CrownPainter oldDelegate) => oldDelegate.color != color;
}

/// Fills the area plus a right-pointing triangle that overhangs by 19 px.
class _ArrowTabPainter extends CustomPainter {
  _ArrowTabPainter({required this.gradient, this.shine, this.stars = const []})
      : super(repaint: shine);

  final Gradient gradient;
  final Animation<double>? shine;
  final List<MembershipShineStar> stars;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Size(size.width + 19, size.height);
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width + 19, size.height / 2)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      path,
      Paint()..shader = gradient.createShader(Offset.zero & area),
    );
    final shine = this.shine;
    if (shine == null) return;
    canvas.save();
    canvas.clipPath(path);
    paintMembershipShine(canvas, area, shine.value, stars: stars);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ArrowTabPainter oldDelegate) =>
      oldDelegate.gradient != gradient || oldDelegate.shine != shine;
}

class _DarkCard extends StatelessWidget {
  const _DarkCard({required this.child, required this.border});

  final Widget child;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1B1C),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
        boxShadow: const [
          BoxShadow(
              color: Color(0x1A795514), blurRadius: 22, offset: Offset(0, 8)),
        ],
      ),
      child: child,
    );
  }
}

class _PriceLine extends StatelessWidget {
  const _PriceLine({
    required this.priceThb,
    required this.size,
    required this.color,
  });

  final int priceThb;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(children: [
        TextSpan(text: '฿$priceThb '),
        TextSpan(
          text: '/ ปี',
          style: _text(size * .6, weight: FontWeight.w600, color: color),
        ),
      ]),
      style: _text(size, weight: FontWeight.w700, color: color),
    );
  }
}

class _GoldButton extends StatelessWidget {
  const _GoldButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment(-1, -.35),
            end: Alignment(1, .35),
            colors: [Color(0xFFFFC654), Color(0xFFFFE48D)],
          ),
        ),
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: double.infinity,
            height: 42,
            child: Center(
              child: Text(label,
                  style: _text(12,
                      weight: FontWeight.w700, color: const Color(0xFF221B10))),
            ),
          ),
        ),
      ),
    );
  }
}

/// Rebuilds every second with "N วัน HH:MM:SS" until [until].
class _Countdown extends StatefulWidget {
  const _Countdown({
    required this.until,
    required this.doneLabel,
    required this.builder,
  });

  final DateTime until;
  final String doneLabel;
  final Widget Function(String label, Duration remaining) builder;

  @override
  State<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<_Countdown> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var remaining = widget.until.difference(DateTime.now());
    if (remaining.isNegative) remaining = Duration.zero;
    return widget.builder(
      remaining == Duration.zero
          ? widget.doneLabel
          : formatPresaleCountdown(remaining),
      remaining,
    );
  }
}

String formatPresaleCountdown(Duration d) {
  String two(int v) => v.toString().padLeft(2, '0');
  final days = d.inDays;
  final h = d.inHours % 24;
  final m = d.inMinutes % 60;
  final s = d.inSeconds % 60;
  return '$days วัน ${two(h)}:${two(m)}:${two(s)}';
}

const _thaiMonths = [
  'ม.ค.', 'ก.พ.', 'มี.ค.', 'เม.ย.', 'พ.ค.', 'มิ.ย.', //
  'ก.ค.', 'ส.ค.', 'ก.ย.', 'ต.ค.', 'พ.ย.', 'ธ.ค.',
];

/// "1 พ.ย. 2569 เวลา 10:00 น." in Bangkok time.
String formatThaiDateTime(DateTime at) {
  final bkk = at.toUtc().add(const Duration(hours: 7));
  final mm = bkk.minute.toString().padLeft(2, '0');
  final hh = bkk.hour.toString().padLeft(2, '0');
  return '${bkk.day} ${_thaiMonths[bkk.month - 1]} ${bkk.year + 543} '
      'เวลา $hh:$mm น.';
}
