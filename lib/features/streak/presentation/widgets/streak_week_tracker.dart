import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/streak_week_model.dart';

class StreakWeekTracker extends StatelessWidget {
  const StreakWeekTracker({
    super.key,
    required this.slots,
    this.english = false,
  });

  final List<StreakDaySlot> slots;
  final bool english;

  static const _circleSize = 34.0;
  static const _todayCheck = Color(0xFFF57C00);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              for (final slot in slots)
                Expanded(
                  child: Text(
                    slot.dayLabel,
                    textAlign: TextAlign.center,
                    style: (english ? AppTheme.latin : AppTheme.thai)(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.mutedGray,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              for (final slot in slots)
                Expanded(
                  child: Center(
                    child: _DayCircle(slot: slot),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayCircle extends StatelessWidget {
  const _DayCircle({required this.slot});

  final StreakDaySlot slot;

  @override
  Widget build(BuildContext context) {
    final fill = !slot.isCompleted
        ? AppColors.white
        : slot.isToday
            ? StreakWeekTracker._todayCheck
            : AppColors.landingYellow;
    return Container(
      width: StreakWeekTracker._circleSize,
      height: StreakWeekTracker._circleSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fill,
        border: Border.all(
          color: slot.isCompleted ? fill : AppColors.cardBorder,
          width: 2,
        ),
      ),
      child: slot.isCompleted
          ? const CustomPaint(painter: _ThickCheckPainter())
          : null,
    );
  }
}

class _ThickCheckPainter extends CustomPainter {
  const _ThickCheckPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(size.width * 0.26, size.height * 0.52)
      ..lineTo(size.width * 0.43, size.height * 0.68)
      ..lineTo(size.width * 0.74, size.height * 0.34);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
