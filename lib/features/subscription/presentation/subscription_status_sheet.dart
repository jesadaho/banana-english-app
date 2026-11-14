import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../membership/presentation/membership_theme.dart';
import '../../../domain/entities/entities.dart';

Future<void> showSubscriptionStatusSheet(
  BuildContext context,
  SubscriptionStatus subscription,
) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => SubscriptionStatusSheet(subscription: subscription),
  );
}

class SubscriptionStatusSheet extends StatelessWidget {
  const SubscriptionStatusSheet({super.key, required this.subscription});

  final SubscriptionStatus subscription;

  @override
  Widget build(BuildContext context) {
    final proMax = subscription.tier == SubscriptionTier.proMax;
    // Both tiers: black header. Pro Max accents in gold, Pro in sales blue.
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(24, 16, 24, 28),
            decoration: const BoxDecoration(
              color: _proMaxBlack,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _proMaxMuted.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 22),
                _TierMedal(proMax: proMax),
                const SizedBox(height: 12),
                _TierTitle(proMax: proMax),
                if (subscription.expiresAt != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'ใช้ได้ถึง ${_formatDate(subscription.expiresAt!)}',
                    style: AppTheme.thai(fontSize: 14, color: _proMaxInk),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  'ขอบคุณที่สนับสนุน Banana English',
                  style: AppTheme.thai(fontSize: 13, color: _proMaxMuted),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              16 + MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              children: [
                for (final item in _benefits(proMax)) ...[
                  _BenefitRow(item: item, proMax: proMax),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _formatDate(DateTime date) {
    const months = [
      'ม.ค.',
      'ก.พ.',
      'มี.ค.',
      'เม.ย.',
      'พ.ค.',
      'มิ.ย.',
      'ก.ค.',
      'ส.ค.',
      'ก.ย.',
      'ต.ค.',
      'พ.ย.',
      'ธ.ค.',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}

class _Benefit {
  const _Benefit(this.title, this.detail, this.icon);
  final String title;
  final String detail;
  final IconData icon;
}

const _proMaxBlack = Color(0xFF171717);
const _proMaxYellow = Color(0xFFF5CE47);
const _proMaxInk = Color(0xFFFAF8F2);
const _proMaxMuted = Color(0xFFB5B5AD);
const _proAccent = Color(0xFF71ADFF);
const _proInk = Color(0xFF1E2C41);
const _proGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF6386FF), Color(0xFF64BAFF), Color(0xFF80F0EC)],
);

const _proMaxGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFFFFB84D), Color(0xFFFFDC63), Color(0xFFFFF09B)],
);

/// 72px medal: Pro = blue gradient + wizard hat; Pro Max = gold gradient +
/// crown with the same looping shine as the upgrade button.
class _TierMedal extends StatefulWidget {
  const _TierMedal({required this.proMax});

  final bool proMax;

  @override
  State<_TierMedal> createState() => _TierMedalState();
}

class _TierMedalState extends State<_TierMedal>
    with SingleTickerProviderStateMixin {
  static const _stars = <MembershipShineStar>[
    (0.22, 0.24, 4.0, 0.15),
    (0.80, 0.30, 3.0, 0.55),
    (0.72, 0.80, 3.5, 0.85),
  ];

  late final AnimationController _shine = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!widget.proMax || reduce) {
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
    final proMax = widget.proMax;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return SizedBox(
      width: 72,
      height: 72,
      child: ClipOval(
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: proMax ? _proMaxGradient : _proGradient,
              ),
            ),
            Center(
              child: proMax
                  ? const _CrownIcon(color: _proMaxBlack, size: 36)
                  : const _WizardHatIcon(color: _proInk, size: 38),
            ),
            if (proMax && !reduce)
              RepaintBoundary(
                child: CustomPaint(painter: _MedalShinePainter(_shine, _stars)),
              ),
          ],
        ),
      ),
    );
  }
}

class _MedalShinePainter extends CustomPainter {
  _MedalShinePainter(this.animation, this.stars) : super(repaint: animation);

  final Animation<double> animation;
  final List<MembershipShineStar> stars;

  @override
  void paint(Canvas canvas, Size size) =>
      paintMembershipShine(canvas, size, animation.value, stars: stars);

  @override
  bool shouldRepaint(covariant _MedalShinePainter oldDelegate) =>
      oldDelegate.animation != animation;
}

/// "PRO MAX" filled with the gold gradient, "PRO" with the Pro sales gradient.
class _TierTitle extends StatelessWidget {
  const _TierTitle({required this.proMax});

