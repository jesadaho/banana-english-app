import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/perfect_minigame_stars.dart';

/// Perfect Stars count — currency-sized pill (Journey) or bare subtitle (Home).
class PerfectStarsBadge extends ConsumerWidget {
  const PerfectStarsBadge({
    super.key,
    this.compact = false,
    this.showPill = true,
  });

  final bool compact;
  final bool showPill;

  static const assetPath = 'assets/images/journey/perfect_star.webp';

  /// Matches [CurrencyChip] icon size.
  static const _chipIconSize = 28.0;

  /// Matches [CurrencyChip] label size.
  static const _chipFontSize = 16.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(perfectMinigameStarsProvider);
    final bare = !showPill;

    if (bare) {
      const starSize = 16.0;
      const fontSize = 13.0;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            assetPath,
            width: starSize,
            height: starSize,
            filterQuality: FilterQuality.high,
          ),
          const SizedBox(width: 3),
          Text(
            '$count',
            style: AppTheme.latin(
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              color: AppColors.charcoal,
              height: 1,
            ),
          ),
        ],
      );
    }

    // Same footprint as banana / seed currency chips.
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            assetPath,
            width: _chipIconSize,
            height: _chipIconSize,
            filterQuality: FilterQuality.high,
          ),
          const SizedBox(width: 6),
          Text(
            '$count',
            style: AppTheme.latin(
              fontSize: _chipFontSize,
              fontWeight: FontWeight.w800,
              color: AppColors.charcoal,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}
