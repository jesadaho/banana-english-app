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
    this.v2 = false,
    this.speedLabel,
    this.onSpeedTap,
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
  final bool v2;
  final String? speedLabel;
  final VoidCallback? onSpeedTap;

  String _formatTime(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    if (v2) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(22, 16, 22, 12),
        child: Row(
          children: [
            Expanded(
              child: Text(
                missionTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.thai(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF2E211B),
                ),
              ),
            ),
            if (speedLabel != null && onSpeedTap != null) ...[
              Material(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: Color(0xFFEADFD3), width: 1.5),
                ),
                child: InkWell(
                  onTap: onSpeedTap,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Text(
                      speedLabel!,
                      style: AppTheme.latin(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF2E211B),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            TextButton(
              onPressed: isEndingSession ? null : onEndSession,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                minimumSize: const Size(0, 36),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                endSessionLabel,
                style: AppTheme.thai(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF8B857D),
                ),
              ),
            ),
          ],
        ),
      );
    }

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
          if (speedLabel != null && onSpeedTap != null) ...[
            Semantics(
              button: true,
              label: 'Voice speed $speedLabel',
              child: Material(
                color: AppColors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: AppColors.cardBorder),
                ),
                child: InkWell(
                  onTap: onSpeedTap,
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 8,
                    ),
                    child: Text(
                      speedLabel!,
                      style: AppTheme.latin(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.charcoal,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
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
