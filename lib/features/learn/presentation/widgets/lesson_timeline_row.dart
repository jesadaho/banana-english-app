import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import 'lesson_node_status.dart';

/// Subtle pressed background for lesson / mini-game rows in course cards.
class LessonPathPressable extends StatelessWidget {
  const LessonPathPressable({
    super.key,
    required this.child,
    this.onTap,
    this.borderRadius = const BorderRadius.all(Radius.circular(10)),
    this.padding = EdgeInsets.zero,
    this.minHeight,
  });

  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;

  /// Minimum tap-target height. Short [child] is vertically centered inside.
  final double? minHeight;

  static const _pressOverlay = Color(0x0A000000);

  @override
  Widget build(BuildContext context) {
    Widget content = child;
    if (padding != EdgeInsets.zero) {
      content = Padding(padding: padding, child: content);
    }
    if (minHeight != null) {
      // Exact height so the ink/press target matches the title slot, with
      // content vertically centered (ConstrainedBox+min alone left short
      // children top-weighted once font metrics were applied).
      content = SizedBox(
        height: minHeight,
        width: double.infinity,
        child: Align(
          alignment: Alignment.centerLeft,
          child: content,
        ),
      );
    }

    return Material(
      color: Colors.transparent,
      borderRadius: borderRadius,
      child: InkWell(
        borderRadius: borderRadius,
        splashFactory: NoSplash.splashFactory,
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed)) {
            return _pressOverlay;
          }
          return null;
        }),
        onTap: onTap,
        child: content,
      ),
    );
  }
}

/// Shared typography for lesson path list rows (Basics / Everyday / Pronunciation).
abstract final class LessonPathRowMetrics {
  /// Minimum tap / title-slot height — node is centered in this slot.
  static const lessonTitleMinHeight = 48.0;
  static const titleFontSize = 12.5;
  static const durationFontSize = 10.5;
  static const titleLineHeight = 1.4;

  /// Gap between a lesson title slot and its nested mini-game pill(s).
  static const minigameBranchTopGap = 0.0;
  static const minigameBranchChipTopPadding = 6.0;
  static const minigameBranchChipBottomPadding = 6.0;
  static const minigameBranchChipHeight = 30.0;

  /// How far the branch stem reaches up into the parent title slot so it
  /// meets the title text / node center (half of [lessonTitleMinHeight]).
  static const minigameBranchStemOverlap = lessonTitleMinHeight / 2;

  static double minigameBranchElbowY(double topGap) =>
      topGap + minigameBranchChipTopPadding + minigameBranchChipHeight / 2;

  static Color durationColor({required bool isLocked}) =>
      AppColors.charcoal.withValues(alpha: isLocked ? 0.35 : 0.48);
}

/// Lesson row chrome with a vertical timeline that stretches to the content
/// height **without** [IntrinsicHeight] (Stack sizes to the content child).
class LessonTimelineRow extends StatelessWidget {
  const LessonTimelineRow({
    super.key,
    required this.isFirst,
    required this.isLast,
    required this.status,
    required this.child,
    this.onTap,
    this.completedColor,
    this.inProgressColor,
    this.notStartedBorderColor,
    this.lineColor = const Color(0xFFD9D9D9),

    /// When set (default), ensures short rows are at least this tall and
    /// centers the status node in this title slot. Nested lesson+minigame
    /// columns should pass the same value so the node lines up with the
    /// title pressable ([LessonPathRowMetrics.lessonTitleMinHeight]).
    this.titleSlotHeight = LessonPathRowMetrics.lessonTitleMinHeight,
  });

  final bool isFirst;
  final bool isLast;
  final LessonNodeStatus status;
  final Widget child;
  final VoidCallback? onTap;
  final Color? completedColor;
  final Color? inProgressColor;
  final Color? notStartedBorderColor;
  final Color lineColor;
  final double titleSlotHeight;

  static const railWidth = 28.0;
  static const dotSize = 20.0;

  @override
  Widget build(BuildContext context) {
    final slot = titleSlotHeight;
    final dotCenterY = slot / 2;
    final dotTop = dotCenterY - dotSize / 2;

    return LessonPathPressable(
      onTap: onTap,
      child: SizedBox(
        // Short rows fill the title slot; nested lesson+minigame columns
        // grow taller via the non-positioned [child] below.
        width: double.infinity,
        child: Stack(
          children: [
            // Minimum paint height so consecutive timeline lines meet.
            SizedBox(height: slot, width: double.infinity),
            Padding(
              padding: const EdgeInsets.only(left: railWidth + 8),
              child: child,
            ),
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: railWidth,
              child: CustomPaint(
                painter: _LessonTimelinePainter(
                  isFirst: isFirst,
                  isLast: isLast,
                  lineColor: lineColor,
                  dotCenterY: dotCenterY,
                ),
              ),
            ),
            Positioned(
              left: (railWidth - dotSize) / 2,
              top: dotTop,
              child: LessonNodeStatusDot(
                status: status,
                completedColor: completedColor,
                inProgressColor: inProgressColor,
                notStartedBorderColor: notStartedBorderColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LessonTimelinePainter extends CustomPainter {
  _LessonTimelinePainter({
    required this.isFirst,
    required this.isLast,
    required this.lineColor,
    required this.dotCenterY,
  });

  final bool isFirst;
  final bool isLast;
  final Color lineColor;
  final double dotCenterY;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final x = size.width / 2;
    const halfDot = LessonTimelineRow.dotSize / 2;

    if (!isFirst) {
      canvas.drawLine(Offset(x, 0), Offset(x, dotCenterY - halfDot), paint);
    }
    if (!isLast) {
      canvas.drawLine(
        Offset(x, dotCenterY + halfDot),
        Offset(x, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LessonTimelinePainter oldDelegate) {
    return oldDelegate.isFirst != isFirst ||
        oldDelegate.isLast != isLast ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.dotCenterY != dotCenterY;
  }
}
