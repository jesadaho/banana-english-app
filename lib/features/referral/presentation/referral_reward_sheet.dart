import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/analytics/analytics_events.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import 'package:banana_english/core/widgets/catalog_avatar.dart';
import '../data/referral_repository.dart';

enum _RewardSheetAction { close, inviteMore }

bool _presentingRewards = false;

final referralRewardPresentingProvider = StateProvider<bool>((ref) => false);

/// Shows one sheet per unseen reward and marks each as seen once dismissed.
Future<void> presentUnseenReferralRewards(WidgetRef ref) async {
  if (_presentingRewards) return;
  _presentingRewards = true;
  ref.read(referralRewardPresentingProvider.notifier).state = true;
  try {
    final repository = ref.read(referralRepositoryProvider);
    final List<ReferralUnseenReward> rewards;
    try {
      rewards = (await repository.fetchOverview()).unseenRewards;
    } catch (e) {
      debugPrint('Referral overview fetch failed: $e');
      return;
    }
    if (rewards.isEmpty) return;
    ref.invalidate(homeProfileProvider);

    for (final reward in rewards) {
      final context = rootNavigatorKey.currentContext;
      if (context == null || !context.mounted) return;
      unawaited(
        ref.read(analyticsServiceProvider).log(
              AnalyticsEvents.referralRewardViewed,
            ),
      );
      final action = await showModalBottomSheet<_RewardSheetAction>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => ReferralRewardSheet(reward: reward),
      );
      try {
        await repository.markRewardsSeen([reward.referralId]);
      } catch (e) {
        debugPrint('Mark referral reward seen failed: $e');
      }
      if (action == _RewardSheetAction.inviteMore) {
        final ctx = rootNavigatorKey.currentContext;
        if (ctx != null && ctx.mounted) {
          final location =
              GoRouter.of(ctx).routerDelegate.currentConfiguration.uri.path;
          if (location != '/invite') unawaited(ctx.push('/invite'));
        }
        break;
      }
    }
    ref.invalidate(referralOverviewProvider);
  } finally {
    _presentingRewards = false;
    ref.read(referralRewardPresentingProvider.notifier).state = false;
  }
}

class ReferralRewardSheet extends ConsumerWidget {
  const ReferralRewardSheet({super.key, required this.reward});

  final ReferralUnseenReward reward;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final english = ContentLocaleResolver.isEnglish(locale);
    final name = reward.displayName.trim().isEmpty
        ? ContentLocaleResolver.referralYourFriend(locale)
        : reward.displayName.trim();
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.creamBackground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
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
          Center(
            child: ReferralAvatar(avatarId: reward.avatarId, size: 96),
          ),
          const SizedBox(height: AppSpacing.sm),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.bananaYellow,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                reward.isGems
                    ? '+${reward.gems} Gems'
                    : ContentLocaleResolver.referralYouGetProDays(
                        reward.proDays,
                        locale,
                      ),
                style: english
                    ? AppTheme.latin(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.landingBrown,
                      )
                    : AppTheme.thai(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.landingBrown,
                      ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            ContentLocaleResolver.referralFriendJoined(name, locale),
            textAlign: TextAlign.center,
            style: AppTheme.h1(english: english, fontSize: 24),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            reward.isGems
                ? ContentLocaleResolver.referralRewardThanksGems(
                    reward.gems,
                    locale,
                  )
                : ContentLocaleResolver.referralRewardThanks(
                    reward.proDays,
                    locale,
                  ),
            textAlign: TextAlign.center,
            style: AppTheme.body(
              english: english,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(
            label: ContentLocaleResolver.referralKeepLearning(locale),
            onPressed: () =>
                Navigator.of(context).pop(_RewardSheetAction.close),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 52,
            child: OutlinedButton(
              onPressed: () =>
                  Navigator.of(context).pop(_RewardSheetAction.inviteMore),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.landingBrown,
                side: const BorderSide(color: AppColors.cardBorder, width: 2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                ContentLocaleResolver.referralInviteAnother(locale),
                style: english
                    ? AppTheme.latin(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.landingBrown,
                      )
                    : AppTheme.thai(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.landingBrown,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Circular catalog avatar used across referral screens.
class ReferralAvatar extends StatelessWidget {
  const ReferralAvatar({super.key, required this.avatarId, required this.size});

  final String? avatarId;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CatalogAvatar(avatarId: avatarId, size: size);
  }
}
