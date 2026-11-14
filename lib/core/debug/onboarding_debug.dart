import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../constants/app_constants.dart';
import '../providers/app_providers.dart';
import '../router/app_router.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../../features/about_you_survey/domain/about_you_survey_gate.dart';

Future<void> skipOnboardingSession(
  BuildContext context,
  WidgetRef ref, {
  Future<void> Function()? beforeNavigate,
}) async {
  final prefs = ref.read(sharedPreferencesProvider);

  await markOnboardingCompleted(prefs);

  final name = prefs.getString(AppConstants.userDisplayNameKey)?.trim();
  final displayName = name == null || name.isEmpty ? 'Debug' : name;
  if (name == null || name.isEmpty) {
    await saveUserDisplayName(prefs, displayName);
  }

  try {
    await ref.read(userRepositoryProvider).completeOnboarding(
          displayName: displayName,
        );
  } catch (e, st) {
    debugPrint('Skip onboard bonus failed: $e\n$st');
  }

  ref.read(pendingIntroReportProvider.notifier).state = null;
  ref.invalidate(userProfileProvider);
  ref.invalidate(streakProvider);
  ref.invalidate(homeProfileProvider);

  await ref.read(ttsServiceProvider).stop();
  await ref.read(audioPlaybackServiceProvider).stop();
  await beforeNavigate?.call();

  if (!context.mounted) return;
  context.go('/train');
}

ButtonStyle get _debugOnboardButtonStyle => TextButton.styleFrom(
      minimumSize: Size.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      foregroundColor: AppColors.mutedGray,
      backgroundColor: AppColors.white.withValues(alpha: 0.88),
    );

Widget _debugOnboardLabel(String label) {
  return Text(
    label,
    style: AppTheme.latin(
      fontSize: 11,
      fontWeight: FontWeight.w600,
      color: AppColors.mutedGray,
    ),
  );
}

class DebugSkipOnboardButton extends ConsumerWidget {
  const DebugSkipOnboardButton({
    super.key,
    this.beforeNavigate,
    this.top = 8,
    this.right = 8,
  });

  final Future<void> Function()? beforeNavigate;
  final double top;
  final double right;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!kDebugMode) return const SizedBox.shrink();

    return Positioned(
      top: top,
      right: right,
      child: TextButton(
        onPressed: () => skipOnboardingSession(
          context,
          ref,
          beforeNavigate: beforeNavigate,
        ),
        style: _debugOnboardButtonStyle,
        child: _debugOnboardLabel('Skip onboard'),
      ),
    );
  }
}

/// Debug jumps on the welcome screen so testers can open onboard surveys
/// without walking the full funnel.
class DebugOnboardShortcuts extends ConsumerWidget {
  const DebugOnboardShortcuts({
    super.key,
    this.top = 8,
    this.right = 8,
  });

  final double top;
  final double right;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!kDebugMode) return const SizedBox.shrink();

    return Positioned(
      top: top,
      right: right,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          TextButton(
            onPressed: () => skipOnboardingSession(context, ref),
            style: _debugOnboardButtonStyle,
            child: _debugOnboardLabel('Skip onboard'),
          ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: () => context.push('/onboarding-v2'),
            style: _debugOnboardButtonStyle,
            child: _debugOnboardLabel('Onboarding v2'),
          ),
          if (isAboutYouSurveyEnabled) ...[
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => context.go('/about-you-survey'),
              style: _debugOnboardButtonStyle,
              child: _debugOnboardLabel('About you survey'),
            ),
          ],
        ],
      ),
    );
  }
}
