import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/analytics/analytics_events.dart';
import '../../../core/analytics/meta_ads.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/landing_cta_button.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../../domain/entities/entities.dart';
import 'widgets/intro_level_card.dart';
import 'widgets/intro_result_hero.dart';
import 'widgets/skill_score_row.dart';

final introReportProvider =
    FutureProvider.family<IntroReport, String>((ref, sessionId) async {
  final pending = ref.read(pendingIntroReportProvider);
  if (pending != null && pending.sessionId == sessionId) {
    return pending;
  }

  final repo = ref.read(reportRepositoryProvider);
  return repo.getIntroReport(sessionId: sessionId);
});

class IntroResultScreen extends ConsumerStatefulWidget {
  const IntroResultScreen({super.key, required this.sessionId});

  final String sessionId;

  @override
  ConsumerState<IntroResultScreen> createState() => _IntroResultScreenState();
}

class _IntroResultScreenState extends ConsumerState<IntroResultScreen> {
  final AudioPlayer _bgmPlayer = AudioPlayer();
  bool _bgmStarted = false;
  bool _resultAnalyticsLogged = false;
  bool _onboardingCompletedLogged = false;

  void _logIntroResultAnalytics(IntroReport report) {
    if (_resultAnalyticsLogged) return;
    _resultAnalyticsLogged = true;

    final durationSec =
        ref.read(missionSessionTrackerProvider).lastFinishedDurationSec ?? 0;
    final analytics = ref.read(analyticsServiceProvider);

    analytics.log(
      AnalyticsEvents.placementTestCompleted,
      {
        AnalyticsParams.level: report.levelTitle,
        AnalyticsParams.durationSec: durationSec,
      },
    );
    analytics.log(
      AnalyticsEvents.resultViewed,
      {
        AnalyticsParams.level: report.levelTitle,
        AnalyticsParams.durationSec: durationSec,
      },
    );
  }

