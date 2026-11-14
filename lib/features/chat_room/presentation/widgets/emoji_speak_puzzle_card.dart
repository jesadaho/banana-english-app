import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../domain/entities/entities.dart';

/// In-chat Emoji Speak puzzle: progress + big emoji + letter blanks / reveal.
class EmojiSpeakPuzzleCard extends StatelessWidget {
  const EmojiSpeakPuzzleCard({
    super.key,
    required this.prompt,
    required this.revealed,
    this.needsRetry = false,
    this.failCount = 0,
    this.maxFails = 2,
    this.onReveal,
  });

  final EmojiSpeakPrompt prompt;
  final bool revealed;
  final bool needsRetry;
  final int failCount;
  final int maxFails;
  final VoidCallback? onReveal;

  @override
  Widget build(BuildContext context) {
    final progress = prompt.progressLabel;
    final puzzleLine = revealed
        ? '${prompt.emoji}  ${prompt.answer}'
        : '${prompt.emoji}  ${prompt.displayHint}';
    final retriesLeft = (maxFails - failCount).clamp(0, maxFails);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.creamBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          if (progress.isNotEmpty) ...[
            Text(
              progress,
              style: AppTheme.latin(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.mutedGray,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            const Divider(height: 1, color: AppColors.cardBorder),
            const SizedBox(height: AppSpacing.md),
          ],
          Text(
            prompt.emoji,
            style: const TextStyle(fontSize: 64),
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1, color: AppColors.cardBorder),
          const SizedBox(height: AppSpacing.md),
          Text(
            puzzleLine,
            textAlign: TextAlign.center,
            style: AppTheme.latin(
              fontSize: revealed ? 22 : 18,
              fontWeight: FontWeight.w700,
              color: AppColors.charcoal,
              letterSpacing: revealed ? 0.4 : 1.1,
            ),
          ),
          if (needsRetry && !revealed) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'ยังไม่ถูก ลองอีกครั้งนะ',
              textAlign: TextAlign.center,
              style: AppTheme.thai(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.listeningRed,
              ),
            ),
            if (retriesLeft > 0)
              Text(
                'พลาดได้อีก $retriesLeft ครั้ง',
                textAlign: TextAlign.center,
                style: AppTheme.thai(
                  fontSize: 12,
                  color: AppColors.mutedGray,
                ),
              ),
          ],
          if (revealed) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              '🔊 ${prompt.answer}',
              textAlign: TextAlign.center,
              style: AppTheme.latin(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.accentGreen,
              ),
            ),
          ] else if (onReveal != null) ...[
            const SizedBox(height: AppSpacing.md),
            TextButton.icon(
              onPressed: onReveal,
              icon: const Icon(Icons.lightbulb_outline, size: 18),
              label: Text(
                'ขอเฉลย',
                style: AppTheme.thai(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.charcoal,
                minimumSize: const Size(48, 40),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
