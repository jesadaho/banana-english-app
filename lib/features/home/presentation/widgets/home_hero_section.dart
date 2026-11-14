import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../../../domain/entities/entities.dart';
import '../../../main_shell/presentation/main_tab_currency.dart';
import '../../../journey/presentation/widgets/perfect_stars_card.dart';
import '../../../subscription/presentation/subscription_status_sheet.dart';
import '../../../subscription/subscription_access.dart';
import 'daily_mission_card.dart';
import 'streak_status_bottom_sheet.dart';

/// Compact home header: profile, currencies, and optional daily mission.
class HomeHeroSection extends ConsumerWidget {
  const HomeHeroSection({
    super.key,
    required this.userName,
    required this.bananaBalance,
    required this.bananaSeedBalance,
    this.streakDays,
    this.headerTrailing,
    this.bananaChipWrap,
    this.simulation,
    this.onStartNextMission,
    this.canStartNextMission = true,
    this.greetingMessage,
  });

  final String userName;
  final int bananaBalance;
  final int bananaSeedBalance;
  final int? streakDays;

  final Widget Function(Widget child)? bananaChipWrap;

  /// When set, shown under the currency chips (e.g. course picker).
  final Widget? headerTrailing;
  final SimulationConfig? simulation;
  final VoidCallback? onStartNextMission;
  final bool canStartNextMission;
  final String? greetingMessage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final showDailyMission = simulation != null && onStartNextMission != null;
    final days = streakDays ?? 0;
    final unreadCount = ref.watch(unreadNotificationCountProvider).value ?? 0;
    final subscription = ref.watch(effectiveSubscriptionProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppPageHeader.home(
          locale: locale,
          userName: userName,
          bananaBalance: bananaBalance,
          bananaSeedBalance: bananaSeedBalance,
          underName: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const PerfectStarsBadge(compact: true, showPill: false),
              if (streakDays != null) ...[
                const SizedBox(width: 10),
                HomeStreakInline(days: days),
              ],
            ],
          ),
          headerTrailing: headerTrailing,
          unreadNotificationCount: unreadCount,
          subscription: subscription,
          onSubscriptionTap: () =>
              showSubscriptionStatusSheet(context, subscription),
          onNotificationTap: () => context.push('/notifications'),
          onProfileTap: () => context.go('/settings'),
          onBananaTap: () => openMainTabBananaSheet(context),
          onSeedTap: () => openMainTabSeedSheet(context),
          bananaChipWrap: bananaChipWrap,
        ),
        if (showDailyMission) ...[
          const SizedBox(height: AppSpacing.md),
          DailyMissionCard(
            simulation: simulation!,
            onStart: onStartNextMission,
            canStart: canStartNextMission,
          ),
        ],
      ],
    );
  }
}

/// Inline streak next to the Perfect Stars count: fire emoji + day count.
class HomeStreakInline extends StatelessWidget {
  const HomeStreakInline({
    super.key,
    required this.days,
  });

  final int days;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => showStreakStatusBottomSheet(context, days: days),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('🔥', style: AppTheme.emoji(14)),
          const SizedBox(width: 3),
          Text(
            '$days',
            style: AppTheme.latin(
              fontSize: 13,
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
