import 'package:flutter/material.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/theme/app_breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../journey/domain/user_level.dart';

class SettingsProfileCard extends StatelessWidget {
  const SettingsProfileCard({
    super.key,
    required this.userName,
    required this.xpBalance,
    required this.onEditName,
    required this.onChangeAvatar,
    required this.locale,
    this.savingName = false,
  });

  final String userName;
  final int xpBalance;
  final VoidCallback onEditName;
  final VoidCallback onChangeAvatar;
  final ContentLocale locale;
  final bool savingName;

  @override
  Widget build(BuildContext context) {
    final layout = SettingsLayout.of(context);
    final level = UserLevelProgress.fromTotalXp(xpBalance).level;
    final english = ContentLocaleResolver.isEnglish(locale);
    final textStyle = english ? AppTheme.latin : AppTheme.thai;
    final cardInnerWidth =
        MediaQuery.sizeOf(context).width - (layout.pagePadding * 2);
    final characterSize = cardInnerWidth * layout.profileCharacterFraction;
    final contentPad = 16.0;
    final badgeFont = layout.profileBadgeFontSize;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.journeyProfileCard,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.14),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.06),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/journey_hero_bg.webp',
              fit: BoxFit.cover,
              alignment: Alignment.center,
            ),
          ),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 2),
                  child: UserAvatar(
                    size: characterSize,
                    circular: false,
                    showShadow: false,
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      8,
                      contentPad,
                      contentPad,
                      contentPad,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        InkWell(
                          onTap: savingName ? null : onEditName,
                          borderRadius: BorderRadius.circular(8),
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  userName,
                                  style: textStyle(
                                    fontSize: layout.profileNameSize,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.landingBrown,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              if (savingName)
                                const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              else
                                Icon(
                                  Icons.edit_rounded,
                                  size: 18,
                                  color: AppColors.landingBrown.withValues(
                                    alpha: 0.55,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: layout.profileBadgeHorizontalPadding,
                              vertical: layout.isCompact ? 5 : 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.charcoal.withValues(
                                    alpha: 0.05,
                                  ),
                                  blurRadius: 4,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text.rich(
                                    TextSpan(
                                      style: textStyle(
                                        fontSize: badgeFont,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.landingBrown,
                                      ),
                                      children: [
                                        TextSpan(
                                          text: ContentLocaleResolver
                                              .settingsLevelBadge(
                                            level,
                                            locale,
                                          ),
                                        ),
                                        const TextSpan(text: ' '),
                                        TextSpan(
                                          text: '🌱',
                                          style: AppTheme.emoji(badgeFont),
                                        ),
                                        const TextSpan(text: ' '),
                                        TextSpan(
                                          text: ContentLocaleResolver
                                              .settingsTierLabel(
                                            level,
                                            locale,
                                          ),
                                          style: textStyle(
                                            fontSize: badgeFont,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.landingBrown,
                                          ),
                                        ),
                                      ],
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          ContentLocaleResolver.settingsGuestAccount(locale),
                          style: textStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.landingBrown.withValues(
                              alpha: 0.55,
                            ),
                          ),
                        ),
                        SizedBox(height: layout.isCompact ? 10 : 12),
                        SizedBox(
                          height: layout.profileButtonHeight,
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: onChangeAvatar,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.bananaYellow,
                              foregroundColor: AppColors.landingBrown,
                              elevation: 0,
                              shadowColor: Colors.transparent,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(22),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    ContentLocaleResolver.settingsChangeAvatar(
                                        locale),
                                    style: textStyle(
                                      fontSize: layout.isCompact ? 12 : 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.landingBrown,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  size: 20,
                                  color: AppColors.landingBrown,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
