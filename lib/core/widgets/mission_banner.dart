import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'conversation_cover_image.dart';

class MissionBanner extends StatelessWidget {
  const MissionBanner({
    super.key,
    required this.assetPath,
    this.height = 160,
    this.borderRadius = 16,
    this.fallbackEmoji = '🎯',
    this.coverSimulationId,
    this.missionLabel,
    this.missionLabelIcon,
    this.title,
  });

  final String? assetPath;
  final double height;
  final double borderRadius;
  final String fallbackEmoji;

  /// When set, the banner loads `conversation-covers/{id}.webp` before [assetPath].
  final String? coverSimulationId;
  final String? missionLabel;
  final IconData? missionLabelIcon;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final hasOverlay = missionLabel != null || title != null;

    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _BannerImage(
              assetPath: assetPath,
              coverSimulationId: coverSimulationId,
              fallbackEmoji: fallbackEmoji,
              borderRadius: radius,
            ),
            if (hasOverlay)
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.08),
                      Colors.black.withValues(alpha: 0.55),
                    ],
                  ),
                ),
              ),
            if (hasOverlay)
              Positioned(
                left: AppSpacing.lg,
                right: AppSpacing.lg,
                bottom: AppSpacing.md,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (missionLabel != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (missionLabelIcon != null) ...[
                            Icon(
                              missionLabelIcon,
                              size: 14,
                              color: AppColors.bananaYellow,
                            ),
                            const SizedBox(width: 6),
                          ],
                          Flexible(
                            child: Text(
                              missionLabel!,
                              style: AppTheme.latin(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: AppColors.bananaYellow,
                              ),
                            ),
                          ),
                        ],
                      ),
                    if (title != null) ...[
                      if (missionLabel != null)
                        const SizedBox(height: AppSpacing.xs),
                      Text(
                        title!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.thai(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BannerImage extends StatelessWidget {
  const _BannerImage({
    required this.assetPath,
    required this.coverSimulationId,
    required this.fallbackEmoji,
    required this.borderRadius,
  });

  final String? assetPath;
  final String? coverSimulationId;
  final String fallbackEmoji;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final emoji = _FallbackBanner(
      borderRadius: borderRadius,
      emoji: fallbackEmoji,
    );
    final coverId = coverSimulationId;
    if (coverId != null && coverId.isNotEmpty) {
      return ConversationCoverImage(
        simulationId: coverId,
        localAsset: assetPath,
        fit: BoxFit.cover,
        fallback: emoji,
      );
    }
    if (assetPath == null || assetPath!.isEmpty) {
      return emoji;
    }

    return Image.asset(
      assetPath!,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => _FallbackBanner(
        borderRadius: borderRadius,
        emoji: fallbackEmoji,
      ),
    );
  }
}

class _FallbackBanner extends StatelessWidget {
  const _FallbackBanner({
    required this.borderRadius,
    required this.emoji,
  });

  final BorderRadius borderRadius;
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
            AppColors.landingBrown.withValues(alpha: 0.25),
          ],
        ),
      ),
      alignment: Alignment.center,
      child: Text(emoji, style: const TextStyle(fontSize: 48)),
    );
  }
}
