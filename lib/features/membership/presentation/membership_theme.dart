import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_fonts.dart';

/// Dark membership edition from `subscription-overview.html`.
/// Pro Max = gold, Pro = premium blue. Only used on membership screens.
enum MembershipPlan { pro, proMax }

@immutable
class MembershipPalette {
  const MembershipPalette({
    required this.accent,
    required this.tint,
    required this.glow,
    required this.gradient,
  });

  final Color accent;
  final Color tint;
  final Color glow;
  final LinearGradient gradient;

  static const proMax = MembershipPalette(
    accent: Color(0xFFF5CA62),
    tint: Color(0xFF302A1E),
    glow: Color(0xFFFFCD4C),
    gradient: LinearGradient(
      begin: Alignment(-0.94, -0.34),
      end: Alignment(0.94, 0.34),
      colors: [Color(0xFFFFB84D), Color(0xFFFFDC63), Color(0xFFFFF09B)],
      stops: [0, 0.48, 1],
    ),
  );

  static const pro = MembershipPalette(
    accent: Color(0xFF71ADFF),
    tint: Color(0xFF1E2C41),
    glow: Color(0xFF41A3FF),
    gradient: LinearGradient(
      begin: Alignment(-0.94, -0.34),
      end: Alignment(0.94, 0.34),
      colors: [Color(0xFF6386FF), Color(0xFF64BAFF), Color(0xFF80F0EC)],
      stops: [0, 0.48, 1],
    ),
  );

  static MembershipPalette of(MembershipPlan plan) =>
      plan == MembershipPlan.pro ? pro : proMax;
}

abstract final class MembershipColors {
  static const background = Color(0xFF17181C);
  static const surface = Color(0xFF202126);
  static const line = Color(0xFF38383E);
  static const text = Color(0xFFF5F5F7);
  static const muted = Color(0xFFAAA9AF);
  static const secondary = Color(0xFFC6C5CA);
  static const onAccent = Color(0xFF101318);
  static const earlyInvite = Color(0xFFFFDF82);
  static const earlyProduct = Color(0xFFFFDB74);
  static const earlySub = Color(0xFFBDB9B1);
  static const earlyPrice = Color(0xFFFFDA68);
  static const earlyLimited = Color(0xFFFFDC75);
}

/// Mock is drawn on a 350 px phone; scale type a little for real devices.
const double _scale = 1.1;

TextStyle membershipText(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = MembershipColors.text,
  double? height,
  double? letterSpacing,
}) {
  return TextStyle(
    fontFamily: AppFonts.thai,
    fontFamilyFallback: const [AppFonts.latin],
    fontSize: size * _scale,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );
}

/// Radial gold glow over the dark background (`.phone` in the mock).
BoxDecoration membershipBackground(MembershipPalette palette) {
  return BoxDecoration(
    color: MembershipColors.background,
    gradient: RadialGradient(
      center: const Alignment(0.6, -1),
      radius: 0.9,
      colors: [
        palette.glow.withValues(alpha: 0.13),
        MembershipColors.background.withValues(alpha: 0),
      ],
      stops: const [0, 0.5],
    ),
  );
}

/// Text painted with the plan gradient (`.price`, `.plan-title`).
class GradientText extends StatelessWidget {
  const GradientText(this.text,
      {super.key, required this.style, required this.gradient, this.textAlign});

  final String text;
  final TextStyle style;
  final Gradient gradient;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => gradient.createShader(bounds),
      child: Text(text, style: style, textAlign: textAlign),
    );
  }
}

/// Full-width gradient CTA (`.phone .primary`).
///
/// [priceTag] pins a small price badge on the top-right edge.
/// [sparkle] adds a looping light sweep + twinkling stars (Pro Max).
class MembershipPrimaryButton extends StatefulWidget {
  const MembershipPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.palette = MembershipPalette.proMax,
    this.loading = false,
    this.priceTag,
    this.sparkle = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final MembershipPalette palette;
  final bool loading;
  final String? priceTag;
  final bool sparkle;

  @override
  State<MembershipPrimaryButton> createState() =>
      _MembershipPrimaryButtonState();
}