  final bool proMax;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      proMax ? 'PRO MAX' : 'PRO',
      style: AppTheme.latin(
        fontSize: 28,
        fontWeight: FontWeight.w800,
        color: Colors.white,
      ),
    );
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) =>
          (proMax ? _proMaxGradient : _proGradient).createShader(bounds),
      child: text,
    );
  }
}

List<_Benefit> _benefits(bool proMax) => [
      if (proMax)
        const _Benefit(
          'Unlimited lessons',
          'เรียนได้ไม่จำกัด ไม่ต้องใช้กล้วย',
          Icons.all_inclusive_rounded,
        )
      else
        const _Benefit(
          'More bananas',
          'เก็บได้สูงสุด 25 ลูก · เติม 1 ลูกทุก 1 ชม.',
          Icons.spa_rounded,
        ),
      const _Benefit('No ads', 'ไม่มีโฆษณาคั่น', Icons.block_rounded),
      const _Benefit(
          'Story', 'วิดีโอแอนิเมชันเรื่องสั้น', Icons.menu_book_outlined),
      if (proMax)
        const _Benefit(
          'Auto translate',
          'แปลซับ Live Talk เป็นไทยอัตโนมัติ',
          Icons.translate_rounded,
        ),
    ];

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({required this.item, required this.proMax});

  final _Benefit item;
  final bool proMax;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _proMaxBlack,
            shape: BoxShape.circle,
          ),
          child: Icon(
            item.icon,
            color: proMax ? _proMaxYellow : _proAccent,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title,
                style: AppTheme.latin(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.charcoal,
                ),
              ),
              Text(
                item.detail,
                style:
                    AppTheme.thai(fontSize: 13, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CrownIcon extends StatelessWidget {
  const _CrownIcon({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _CrownPainter(color),
    );
  }
}

class _CrownPainter extends CustomPainter {
  const _CrownPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..strokeJoin = StrokeJoin.round;

    final crown = Path()
      ..moveTo(w * 0.10, h * 0.78)
      ..lineTo(w * 0.08, h * 0.38)
      ..lineTo(w * 0.28, h * 0.52)
      ..lineTo(w * 0.50, h * 0.18)
      ..lineTo(w * 0.72, h * 0.52)
      ..lineTo(w * 0.92, h * 0.38)
      ..lineTo(w * 0.90, h * 0.78)
      ..close();
    canvas.drawPath(crown, paint);

    final band = RRect.fromLTRBR(
      w * 0.10,
      h * 0.76,
      w * 0.90,
      h * 0.90,
      Radius.circular(w * 0.06),
    );
    canvas.drawRRect(band, paint);

    canvas.drawCircle(Offset(w * 0.50, h * 0.16), w * 0.07, paint);
    canvas.drawCircle(Offset(w * 0.08, h * 0.36), w * 0.055, paint);
    canvas.drawCircle(Offset(w * 0.92, h * 0.36), w * 0.055, paint);
  }

  @override
  bool shouldRepaint(covariant _CrownPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Pro mark: a one-colour wizard hat (pairs with Pro Max's crown and the
/// wizard banana on the Pro sales screen). The star is cut out so the medal
/// gradient shows through.
class _WizardHatIcon extends StatelessWidget {
  const _WizardHatIcon({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _WizardHatPainter(color),
    );
  }
}

class _WizardHatPainter extends CustomPainter {
  const _WizardHatPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.saveLayer(Offset.zero & size, Paint());
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final cone = Path()
      ..moveTo(w * 0.50, h * 0.07)
      ..cubicTo(w * 0.58, h * 0.22, w * 0.65, h * 0.42, w * 0.70, h * 0.65)
      ..lineTo(w * 0.30, h * 0.65)
      ..cubicTo(w * 0.35, h * 0.42, w * 0.42, h * 0.22, w * 0.50, h * 0.07)
      ..close();
    canvas.drawPath(cone, paint);

    canvas.drawOval(
      Rect.fromLTRB(w * 0.12, h * 0.62, w * 0.88, h * 0.80),
      paint,
    );

    // Star cut-out.
    final star = Path();
    const points = 5;
    final c = Offset(w * 0.50, h * 0.40);
    final outer = w * 0.105;
    final inner = outer * 0.45;
    for (var i = 0; i < points * 2; i++) {
      final r = i.isEven ? outer : inner;
      final a = -math.pi / 2 + i * math.pi / points;
      final p = Offset(c.dx + r * math.cos(a), c.dy + r * math.sin(a));
      i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
    }
    star.close();
    canvas.drawPath(star, Paint()..blendMode = BlendMode.clear);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _WizardHatPainter oldDelegate) =>
      oldDelegate.color != color;
}
