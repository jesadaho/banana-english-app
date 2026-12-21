import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/app_providers.dart';
import '../../../domain/entities/entities.dart';
import '../../learn/learn_navigation.dart';
import '../../streak/domain/streak_motivation.dart';

/// After a v2 path game: the streak page when today's game grew the
/// streak, then on to [nextRoute] (the next node or the path).
void continueAfterUiV2Game(
  BuildContext context,
  WidgetRef ref, {
  required String contentId,
  required StreakActivity? streak,
  required String nextRoute,
}) {
  final rewards = streak?.toRewardSummary();
  if (rewards != null && shouldShowStreakScreen(rewards)) {
    ref.read(pendingStreakRewardsProvider.notifier).state = rewards;
    ref.read(pendingStreakReturnRouteProvider.notifier).state = nextRoute;
    context.go('/streak/game_$contentId');
    return;
  }
  goLearnPathRoute(context, nextRoute);
}