  Future<void> _logOnboardingCompleted() async {
    if (_onboardingCompletedLogged) return;
    _onboardingCompletedLogged = true;
    await ref.read(analyticsServiceProvider).log(
          AnalyticsEvents.onboardingCompleted,
        );
    await MetaAds.logCompleteRegistration();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final pending = ref.read(pendingIntroReportProvider);
      if (pending != null) {
        unawaited(
          ref
              .read(userRepositoryProvider)
              .completeOnboarding(
                displayName: pending.userName,
              )
              .then((_) async {
            ref.invalidate(userProfileProvider);
            ref.invalidate(homeProfileProvider);
            await _logOnboardingCompleted();
          }),
        );
        unawaited(
          saveUserDisplayName(
            ref.read(sharedPreferencesProvider),
            pending.userName,
          ),
        );
        scheduleNameClip(ref, pending.userName);
      }
      if (pending?.sessionId == widget.sessionId) {
        ref.read(pendingIntroReportProvider.notifier).state = null;
      }

      ref.invalidate(userProfileProvider);
      ref.invalidate(streakProvider);
      ref.invalidate(achievementsProvider);
      ref.invalidate(learningStatsProvider);

      final reportAsync = ref.read(introReportProvider(widget.sessionId));
      if (reportAsync is AsyncData<IntroReport>) {
        unawaited(_playBgmOnce());
        _logIntroResultAnalytics(reportAsync.value);
      }
    });
  }

  Future<void> _playBgmOnce() async {
    if (_bgmStarted) return;
    _bgmStarted = true;

    try {
      await _bgmPlayer.setReleaseMode(ReleaseMode.release);
      await _bgmPlayer.play(
        AssetSource('audio/intro_result_bgm.mp3'),
        volume: 0.85,
      );
    } catch (e) {
      debugPrint('Intro result BGM failed: $e');
    }
  }

  @override
  void dispose() {
    unawaited(_bgmPlayer.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reportAsync = ref.watch(introReportProvider(widget.sessionId));
    final locale = ref.watch(contentLocaleProvider);

    ref.listen(
      introReportProvider(widget.sessionId),
      (previous, next) {
        if (next is AsyncData<IntroReport>) {
          unawaited(_playBgmOnce());
          _logIntroResultAnalytics(next.value);
          unawaited(
            saveUserDisplayName(
              ref.read(sharedPreferencesProvider),
              next.value.userName,
            ),
          );
          scheduleNameClip(ref, next.value.userName);
        }
      },
    );

    return Scaffold(
      backgroundColor: AppColors.introResultBg,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (reportAsync.hasValue) const _IntroResultConfetti(),
            reportAsync.when(
              data: (report) => _IntroResultContent(
                report: report,
                locale: locale,
                onContinue: () async {
                  final prefs = ref.read(sharedPreferencesProvider);
                  await saveUserDisplayName(prefs, report.userName);
                  await markOnboardingCompleted(prefs);
                  scheduleNameClip(ref, report.userName);
                  try {
                    await ref
                        .read(userRepositoryProvider)
                        .completeOnboarding(displayName: report.userName);
                    await _logOnboardingCompleted();
                  } catch (e) {
                    debugPrint('Complete onboarding bonus failed: $e');
                  }
                  ref.invalidate(userProfileProvider);
                  ref.invalidate(homeProfileProvider);
                  ref.read(selectedTopicIdProvider.notifier).state = null;
                  if (context.mounted) context.go('/notification-intro');
                },
              ),
              loading: () => const SizedBox.shrink(),
              error: (error, _) => SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 48),
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 48,
                      color: AppColors.listeningRed,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      ContentLocaleResolver.introResultLoadFailed(locale),
                      style: Theme.of(context).textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SelectableText(
                      '$error',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    PrimaryButton(
                      label: ContentLocaleResolver.introResultRetryCta(locale),
                      onPressed: () {
                        ref.invalidate(introReportProvider(widget.sessionId));
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IntroResultConfetti extends StatelessWidget {
  const _IntroResultConfetti();

  static const _assetPath = 'assets/lottie/intro_result_confetti.lottie';

  @override
  Widget build(BuildContext context) {
    final overlayHeight = MediaQuery.sizeOf(context).height * 0.38;

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: overlayHeight,
      child: IgnorePointer(
        child: Lottie.asset(
          _assetPath,
          repeat: false,
          fit: BoxFit.fitWidth,
          alignment: Alignment.topCenter,
          errorBuilder: (context, error, stackTrace) {
            debugPrint('Intro result confetti failed: $error');
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}

class _IntroResultContent extends StatelessWidget {
  const _IntroResultContent({
    required this.report,
    required this.locale,
    required this.onContinue,
  });

  final IntroReport report;
  final ContentLocale locale;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final isEn = ContentLocaleResolver.isEnglish(locale);

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md + 20,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              children: [
                _IntroResultHeader(userName: report.userName, locale: locale),
                const SizedBox(height: AppSpacing.lg),
                IntroLevelCard(
                  levelTitle: report.levelTitle,
                  levelEmoji: report.levelEmoji,
                  summaryTh: report.summaryTh,
                  isEnglish: isEn,
                ),
                const SizedBox(height: AppSpacing.lg),
                SkillScoreRow(
                  icon: Icons.record_voice_over_rounded,
                  iconBackground: AppColors.skillYellow,
                  label: ContentLocaleResolver.introResultPronunciationLabel(
                    locale,
                  ),
                  score: report.pronunciationScore,
                  fillColor: AppColors.skillYellow,
                ),
                const SizedBox(height: AppSpacing.sm),
                SkillScoreRow(
                  icon: Icons.psychology_alt_rounded,
                  iconBackground: AppColors.skillGreen,
                  label: ContentLocaleResolver.introResultConfidenceLabel(
                    locale,
                  ),
                  score: report.confidenceScore,
                  fillColor: AppColors.skillGreen,
                ),
                const SizedBox(height: AppSpacing.sm),
                SkillScoreRow(
                  icon: Icons.hearing_rounded,
                  iconBackground: AppColors.skillBlue,
                  label:
                      ContentLocaleResolver.introResultListeningLabel(locale),
                  score: report.listeningScore,
                  fillColor: AppColors.skillBlue,
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: LandingCtaButton(
            label: ContentLocaleResolver.introResultContinueCta(locale),
            onPressed: onContinue,
          ),
        ),
      ],
    );
  }
}

class _IntroResultHeader extends StatelessWidget {
  const _IntroResultHeader({
    required this.userName,
    required this.locale,
  });

  static const _showHero = false;

  final String userName;
  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    final isEn = ContentLocaleResolver.isEnglish(locale);
    final titleStyle = isEn
        ? AppTheme.latin(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: AppColors.homeCtaBrown,
            height: 1.25,
          )
        : AppTheme.thai(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: AppColors.homeCtaBrown,
            height: 1.25,
          );
    final subtitleStyle = isEn
        ? AppTheme.latin(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.homeCtaBrown,
            height: 1.35,
          )
        : AppTheme.thai(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.homeCtaBrown,
            height: 1.35,
          );

    return Column(
      children: [
        if (_showHero) ...[
          const IntroResultHero(height: 164),
          const SizedBox(height: AppSpacing.sm),
        ],
        Text(
          ContentLocaleResolver.introResultGreeting(userName, locale),
          textAlign: TextAlign.center,
          style: titleStyle,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          ContentLocaleResolver.introResultSubtitle(locale),
          textAlign: TextAlign.center,
          style: subtitleStyle,
        ),
      ],
    );
  }
}
