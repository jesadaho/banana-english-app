import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/catalog_avatar.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../settings/presentation/widgets/choose_avatar_bottom_sheet.dart';
import '../data/events_repository.dart';
import '../domain/event_models.dart';

bool _presentingEventRewards = false;

Future<void> presentUnseenEventRewards(WidgetRef ref) async {
  if (_presentingEventRewards) return;
  _presentingEventRewards = true;
  try {
    final repository = ref.read(eventsRepositoryProvider);
    final List<EventUnseenReward> rewards;
    try {
      rewards = await repository.fetchUnseenRewards();
    } catch (e) {
      debugPrint('Event rewards fetch failed: $e');
      return;
    }
    if (rewards.isEmpty) return;
    ref.invalidate(userProfileProvider);

    for (final reward in rewards) {
      final context = rootNavigatorKey.currentContext;
      if (context == null || !context.mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => EventRewardSheet(reward: reward),
      );
      try {
        await repository.markRewardSeen(reward.id);
      } catch (e) {
        debugPrint('Mark event reward seen failed: $e');
      }
    }
    ref.invalidate(userProfileProvider);
  } finally {
    _presentingEventRewards = false;
  }
}

class EventRewardSheet extends ConsumerWidget {
  const EventRewardSheet({super.key, required this.reward});

  final EventUnseenReward reward;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final english = ContentLocaleResolver.isEnglish(locale);
    final textStyle = english ? AppTheme.latin : AppTheme.thai;
    final name = reward.nameFor(english: english);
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
            child: CatalogAvatar(
              avatarId: reward.avatarId,
              size: 96,
              imageUrl: reward.avatarImageUrl,
              imageBgColor: reward.avatarBgColor,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            english ? 'New event avatar' : 'ได้ Avatar จากอีเวนต์',
            textAlign: TextAlign.center,
            style: AppTheme.h1(english: english, fontSize: 24),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            english
                ? 'Rank #${reward.rank} in ${reward.eventName} unlocked $name.'
                : 'อันดับ #${reward.rank} ของ ${reward.eventName} ปลดล็อก $name',
            textAlign: TextAlign.center,
            style: AppTheme.body(
              english: english,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(
            label: english ? 'Choose avatar' : 'เลือก Avatar',
            onPressed: () {
              Navigator.of(context).pop();
              final ctx = rootNavigatorKey.currentContext;
              if (ctx != null) showChooseAvatarBottomSheet(ctx);
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              english ? 'Later' : 'ไว้ก่อน',
              style: textStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.mutedGray,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
