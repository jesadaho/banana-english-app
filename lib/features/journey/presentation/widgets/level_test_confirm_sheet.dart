import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/minigame_play_confirm_sheet.dart';
import '../../../onboarding_v2/domain/onboarding_version.dart';
import '../../../subscription/subscription_access.dart';

Future<void> showLevelTestConfirmSheet(
  BuildContext context,
  WidgetRef ref,
) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => const LevelTestConfirmSheet(),
  );
}

class LevelTestConfirmSheet extends ConsumerWidget {
  const LevelTestConfirmSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final profile = ref.watch(userProfileProvider).valueOrNull;
    final home = ref.watch(homeProfileProvider);
    final cost = profile?.placementRetestBananaCost ?? 0;
    final open = profile?.placementRetestAvailable ?? true;
    final daysLeft = profile?.placementRetestDaysRemaining ?? 0;
    final cooldown = profile?.placementRetestCooldownDays ?? 30;
    final canAfford = watchCanAffordBananas(ref, home.bananaBalance, cost);
    final canPlay = open && canAfford;
    final textStyle = en ? AppTheme.latin : AppTheme.thai;

    return MinigamePlayConfirmSheet(
      gameName: '',
      gameIcon: Icons.school_rounded,
      gameIconColor: const Color(0xFF4A4060),
      topicTitle: ContentLocaleResolver.englishLevelTestTitle(locale),
      blurb: ContentLocaleResolver.englishLevelTestBlurb(locale),
      questionsLabel: open
          ? ContentLocaleResolver.englishLevelTestEveryNDays(locale, cooldown)
          : '',
      playLabel: ContentLocaleResolver.sayItPlayCta(locale),
      cost: cost,
      canPlay: canPlay,
      showPlayButton: open,
      insufficientBananas: open && !canAfford,
      onPlay: canPlay
          ? () {
              Navigator.of(context).pop();
              context.push('${OnboardingV2Routes.placement}?from=growth');
            }
          : null,
      english: en,
      aboveButton: open
          ? null
          : Column(
              children: [
                Text(
                  ContentLocaleResolver.englishLevelTestAvailableIn(locale),
                  textAlign: TextAlign.center,
                  style: textStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: AppColors.mutedGray,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  ContentLocaleResolver.englishLevelTestDaysCount(
                    locale,
                    daysLeft,
                  ),
                  textAlign: TextAlign.center,
                  style: textStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: AppColors.charcoal,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  ContentLocaleResolver.englishLevelTestEveryNDays(
                    locale,
                    cooldown,
                  ),
                  textAlign: TextAlign.center,
                  style: textStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.mutedGray,
                  ),
                ),
              ],
            ),
    );
  }
}
