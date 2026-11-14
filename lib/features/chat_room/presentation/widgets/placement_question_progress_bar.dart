import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';

/// Full-width 20-question placement track — same chrome as scenario goals.
class PlacementQuestionProgressBar extends StatelessWidget {
  const PlacementQuestionProgressBar({
    super.key,
    required this.step,
    required this.stepMax,
    this.scores,
    this.debug,
  });

  final int step;
  final int stepMax;
  final List<int?>? scores;
  final Map<String, dynamic>? debug;

  static const _empty = Color(0xFFE8E0D4);
  static const _current = Color(0xFF70C9F5);
  static const _uneval = Color(0xFF7C3AED);

  Color _fillFor(int? score, {required bool isCurrent}) {
    if (score == 2) return AppColors.missionCompletedGreen;
    if (score == 1) return AppColors.bananaYellow;
    if (score == 0) return AppColors.charcoal;
    if (score == -1) return _uneval;
    if (isCurrent) return _current;
    return _empty;
  }

  @override
  Widget build(BuildContext context) {
    final incoming = scores ?? const <int?>[];
    final max = incoming.isNotEmpty
        ? incoming.length
        : (stepMax <= 0 ? 20 : stepMax);
    final current = step.clamp(1, max);
    final slots = [
      for (var i = 0; i < max; i++) i < incoming.length ? incoming[i] : null,
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 8,
                  child: Row(
                    children: [
                      for (var i = 0; i < max; i++) ...[
                        if (i > 0) const SizedBox(width: 2),
                        Expanded(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 280),
                            decoration: BoxDecoration(
                              color: _fillFor(
                                slots[i],
                                isCurrent: i == current - 1,
                              ),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (current > 6) ...[
                const SizedBox(width: 10),
                Text(
                  current <= 10
                      ? 'A1'
                      : current <= 20
                          ? 'A2'
                          : 'B1',
                  style: AppTheme.latin(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.charcoal,
                  ),
                ),
              ],
            ],
          ),
          if (_debugText(debug) != null) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: _unevalDebug(debug)
                    ? const Color(0xFFEDE4FF)
                    : const Color(0xFFFFF3C4),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'เหตุผลคะแนน · ${_debugText(debug)!}',
                style: AppTheme.thai(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.charcoal,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  static bool _unevalDebug(Map<String, dynamic>? debug) {
    if (debug == null) return false;
    if (debug['score'] == -1) return true;
    final status = '${debug['status'] ?? ''}';
    return debug['score'] == null &&
        (status == 'needs_review' || status == 'technical_retry');
  }

  static String? _debugText(Map<String, dynamic>? debug) {
    if (debug == null || debug.isEmpty) return null;
    final id = '${debug['questionId'] ?? ''}'.trim();
    final score = debug['score'];
    final reason = '${debug['reason'] ?? ''}'.trim();
    final parts = [
      if (id.isNotEmpty) id,
      if (score is num)
        score == -1
            ? 'ประเมินไม่ได้'
            : '$score'
      else if (_unevalDebug(debug))
        'ประเมินไม่ได้',
      if (reason.isNotEmpty) reason,
    ];
    if (parts.isEmpty) return null;
    return parts.join(' · ');
  }
}
