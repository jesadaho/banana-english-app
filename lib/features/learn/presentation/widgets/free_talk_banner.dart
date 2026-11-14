import 'package:flutter/material.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

class FreeTalkBanner extends StatelessWidget {
  const FreeTalkBanner({
    super.key,
    required this.locale,
    required this.onStart,
  });

  final ContentLocale locale;
  final VoidCallback onStart;

  static const _teacherHeight = 151.0; // 10% shorter than original 168.

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    const radius = BorderRadius.all(Radius.circular(24));

    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: AppColors.journeyProfileCard,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onStart,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const ColoredBox(
                  color: AppColors.bananaYellow,
                  child: SizedBox(width: 7),
                ),
                Expanded(
                  child: Stack(
                    children: [
                      // Painted into the Material's ink layer rather than as a plain
                      // child, so the tap ripple still shows over the artwork. The
                      // Material colour underneath stands in if the image is missing.
                      Positioned.fill(
                        child: Ink.image(
                          image: const AssetImage(
                            AppConstants.freeTalkHeroBgAsset,
                          ),
                          fit: BoxFit.cover,
                          alignment: Alignment.center,
                        ),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 32,
                                        height: 32,
                                        alignment: Alignment.center,
                                        decoration: const BoxDecoration(
                                          color: AppColors.bananaYellow,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.chat_bubble_rounded,
                                          size: 18,
                                          color: AppColors.white,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          ContentLocaleResolver
                                              .freeTalkBannerTitle(
                                            locale,
                                          ),
                                          style: textStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.headingBrown,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    ContentLocaleResolver.freeTalkBannerBody(
                                      locale,
                                    ),
                                    style: textStyle(
                                      fontSize: 13,
                                      height: 1.35,
                                      color: AppColors.headingBrown.withValues(
                                        alpha: 0.7,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 11),
                                  const Spacer(),
                                  Align(
                                    alignment: Alignment.bottomLeft,
                                    child: Material(
                                      color: AppColors.bananaYellow,
                                      borderRadius: BorderRadius.circular(99),
                                      child: InkWell(
                                        onTap: onStart,
                                        borderRadius: BorderRadius.circular(99),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 18,
                                            vertical: 9,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                ContentLocaleResolver
                                                    .freeTalkBannerCta(
                                                  locale,
                                                ),
                                                textAlign: TextAlign.center,
                                                style: textStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w800,
                                                  color: AppColors.charcoal,
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              const Icon(
                                                Icons.chevron_right_rounded,
                                                size: 20,
                                                color: AppColors.charcoal,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Align(
                            alignment: Alignment.bottomRight,
                            child: Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: Image.asset(
                                AppConstants.freeTalkTeacherAsset,
                                height: _teacherHeight,
                                fit: BoxFit.contain,
                                alignment: Alignment.bottomCenter,
                                errorBuilder: (_, __, ___) => Text(
                                  '🍌',
                                  style: AppTheme.emoji(72),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
