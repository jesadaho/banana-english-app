import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../domain/entities/entities.dart';
import '../../journey/presentation/widgets/achievement_badge.dart';
import '../../learn/learn_navigation.dart';
import 'ui_v2_rewards.dart';

const lessonRewardsRoute = '/lesson-rewards';

/// Route [lessonRewardsRoute]: badges the lesson unlocked, then on to
/// [pendingRewardsReturnRouteProvider] (the next lesson or the path).
class UiV2RewardsScreen extends ConsumerStatefulWidget {
  const UiV2RewardsScreen({super.key});

  @override
  ConsumerState<UiV2RewardsScreen> createState() => _UiV2RewardsScreenState();
}

class _UiV2RewardsScreenState extends ConsumerState<UiV2RewardsScreen> {
  bool _left = false;
  late final List<Achievement> _badges = ref.read(pendingLessonBadgesProvider);

  @override
  void initState() {
    super.initState();
    if (_badges.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _continue());
    }
  }

  void _continue() {
    if (_left || !mounted) return;
    _left = true;
    final returnRoute = ref.read(pendingRewardsReturnRouteProvider) ?? '/train';
    ref.read(pendingRewardsReturnRouteProvider.notifier).state = null;
    ref.read(pendingLessonBadgesProvider.notifier).state = const [];
    ref.invalidate(achievementsProvider);
    if (returnRoute == '/learn/basics' || returnRoute == '/train') {
      goLearnBasics(context);
      return;
    }
    if (returnRoute == '/learn/everyday-english') {
      goLearnEverydayEnglish(context);
      return;
    }
    goLearnPathRoute(context, returnRoute);
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _continue();
      },
      child: Scaffold(
        body: _badges.isEmpty
            ? const SizedBox.shrink()
            : UiV2Rewards(
                locale: locale,
                items: [
                  for (final badge in _badges)
                    UiV2RewardItem(
                      art: FittedBox(
                        child: AchievementBadge(achievement: badge, size: 96),
                      ),
                      label: ContentLocaleResolver.uiV2RewardNewBadge(locale),
                      title: en ? badge.titleEn : badge.titleTh,
                      detail: en ? badge.descriptionEn : badge.descriptionTh,
                      tier: switch (badge.rarity) {
                        AchievementRarity.rare => UiV2RewardTier.rare,
                        AchievementRarity.epic => UiV2RewardTier.epic,
                        AchievementRarity.legendary => UiV2RewardTier.legendary,
                        _ => UiV2RewardTier.common,
                      },
                      where: ContentLocaleResolver.uiV2RewardBadgeWhere(locale),
                    ),
                ],
                onContinue: _continue,
              ),
      ),
    );
  }
}
