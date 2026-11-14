import 'package:flutter/material.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../domain/entities/entities.dart';
import '../../../chat_room/presentation/widgets/chat_history_sheet.dart';

class ViewConversationTile extends StatelessWidget {
  const ViewConversationTile({
    super.key,
    required this.turns,
    required this.locale,
  });

  final List<ChatTurn> turns;
  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: turns.isEmpty
            ? null
            : () {
                showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => ChatHistorySheet(turns: turns),
                );
              },
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 14,
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF3FF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.forum_outlined,
                    color: Color(0xFF5B8DEF),
                    size: 22,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ContentLocaleResolver.viewConversationTitle(locale),
                        style: AppTheme.latin(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.landingBrown,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        ContentLocaleResolver.viewConversationSubtitle(locale),
                        style: AppTheme.latin(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.mutedGray,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.mutedGray.withValues(alpha: 0.8),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
