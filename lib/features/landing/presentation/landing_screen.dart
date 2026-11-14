import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/analytics/analytics_events.dart';
import '../../../core/debug/onboarding_debug.dart';
import '../../../core/domain/ai_policy_consent.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../english_level_survey/domain/english_level_landing.dart';
import '../../onboarding_v2/domain/onboarding_version.dart';
import 'widgets/ai_policy_dialog.dart';
import 'widgets/landing_headline.dart';
import 'widgets/landing_heroes.dart';
import 'widgets/landing_start_button.dart';
import 'widgets/welcome_sign_in.dart';

class LandingScreen extends ConsumerStatefulWidget {
  const LandingScreen({super.key});

  @override
  ConsumerState<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends ConsumerState<LandingScreen> {
  Future<void> _onStartPressed(BuildContext context) async {
    ref.read(analyticsServiceProvider).log(
          AnalyticsEvents.onboardingStartClicked,
        );

    final prefs = ref.read(sharedPreferencesProvider);
    if (!isAiPolicyAccepted(prefs)) {
      final accepted = await showAiPolicyDialog(context);
      if (!context.mounted || accepted != true) return;
      await markAiPolicyAccepted(prefs);
    }

    // Ask self-reported level before intro chat so intermediate+ can skip it.
    if (!context.mounted) return;
    context.go('/english-level-survey');
  }

  Future<void> _onSignInPressed(BuildContext context) async {
    ref.read(analyticsServiceProvider).log(
      AnalyticsEvents.onboardingSignInClicked,
      {AnalyticsParams.source: OnboardingVersion.v1.key},
    );
    final profile = await showWelcomeSignInSheet(context);
    if (!context.mounted || profile == null) return;
    if (profile.onboardingCompleted) {
      context.go(postOnboardingHomeRoute(ref.read(sharedPreferencesProvider)));
      return;
    }
    await _onStartPressed(context);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(analyticsServiceProvider).log(AnalyticsEvents.onboardingStarted);

      final turn1Cache = ref.read(introTurn1AudioCacheProvider);
      unawaited(turn1Cache.loadAssetBytes());
      unawaited(ref.read(introTurn2AudioCacheProvider).warmUp());
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.landingCream,
      body: SafeArea(
        child: Stack(
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final heroHeight =
                    (constraints.maxHeight * 0.34).clamp(220.0, 290.0);

                return Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  child: Column(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const LandingHeadline(),
                            const SizedBox(height: AppSpacing.lg),
                            LandingHeroes(height: heroHeight),
                          ],
                        ),
                      ),
                      LandingStartButton(
                        onPressed: () => _onStartPressed(context),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      WelcomeSignInLink(
                        locale: ref.watch(contentLocaleProvider),
                        onPressed: () => unawaited(_onSignInPressed(context)),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                  ),
                );
              },
            ),
            const DebugOnboardShortcuts(),
          ],
        ),
      ),
    );
  }
}
