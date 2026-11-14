import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/mission_banner.dart';
import '../../../../domain/entities/entities.dart';
import '../../../../domain/simulation_display.dart';

class DailyMissionCard extends ConsumerWidget {
  const DailyMissionCard({
    super.key,
    required this.simulation,
    required this.onStart,
    this.canStart = true,
  });

  final SimulationConfig simulation;
  final VoidCallback? onStart;
  final bool canStart;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final briefing = simulation.withBriefing;
    final enabled = canStart && onStart != null;
    final startLabel = canStart
        ? ContentLocaleResolver.startMissionWithCost(
            simulation.bananaCost,
            locale,
          )
        : ContentLocaleResolver.notEnoughBananasLabel(
            simulation.bananaCost,
            locale,
          );
    final bodyStyle = ContentLocaleResolver.isEnglish(locale)
        ? AppTheme.latin
        : AppTheme.thai;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.bananaYellow,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MissionBanner(
            assetPath: briefing.bannerAsset,
            fallbackEmoji: briefing.bannerEmoji,
            height: 168,
            borderRadius: 0,
            missionLabel: '🎯 Next Mission',
            title: briefing.missionTitleFor(locale),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  briefing.missionTitleFor(locale),
                  style: bodyStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.headingBrown,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: ContentLocaleResolver.difficultyPrefix(locale),
                        style: bodyStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.mutedGray,
                        ),
                      ),
                      TextSpan(
                        text:
                            '🟢 ${ContentLocaleResolver.difficultyValue(simulation.difficulty, locale)}',
                        style: AppTheme.latin(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.accentGreen,
                        ),
                      ),
                      TextSpan(
                        text: ContentLocaleResolver.minutesLabel(
                          simulation.estimatedMinutes,
                          locale,
                        ),
                        style: bodyStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.accentGreen,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: enabled ? onStart : null,
                    icon: Icon(
                      Icons.mic_rounded,
                      size: 20,
                      color: enabled ? AppColors.charcoal : AppColors.mutedGray,
                    ),
                    label: Text(startLabel),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: enabled
                          ? AppColors.bananaYellow
                          : AppColors.cardBorder,
                      foregroundColor:
                          enabled ? AppColors.charcoal : AppColors.mutedGray,
                      disabledBackgroundColor: AppColors.cardBorder,
                      disabledForegroundColor: AppColors.mutedGray,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                      textStyle: bodyStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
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
