import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/app_providers.dart';
import '../../../domain/entities/entities.dart';
import '../../learn/learn_navigation.dart';
import '../../streak/domain/streak_motivation.dart';
import 'ui_v2_rewards_screen.dart';

/// Sync badges unlocked by this game, so the rewards page can show them.
Future<void> rememberUiV2GameBadges(WidgetRef ref) async {
  try {
    final summary = hideRetiredAchievements(
      await ref.read(achievementRepositoryProvider).getAchievements(),
    );
    ref.read(pendingLessonBadgesProvider.notifier).state = summary.newlyUnlocked;
  } catch (_) {
    ref.read(pendingLessonBadgesProvider.notifier).state = const [];
  }
}

/// After a v2 path game: streak when today's game grew the streak, then
/// the rewards page when a badge unlocked, then [nextRoute].
void continueAfterUiV2Game(
  BuildContext context,
  WidgetRef ref, {
  required String contentId,
  required StreakActivity? streak,
  required String nextRoute,
}) {
  final afterRewards = ref.read(pendingLessonBadgesProvider).isEmpty
      ? nextRoute
      : lessonRewardsRoute;
  if (afterRewards == lessonRewardsRoute) {
    ref.read(pendingRewardsReturnRouteProvider.notifier).state = nextRoute;
  }
  final rewards = streak?.toRewardSummary();
  if (rewards != null && shouldShowStreakScreen(rewards)) {
    ref.read(pendingStreakRewardsProvider.notifier).state = rewards;
    ref.read(pendingStreakReturnRouteProvider.notifier).state = afterRewards;
    context.go('/streak/game_$contentId');
    return;
  }
  if (afterRewards == lessonRewardsRoute) {
    context.go(lessonRewardsRoute);
    return;
  }
  goLearnPathRoute(context, nextRoute);
}
