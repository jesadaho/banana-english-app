import 'package:flutter/material.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// Conversation-tab "Speak Today" row (inline, not floating).
class SpeakTodayCard extends StatelessWidget {
  const SpeakTodayCard({
    super.key,
    required this.locale,
    required this.onStart,
  });

  final ContentLocale locale;
  final VoidCallback onStart;

  static const _micChip = Color(0xFFFFF1C2);
  static const _micIcon = Color(0xFF8A6A18);
  static const _shadow = Color(0x142E2E2E);

  @override
  Widget build(BuildContext context) {
    final english = ContentLocaleResolver.isEnglish(locale);
    final body = english ? AppTheme.latin : AppTheme.thai;
    const radius = BorderRadius.all(Radius.circular(22));

    // Shadow lives OUTSIDE the Material: an Ink shadow is painted on the
    // Material's ink layer, which is clipped to the rounded rect → the
    // shadow got cropped at the card edges.
    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: _shadow,
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
      color: AppColors.white,
      borderRadius: radius,
      elevation: 0,
      child: InkWell(
        onTap: onStart,
        borderRadius: radius,
        child: Ink(
          decoration: const BoxDecoration(
            color: AppColors.white,
            borderRadius: radius,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: _micChip,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.mic_rounded,
                    color: _micIcon,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            ContentLocaleResolver.speakTodayCardTitle(locale),
                            style: AppTheme.latin(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.headingBrown,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text('✨', style: AppTheme.emoji(14)),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        ContentLocaleResolver.speakTodayCardSubtitle(locale),
                        style: body(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.mutedGray,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFFC4BDB4),
                  size: 26,
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }
}
