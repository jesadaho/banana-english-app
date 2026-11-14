import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';

class ChatSceneHeader extends StatelessWidget {
  const ChatSceneHeader({
    super.key,
    required this.missionTitle,
    this.remainingTime,
    this.turnLabel,
    this.checkpointLabel,
    this.onMissionTap,
    this.onHistoryTap,
    this.onEndSession,
    this.endSessionLabel = 'จบการสนทนา',
    this.isEndingSession = false,
  });

  final String missionTitle;
  final Duration? remainingTime;
  final String? turnLabel;
  final String? checkpointLabel;
  final VoidCallback? onMissionTap;
  final VoidCallback? onHistoryTap;
  final VoidCallback? onEndSession;
  final String endSessionLabel;
  final bool isEndingSession;

  String _formatTime(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              missionTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.thai(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.charcoal,
              ),
            ),
          ),
          if (onMissionTap != null)
            IconButton(
              tooltip: 'ดูภารกิจ',
              onPressed: onMissionTap,
              icon: const Icon(Icons.info_outline_rounded, size: 20),
              style: IconButton.styleFrom(
                backgroundColor: AppColors.white,
                foregroundColor: AppColors.charcoal,
                minimumSize: const Size(40, 40),
                shape: const CircleBorder(
                  side: BorderSide(color: AppColors.cardBorder),
                ),
              ),
            ),
          if (onHistoryTap != null)
            IconButton(
              tooltip: 'ประวัติแชท',
              onPressed: isEndingSession ? null : onHistoryTap,
              icon: const Icon(Icons.history_rounded, size: 20),
              style: IconButton.styleFrom(
                backgroundColor: AppColors.white,
                foregroundColor: AppColors.charcoal,
                disabledForegroundColor:
                    AppColors.mutedGray.withValues(alpha: 0.45),
                minimumSize: const Size(40, 40),
                shape: const CircleBorder(
                  side: BorderSide(color: AppColors.cardBorder),
                ),
              ),
            ),
          if (onEndSession != null)
            TextButton(
              onPressed: isEndingSession ? null : onEndSession,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                ),
                minimumSize: const Size(0, 36),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                endSessionLabel,
                style: AppTheme.thai(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.mutedGray,
                ),
              ),
            ),
          if (remainingTime != null) ...[
            const SizedBox(width: AppSpacing.xs),
            _HeaderPill(
              child: Text(
                _formatTime(remainingTime!),
                style: AppTheme.latin(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.charcoal,
                ),
              ),
            ),
          ],
          if (turnLabel != null) ...[
            const SizedBox(width: AppSpacing.xs),
            _HeaderPill(child: Text(turnLabel!)),
          ],
          if (checkpointLabel != null) ...[
            const SizedBox(width: AppSpacing.xs),
            _HeaderPill(child: Text('✓ $checkpointLabel')),
          ],
        ],
      ),
    );
  }
}

class _HeaderPill extends StatelessWidget {
  const _HeaderPill({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: child,
    );
  }
}
