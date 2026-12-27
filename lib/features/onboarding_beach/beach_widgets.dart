import 'package:flutter/material.dart';

import '../../core/feedback/app_haptics.dart';
import '../onboarding_v2/presentation/widgets/ov2_widgets.dart';

const beachInk = Color(0xFF191919);
const _line = Color(0xFF2A1E17);
const _blue = Color(0xFF1068B8);

TextStyle beachText(double size,
        {FontWeight weight = FontWeight.w500,
        Color color = beachInk,
        double height = 1.38}) =>
    TextStyle(
      fontFamily: 'Mitr',
      fontSize: size,
      height: height,
      fontWeight: weight,
      color: color,
    );

/// What Teacher Bee says. `*words*` are blue, `#words#` large.
class BeachBubble extends StatelessWidget {
  const BeachBubble({super.key, required this.text, required this.unit});

  final String text;

  /// One hundredth of the picture's width.
  final double unit;

  static final _marks = RegExp(r'\*([^*]+)\*|#([^#]+)#');

  @override
  Widget build(BuildContext context) {
    final style = beachText(unit * 5);
    final spans = <TextSpan>[];
    var at = 0;
    for (final m in _marks.allMatches(text)) {
      if (m.start > at) spans.add(TextSpan(text: text.substring(at, m.start)));
      spans.add(m[1] != null
          ? TextSpan(
              text: m[1],
              style: style.copyWith(color: _blue, fontWeight: FontWeight.w600))
          : TextSpan(
              text: m[2],
              style: style.copyWith(
                  color: _blue,
                  fontWeight: FontWeight.w600,
                  fontSize: unit * 6.4)));
      at = m.end;
    }
    if (at < text.length) spans.add(TextSpan(text: text.substring(at)));

    final bubble = Semantics(
      liveRegion: true,
      child: CustomPaint(
        painter: _BubblePainter(unit),
        child: Container(
          constraints: BoxConstraints(maxWidth: unit * 84),
          padding: EdgeInsets.fromLTRB(
              unit * 5.4, unit * 3.4, unit * 5.4, unit * 3.4),
          child: Text.rich(
            TextSpan(style: style, children: spans),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
    if (MediaQuery.disableAnimationsOf(context)) return bubble;
    return TweenAnimationBuilder<double>(
      key: ValueKey(text),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 280),
      builder: (_, v, child) => Opacity(
        opacity: (v * 2.4).clamp(0, 1),
        child: Transform.scale(
          scale: .7 + .3 * Curves.easeOutBack.transform(v),
          alignment: Alignment.bottomCenter,
          child: child,
        ),
      ),
      child: bubble,
    );
  }
}

class _BubblePainter extends CustomPainter {
  _BubblePainter(this.unit);

  final double unit;

  @override
  void paint(Canvas canvas, Size size) {
    final tail = unit * 2.7, x = size.width / 2;
    final path = Path.combine(
      PathOperation.union,
      Path()
        ..addRRect(RRect.fromRectAndRadius(
            Offset.zero & size, Radius.circular(unit * 6))),
      Path()
        ..moveTo(x - tail, size.height - 1)
        ..lineTo(x + tail, size.height - 1)
        ..lineTo(x, size.height + tail)
        ..close(),
    );
    canvas
      ..drawPath(path, Paint()..color = Colors.white)
      ..drawPath(
          path,
          Paint()
            ..color = _line
            ..style = PaintingStyle.stroke
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = unit * .8);
  }

  @override
  bool shouldRepaint(_BubblePainter old) => old.unit != unit;
}

/// The yellow button of the onboarding, or the white one next to it.
class BeachButton extends StatefulWidget {
  const BeachButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.white = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool white;

  @override
  State<BeachButton> createState() => _BeachButtonState();
}

class _BeachButtonState extends State<BeachButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final edge = widget.white ? const Color(0xFFD8DCE2) : Ov2Colors.buttonEdge;
    return Semantics(
      button: true,
      enabled: widget.onPressed != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onPressed == null
            ? null
            : () {
                AppHaptics.light();
                widget.onPressed!();
              },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          constraints: const BoxConstraints(minHeight: 56),
          margin: const EdgeInsets.only(bottom: 5),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          alignment: Alignment.center,
          transform: Matrix4.translationValues(0, _down ? 3 : 0, 0),
          decoration: BoxDecoration(
            color: widget.white ? Colors.white : Ov2Colors.yellow,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(color: edge, offset: Offset(0, _down ? 2 : 5)),
            ],
          ),
          child: Text(
            widget.label,
            textAlign: TextAlign.center,
            style: beachText(17, weight: FontWeight.w600, height: 1.2),
          ),
        ),
      ),
    );
  }
}

/// A quiet way on, readable over the picture.
class BeachPill extends StatelessWidget {
  const BeachPill({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          backgroundColor: const Color(0xD9FFFFFF),
          foregroundColor: beachInk,
          minimumSize: const Size(56, 44),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          shape: const StadiumBorder(),
        ),
        child: Text(label, style: beachText(15, height: 1.2)),
      );
}

class BeachCard extends StatelessWidget {
  const BeachCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(color: Color(0x1F000000), offset: Offset(0, 5)),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      );
}

/// Comes up from below when it appears.
class BeachPanel extends StatelessWidget {
  const BeachPanel({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 320),
      builder: (_, v, child) => Opacity(
        opacity: (v * 1.4).clamp(0, 1),
        child: Transform.translate(
          offset: Offset(0, 32 * (1 - Curves.easeOutBack.transform(v))),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// "Tap to high-five", over the teacher's big hand.
class BeachFiveTarget extends StatefulWidget {
  const BeachFiveTarget(
      {super.key, required this.onTap, this.label = 'แตะไฮไฟฟ์!'});

  final String label;

  final VoidCallback onTap;

  @override
  State<BeachFiveTarget> createState() => _BeachFiveTargetState();
}

class _BeachFiveTargetState extends State<BeachFiveTarget>
    with SingleTickerProviderStateMixin {
  late final _beat = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _beat.stop();
    } else if (!_beat.isAnimating) {
      _beat.repeat();
    }
  }

  @override
  void dispose() {
    _beat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: widget.label,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedBuilder(
            animation: _beat,
            builder: (_, __) => Stack(
              fit: StackFit.expand,
              clipBehavior: Clip.none,
              children: [
                Opacity(
                  opacity: 1 - _beat.value,
                  child: Transform.scale(
                    scale: .7 + .55 * _beat.value,
                    child: const DecoratedBox(
                      decoration: ShapeDecoration(
                        shape: CircleBorder(
                            side: BorderSide(color: Colors.white, width: 4)),
                      ),
                    ),
                  ),
                ),
                Align(
                  alignment: const Alignment(0, 1.25),
                  child: Transform.translate(
                    offset: Offset(0, -6 * (1 - (2 * _beat.value - 1).abs())),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 8),
                      decoration: const ShapeDecoration(
                          color: _line, shape: StadiumBorder()),
                      child: Text(widget.label,
                          style:
                              beachText(16, color: Colors.white, height: 1.2)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