class _MembershipPrimaryButtonState extends State<MembershipPrimaryButton>
    with SingleTickerProviderStateMixin {
  static const _fade = Duration(milliseconds: 220);

  late final AnimationController _shine = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  );

  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  bool get _shineOn => widget.sparkle && !_reduceMotion;

  void _syncShine() {
    if (_shineOn) {
      if (!_shine.isAnimating) _shine.repeat();
    } else if (_shine.isAnimating) {
      // Let the layer fade out before freezing it.
      Future.delayed(_fade, () {
        if (mounted && !_shineOn) _shine.stop();
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncShine();
  }

  @override
  void didUpdateWidget(covariant MembershipPrimaryButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncShine();
  }

  @override
  void dispose() {
    _shine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final loading = widget.loading;
    final enabled = widget.onPressed != null && !loading;
    final duration = _reduceMotion ? Duration.zero : _fade;
    final tag = widget.priceTag;

    Widget fadeSwitch(Widget child) => AnimatedSwitcher(
          duration: duration,
          switchInCurve: Curves.easeOut,
          switchOutCurve: Curves.easeOut,
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [...previous, if (current != null) current],
          ),
          child: child,
        );

    final button = AnimatedContainer(
      duration: duration,
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        gradient: palette.gradient,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x38FFFFFF)),
        boxShadow: [
          BoxShadow(
            color: palette.glow.withValues(alpha: 0.19),
            blurRadius: 23,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedOpacity(
                duration: duration,
                opacity: _shineOn ? 1 : 0,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _CtaShinePainter(_shine),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: enabled ? widget.onPressed : null,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
                child: Center(
                  child: fadeSwitch(
                    loading
                        ? const SizedBox(
                            key: ValueKey('membership-cta-loading'),
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: MembershipColors.onAccent,
                            ),
                          )
                        : Text(
                            widget.label,
                            key: ValueKey(widget.label),
                            textAlign: TextAlign.center,
                            style: membershipText(14,
                                weight: FontWeight.w700,
                                color: MembershipColors.onAccent),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return Opacity(
      opacity: enabled || loading ? 1 : 0.6,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          button,
          if (tag != null)
            Positioned(
              top: -11,
              right: 14,
              child: IgnorePointer(
                child: fadeSwitch(
                  _PriceTag(
                    key: ValueKey((tag, palette)),
                    text: tag,
                    palette: palette,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PriceTag extends StatelessWidget {
  const _PriceTag({super.key, required this.text, required this.palette});

  final String text;
  final MembershipPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: MembershipColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: palette.accent, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        text,
        style: membershipText(11.5, weight: FontWeight.w800, color: palette.accent),
      ),
    );
  }
}

/// Diagonal light sweep + small twinkling 4-point stars.
class _CtaShinePainter extends CustomPainter {
  _CtaShinePainter(this.animation) : super(repaint: animation);

  final Animation<double> animation;

  // (x, y) as fractions of the button, star radius, twinkle phase.
  static const _stars = <MembershipShineStar>[
    (0.06, 0.32, 6.5, 0.00),
    (0.12, 0.70, 4.5, 0.40),
    (0.20, 0.26, 3.2, 0.72),
    (0.86, 0.30, 5.5, 0.55),
    (0.93, 0.68, 4.0, 0.15),
    (0.79, 0.74, 3.0, 0.85),
  ];

  @override
  void paint(Canvas canvas, Size size) =>
      paintMembershipShine(canvas, size, animation.value, stars: _stars);

  @override
  bool shouldRepaint(covariant _CtaShinePainter oldDelegate) =>
      oldDelegate.animation != animation;
}

/// Star = (x, y) as fractions of the area, radius, twinkle phase.
typedef MembershipShineStar = (double, double, double, double);

/// Light sweep + twinkling stars for loop progress [t] (0–1).
/// Shared by the sales CTA and the Settings upgrade button.
void paintMembershipShine(
  Canvas canvas,
  Size size,
  double t, {
  required List<MembershipShineStar> stars,
}) {
  {
    final w = size.width;
    final h = size.height;

    // Light sweep runs in the first ~40% of each loop, then rests.
    const sweepEnd = 0.4;
    if (t < sweepEnd) {
      final p = Curves.easeInOut.transform(t / sweepEnd);
      final slant = h * 0.6;
      void band(double center, double width, double alpha) {
        final x0 = center - width / 2;
        final path = Path()
          ..moveTo(x0 + slant, 0)
          ..lineTo(x0 + width + slant, 0)
          ..lineTo(x0 + width, h)
          ..lineTo(x0, h)
          ..close();
        final paint = Paint()
          ..shader = LinearGradient(
            colors: [
              Colors.white.withValues(alpha: 0),
              Colors.white.withValues(alpha: alpha),
              Colors.white.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromLTWH(x0, 0, width + slant, h));
        canvas.drawPath(path, paint);
      }

      final cx = -0.35 * w + p * 1.7 * w;
      band(cx, w * 0.20, 0.55);
      band(cx - w * 0.16, w * 0.06, 0.35);
    }

    // Stars: each one twinkles for half of its own cycle.
    for (final (fx, fy, r, phase) in stars) {
      final local = (t * 2 + phase) % 1.0;
      if (local > 0.5) continue;
      final a = math.sin(math.pi * local / 0.5);
      final radius = r * (0.45 + 0.55 * a);
      final c = Offset(fx * w, fy * h);
      canvas.drawCircle(
        c,
        radius * 0.9,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.35 * a)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
      final k = radius * 0.22;
      final star = Path()
        ..moveTo(c.dx, c.dy - radius)
        ..quadraticBezierTo(c.dx + k, c.dy - k, c.dx + radius, c.dy)
        ..quadraticBezierTo(c.dx + k, c.dy + k, c.dx, c.dy + radius)
        ..quadraticBezierTo(c.dx - k, c.dy + k, c.dx - radius, c.dy)
        ..quadraticBezierTo(c.dx - k, c.dy - k, c.dx, c.dy - radius)
        ..close();
      canvas.drawPath(
        star,
        Paint()..color = Colors.white.withValues(alpha: 0.95 * a),
      );
    }
  }
}
