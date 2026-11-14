import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';

Future<void> showBananaSeedBottomSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) => const BananaSeedBottomSheet(),
  );
}

class BananaSeedBottomSheet extends StatelessWidget {
  const BananaSeedBottomSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.cardBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Image.asset(
                'assets/images/home/gem_icon.webp',
                width: 32,
                height: 32,
                errorBuilder: (_, __, ___) =>
                    Text('💎', style: AppTheme.emoji(28)),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'Gems',
                style: AppTheme.latin(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.charcoal,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'ได้รับจากการผ่าน Mission',
            style: AppTheme.thai(
              fontSize: 15,
              height: 1.45,
              color: AppColors.charcoal,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'เก็บไว้ใช้สำหรับฟีเจอร์ใหม่ในอนาคต 🚀',
            style: AppTheme.thai(
              fontSize: 15,
              height: 1.45,
              color: AppColors.mutedGray,
            ),
          ),
        ],
      ),
    );
  }
}
