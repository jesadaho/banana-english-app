import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/streak_day_copy.dart';
import 'streak_v4_scene.dart';

const streakShareBrandAsset = '$streakV4AssetRoot/brand-banana.webp';

/// Still 9:16 card used for Stories / LINE / native share. Same scene as the
/// Streak page, with the count on top and a small Banana English badge.
class StreakShareCard extends StatelessWidget {
  const StreakShareCard({
    super.key,
    required this.streakDays,
    this.locale = ContentLocale.th,
  });

  final int streakDays;
  final ContentLocale locale;

  /// Every image the card paints, for precaching before capture.
  static List<String> assetsFor(int streakDays) {
    final look = streakV4LookFor(streakDays);
    return [
      '$streakV4AssetRoot/land.webp',
      '$streakV4AssetRoot/base.webp',
      look.treeAsset,
      streakShareBrandAsset,
      if (look.capybara) streakV4CapyAsset,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final look = streakV4LookFor(streakDays);
    final copy = streakDayCopyFor(streakDays);
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final ink = look.night ? const Color(0xFFFFF6D4) : const Color(0xFF33251E);

    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final h = c.maxHeight;
        final treeW = w * look.treeWidth;
        return Stack(
          fit: StackFit.expand,
          children: [
            StreakV4Backdrop(look: look),
            Positioned(
              left: (w - treeW) / 2,
              width: treeW,
              bottom: h * StreakV4Layout.treeBottom,
              child: Image.asset(look.treeAsset, fit: BoxFit.contain),
            ),
            if (look.capybara)
              Positioned(
                left: w * .64,
                width: w * .27,
                bottom: h * StreakV4Layout.capyBottom,
                child: Image.asset(streakV4CapyAsset, fit: BoxFit.contain),
              ),
            Positioned(
              left: 0,
              right: 0,
              top: h * .07,
              child: Column(
                children: [
                  Text(
                    '$streakDays',
                    style: TextStyle(
                      fontFamily: 'LilitaOne',
                      fontSize: w * .26,
                      height: .99,
                      color: ink,
                    ),
                  ),
                  Text(
                    ContentLocaleResolver.streakDaysLabel(locale),
                    style: textStyle(
                      fontSize: w * .055,
                      fontWeight: FontWeight.w700,
                      color: ink,
                    ),
                  ),
                  SizedBox(height: w * .035),
                  Container(
                    constraints: BoxConstraints(maxWidth: w * .86),
                    padding: EdgeInsets.symmetric(
                      horizontal: w * .05,
                      vertical: w * .022,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xF7FFFDF9),
                      borderRadius: BorderRadius.circular(w * .05),
                    ),
                    child: Text(
                      copy.titleFor(english: en),
                      textAlign: TextAlign.center,
                      style: textStyle(
                        fontSize: math.min(18, w * .046),
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF33251E),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Small brand badge at the bottom.
            Positioned(
              left: 0,
              right: 0,
              bottom: h * .045,
              child: Center(
                child: Container(
                  padding: EdgeInsets.fromLTRB(
                    w * .025,
                    w * .018,
                    w * .04,
                    w * .018,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xF2FFFDF9),
                    borderRadius: BorderRadius.circular(99),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1A432716),
                        blurRadius: 10,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(streakShareBrandAsset, height: w * .065),
                      SizedBox(width: w * .02),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Banana English',
                            style: AppTheme.latin(
                              fontSize: w * .036,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF33251E),
                              height: 1.1,
                            ),
                          ),
                          Text(
                            ContentLocaleResolver.streakShareTagline(locale),
                            style: textStyle(
                              fontSize: w * .026,
                              color: const Color(0xFF7A6A5C),
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
