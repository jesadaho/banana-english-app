import 'package:flutter/material.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/theme/app_breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';

/// Promo card inviting users to the Banana English LINE Open Chat community.
class SettingsCommunityCard extends StatelessWidget {
  const SettingsCommunityCard({
    super.key,
    required this.locale,
    required this.onJoin,
  });

  final ContentLocale locale;
  final VoidCallback onJoin;

  static const _lineOpenChatAsset = 'assets/images/settings/line_open_chat.webp';

  @override
  Widget build(BuildContext context) {
    final layout = SettingsLayout.of(context);
    final english = ContentLocaleResolver.isEnglish(locale);
    final textStyle = english ? AppTheme.latin : AppTheme.thai;
    final pad = layout.cardPadding;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(pad),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  _lineOpenChatAsset,
                  width: 28,
                  height: 28,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  ContentLocaleResolver.settingsCommunityTitle(locale),
                  style: textStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.landingBrown,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            ContentLocaleResolver.settingsCommunitySubtitle(locale),
            style: textStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.mutedGray,
              height: 1.35,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onJoin,
              borderRadius: BorderRadius.circular(14),
              child: Ink(
                height: 48,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.lineOpenChatTeal,
                      AppColors.lineOpenChatGreen,
                    ],
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Image.asset(
                        _lineOpenChatAsset,
                        width: 20,
                        height: 20,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        ContentLocaleResolver.settingsCommunityCta(locale),
                        style: textStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
