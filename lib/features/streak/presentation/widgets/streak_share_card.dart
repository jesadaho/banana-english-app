import 'package:flutter/material.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/speaking_tree_stage.dart';
import '../../domain/streak_day_copy.dart';

const _frameAlignment = Alignment(0, 0.12);

/// Still 9:16 card used for Stories / LINE / native share.
class StreakShareCard extends StatelessWidget {
  const StreakShareCard({
    super.key,
    required this.streakDays,
    this.locale = ContentLocale.th,
  });

  final int streakDays;
  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    final stage = speakingTreeStageFor(streakDays);
    final copy = streakDayCopyFor(streakDays);
    final isEn = ContentLocaleResolver.isEnglish(locale);
    final daysLabel = ContentLocaleResolver.streakDaysLabel(locale);
    final labelStyle = isEn ? AppTheme.latin : AppTheme.thai;
    final size = MediaQuery.sizeOf(context);
    final lift = size.height * stage.treeLiftFactor;

    return ColoredBox(
      color: const Color(0xFFF7E9C8),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            stage.sceneAsset(streakDays),
            fit: BoxFit.cover,
            alignment: _frameAlignment,
          ),
          Transform.translate(
            offset: Offset(0, -lift),
            child: Image.asset(
              stage.treeAsset,
              fit: BoxFit.cover,
              alignment: _frameAlignment,
            ),
          ),
          if (stage.characterAsset != null)
            _ShareCharacter(
              asset: stage.characterAsset!,
              stageDay: stage.milestoneDay,
              liftFactor: stage.treeLiftFactor,
            ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x33000000),
                  Color(0x00000000),
                  Color(0x660E1A22),
                ],
                stops: [0, 0.45, 1],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 56, 28, 36),
            child: Column(
              children: [
                Text(
                  '$streakDays',
                  style: AppTheme.latin(
                    fontSize: 92,
                    height: 0.9,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ).copyWith(
                    shadows: const [
                      Shadow(blurRadius: 18, color: Color(0x55000000)),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  daysLabel,
                  style: labelStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ).copyWith(
                    shadows: const [
                      Shadow(blurRadius: 12, color: Color(0x66000000)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Text(
                    copy.titleFor(english: isEn),
                    textAlign: TextAlign.center,
                    style: labelStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.charcoal,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  'Banana English',
                  style: AppTheme.latin(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ).copyWith(
                    shadows: const [
                      Shadow(blurRadius: 10, color: Color(0x66000000)),
                    ],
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

class _ShareCharacter extends StatelessWidget {
  const _ShareCharacter({
    required this.asset,
    required this.stageDay,
    required this.liftFactor,
  });

  final String asset;
  final int stageDay;
  final double liftFactor;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final baseBottom = stageDay == 14 ? 0.38 : 0.25;
    return Positioned(
      left: stageDay == 14 ? size.width * 0.58 : size.width * 0.61,
      bottom: size.height * (baseBottom + liftFactor),
      width: stageDay == 14 ? size.width * 0.18 : size.width * 0.28,
      child: Image.asset(asset, fit: BoxFit.contain),
    );
  }
}
