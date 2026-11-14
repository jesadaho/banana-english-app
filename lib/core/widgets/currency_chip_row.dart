import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Banana + seed balance chips used in main tab headers.
class CurrencyChipRow extends StatelessWidget {
  const CurrencyChipRow({
    super.key,
    required this.bananaBalance,
    required this.bananaSeedBalance,
    this.onBananaTap,
    this.onSeedTap,
    this.showBanana = true,
    this.bananaChipWrap,
  });

  final int bananaBalance;
  final int bananaSeedBalance;
  final VoidCallback? onBananaTap;
  final VoidCallback? onSeedTap;
  final bool showBanana;
  final Widget Function(Widget child)? bananaChipWrap;

  static const iconSize = 22.0;

  static const _iconSize = iconSize;

  @override
  Widget build(BuildContext context) {
    final bananaChip = CurrencyChip(
      leading: Image.asset(
        'assets/images/home/banana_icon.webp',
        height: _iconSize,
        width: _iconSize,
        errorBuilder: (_, __, ___) => Text('🍌', style: AppTheme.emoji(18)),
      ),
      label: '$bananaBalance',
      onTap: onBananaTap,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showBanana) ...[
          bananaChipWrap?.call(bananaChip) ?? bananaChip,
          const SizedBox(width: 6),
        ],
        CurrencyChip(
          leading: Image.asset(
            'assets/images/home/gem_icon.webp',
            height: _iconSize,
            width: _iconSize,
            errorBuilder: (_, __, ___) => Text('💎', style: AppTheme.emoji(18)),
          ),
          label: '$bananaSeedBalance',
          onTap: onSeedTap,
        ),
      ],
    );
  }
}

class CurrencyChip extends StatelessWidget {
  const CurrencyChip({
    super.key,
    required this.leading,
    required this.label,
    this.onTap,
  });

  final Widget leading;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.cardBorder),
            boxShadow: [
              BoxShadow(
                color: AppColors.charcoal.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              leading,
              // Empty label = icon-only chip (e.g. 🏆 before a rank exists).
              if (label.isNotEmpty) ...[
                const SizedBox(width: 4),
                Text(
                  label,
                  style: AppTheme.latin(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.charcoal,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
