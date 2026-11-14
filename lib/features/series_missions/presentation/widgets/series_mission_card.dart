import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../domain/entities/entities.dart';
import '../../../../domain/simulation_display.dart';

enum SeriesMissionState { completed, current, locked }

class SeriesMissionCard extends StatelessWidget {
  const SeriesMissionCard({
    super.key,
    required this.simulation,
    required this.state,
    required this.stepNumber,
    this.onStart,
  });

  final SimulationConfig simulation;
  final SeriesMissionState state;
  final int stepNumber;
  final VoidCallback? onStart;

  String get _difficultyLabel {
    return switch (simulation.difficulty) {
      'easy' => 'Easy',
      'medium' => 'Medium',
      'hard' => 'Hard',
      _ => 'Easy',
    };
  }

  @override
  Widget build(BuildContext context) {
    final briefing = simulation.withBriefing;
    final isLocked = state == SeriesMissionState.locked;
    final isCompleted = state == SeriesMissionState.completed;
    final canStart = !isLocked && onStart != null;
    final highlightCurrent =
        state == SeriesMissionState.current && onStart != null;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: canStart ? onStart : null,
          borderRadius: BorderRadius.circular(20),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: highlightCurrent
                    ? AppColors.bananaYellow
                    : AppColors.cardBorder,
                width: highlightCurrent ? 1.5 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 120,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: _MissionBannerImage(
                          assetPath: briefing.bannerAsset,
                          fallbackEmoji: briefing.bannerEmoji,
                        ),
                      ),
                      Positioned(
                        top: AppSpacing.sm,
                        left: AppSpacing.sm,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.white.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Mission $stepNumber',
                            style: AppTheme.latin(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppColors.charcoal,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              briefing.displayEnglishMissionTitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.latin(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: AppColors.charcoal,
                                height: 1.25,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              briefing.displayScenario,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.thai(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppColors.mutedGray,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              '🟢 $_difficultyLabel · ~${simulation.estimatedMinutes} mins',
                              style: AppTheme.latin(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.accentGreen,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      if (isCompleted)
                        _StatusIcon(
                          icon: Icons.check_circle_rounded,
                          color: AppColors.accentGreen,
                        )
                      else if (isLocked)
                        const _StatusIcon(
                          icon: Icons.lock_rounded,
                          color: AppColors.mutedGray,
                        )
                      else
                        _StartMissionButton(enabled: canStart),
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

class _StatusIcon extends StatelessWidget {
  const _StatusIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: AppColors.creamBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Icon(icon, color: color, size: 26),
    );
  }
}

class _MissionBannerImage extends StatelessWidget {
  const _MissionBannerImage({
    required this.assetPath,
    required this.fallbackEmoji,
  });

  final String? assetPath;
  final String fallbackEmoji;

  @override
  Widget build(BuildContext context) {
    if (assetPath == null || assetPath!.isEmpty) {
      return _FallbackBanner(emoji: fallbackEmoji);
    }

    return Image.asset(
      assetPath!,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => _FallbackBanner(emoji: fallbackEmoji),
    );
  }
}

class _FallbackBanner extends StatelessWidget {
  const _FallbackBanner({required this.emoji});

  final String emoji;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.bananaYellow.withValues(alpha: 0.55),
            AppColors.landingBrown.withValues(alpha: 0.2),
          ],
        ),
      ),
      alignment: Alignment.center,
      child: Text(emoji, style: const TextStyle(fontSize: 48)),
    );
  }
}

class _StartMissionButton extends StatelessWidget {
  const _StartMissionButton({required this.enabled});

  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: enabled ? AppColors.bananaYellow : AppColors.cardBorder,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Icon(
        Icons.play_arrow_rounded,
        size: 28,
        color: enabled ? AppColors.charcoal : AppColors.mutedGray,
      ),
    );
  }
}
