import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import 'level_test_confirm_sheet.dart';

class JourneyLevelTestCard extends ConsumerWidget {
  const JourneyLevelTestCard({super.key, required this.locale});

  final ContentLocale locale;

  static const _cardFill = Color(0xFFF3EDFF);
  static const _iconFill = Color(0xFFE6DBFF);
  static const _accent = Color(0xFF7B61C8);
  static const _barFill = Color(0xFFB9A4F0);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;

    return Material(
      color: _cardFill,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: () {
          AppHaptics.selection();
          showLevelTestConfirmSheet(context, ref);
        },
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _iconFill,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.school_rounded,
                  color: _accent,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ContentLocaleResolver.englishLevelTestTitle(locale),
                      style: textStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.h2Color,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      ContentLocaleResolver.englishLevelTestSubtitle(locale),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.thai(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: AppColors.textBody,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const _MiniLevelBars(),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.mutedGray,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniLevelBars extends StatelessWidget {
  const _MiniLevelBars();

  @override
  Widget build(BuildContext context) {
    const heights = [8.0, 12.0, 16.0, 20.0];
    return SizedBox(
      height: 22,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < heights.length; i++) ...[
            if (i > 0) const SizedBox(width: 3),
            Container(
              width: 4,
              height: heights[i],
              decoration: BoxDecoration(
                color: JourneyLevelTestCard._barFill,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
