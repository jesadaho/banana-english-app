import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';

/// Back button + centred title — same header as RecentActivityScreen.
/// Used by the pages that open from Me (stats, edit profile).
class MeSubPageHeader extends StatelessWidget {
  const MeSubPageHeader({
    super.key,
    required this.title,
    this.horizontalPadding = AppSpacing.lg,
  });

  final String title;

  /// Set to 0 when the parent already applies page horizontal padding
  /// (e.g. Settings ListView) so Back lines up with the cards.
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    // Design 02–04 (me-settings mock): round white back button, title
    // beside it.
    return Padding(
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        AppSpacing.md,
        horizontalPadding,
        AppSpacing.md,
      ),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Back',
            child: Material(
              color: AppColors.white,
              shape: const CircleBorder(
                side: BorderSide(color: AppColors.cardBorder),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => context.canPop()
                    ? context.pop()
                    : context.go('/journey'),
                child: const SizedBox(
                  width: 40,
                  height: 40,
                  child: Icon(
                    Icons.chevron_left_rounded,
                    size: 26,
                    color: AppColors.landingBrown,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.thai(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppColors.landingBrown,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
