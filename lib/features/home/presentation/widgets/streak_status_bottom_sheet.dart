import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../gem_shop/presentation/streak_entitlements.dart';
import '../../../streak/domain/streak_week_model.dart';
import '../../../streak/presentation/widgets/streak_week_tracker.dart';

Future<void> showStreakStatusBottomSheet(
  BuildContext context, {
  required int days,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) => StreakStatusBottomSheet(days: days),
  );
}

class StreakStatusBottomSheet extends ConsumerWidget {
  const StreakStatusBottomSheet({
    super.key,
    required this.days,
  });

  final int days;

  Future<void> _openPath(BuildContext context) async {
    Navigator.of(context).pop();
    if (!context.mounted) return;
    final safeDays = days < 1 ? 1 : days;
    await context.push('/streak-path?day=$safeDays');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final isEn = ContentLocaleResolver.isEnglish(locale);
    final textStyle = isEn ? AppTheme.latin : AppTheme.thai;
    final slots = buildStreakWeekSlots(streakDays: days, english: isEn);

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
      child: SingleChildScrollView(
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
            Text('🔥', style: AppTheme.emoji(40), textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.sm),
            Text(
              ContentLocaleResolver.streakSheetDaysTitle(days, locale),
              textAlign: TextAlign.center,
              style: textStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: AppColors.charcoal,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              ContentLocaleResolver.streakSheetEncouragement(locale),
              textAlign: TextAlign.center,
              style: textStyle(
                fontSize: 15,
                color: AppColors.textBody,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            StreakWeekTracker(slots: slots, english: isEn),
            const SizedBox(height: AppSpacing.lg),
            StreakEntitlementDetails(
              onShop: () {
                final router = GoRouter.of(context);
                Navigator.of(context).pop();
                router.push('/gem-shop');
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              label: ContentLocaleResolver.streakSheetViewPath(locale),
              onPressed: () => _openPath(context),
            ),
          ],
        ),
      ),
    );
  }
}
