import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/analytics/analytics_events.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/mission_banner.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../data/foundation_path_providers.dart';
import '../domain/learn_chapters.dart';
import '../domain/lesson_briefings.dart';
import '../domain/pronunciation_course.dart';
import '../learn_lesson_start.dart';
import '../learn_navigation.dart';
import 'widgets/chapter_emoji_badge.dart';
import '../../home/presentation/widgets/out_of_bananas_sheet.dart';
import '../../home/presentation/widgets/rewarded_banana_card.dart';
import '../../referral/presentation/invite_friends_card.dart';
import '../../subscription/subscription_access.dart';
import '../../ui_v2/domain/ui_version.dart';
import '../../ui_v2/presentation/ui_v2_lesson_intro.dart';

class LearnLessonIntroScreen extends ConsumerWidget {
  const LearnLessonIntroScreen({
    super.key,
    required this.lessonId,
    this.pronunciationStyle = false,
  });

  final String lessonId;
  final bool pronunciationStyle;

  void _onBack(BuildContext context, WidgetRef ref) {
    ref.read(lessonSessionTrackerProvider).consumePendingFromLessonId();
    leaveLearnOverlay(context, contentId: lessonId);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final briefing = LessonBriefings.byId(lessonId);
    final locale = ref.watch(contentLocaleProvider);

    if (briefing == null) {
      return Scaffold(
        backgroundColor: AppColors.creamBackground,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    ContentLocaleResolver.learnComingSoonLabel(locale),
                    textAlign: TextAlign.center,
                    style: (ContentLocaleResolver.isEnglish(locale)
                        ? AppTheme.latin
                        : AppTheme.thai)(
                      fontSize: 16,
                      color: AppColors.charcoal,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  PrimaryButton(
                    label: ContentLocaleResolver.isEnglish(locale)
                        ? 'Back'
                        : 'กลับ',
                    onPressed: () => _onBack(context, ref),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final path = uiV2OwningPath(
      lessonId,
      foundation: ref.watch(foundationV2PathProvider).valueOrNull,
      adventure: ref.watch(adventureA2PathProvider).valueOrNull,
    );
    final useV2 = uiV2LessonApplies(
      version: ref.watch(uiVersionProvider),
      lessonId: lessonId,
      path: path,
    );

    return PopScope(
      // iOS swipe-back only works when the route may pop.
      // Use the local navigator, not GoRouter.canPop — after result → Next,
      // GoRouter may report canPop while pop() cannot leave this intro.
      canPop: learnOverlayCanPop(context),
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          ref.read(lessonSessionTrackerProvider).consumePendingFromLessonId();
          return;
        }
        _onBack(context, ref);
      },
      child: Scaffold(
        backgroundColor:
            useV2 ? const Color(0xFFFFFCF8) : AppColors.creamBackground,
        body: useV2
            ? UiV2LessonIntroBody(
                lessonId: lessonId,
                briefing: briefing,
                onBack: () => _onBack(context, ref),
                onStart: () => _handleLessonStart(
                  context: context,
                  ref: ref,
                  lessonId: lessonId,
                ),
              )
            : SafeArea(
                child: _LessonCoverContent(
                  briefing: briefing,
                  lessonId: lessonId,
                  pronunciationStyle: pronunciationStyle,
                  onBack: () => _onBack(context, ref),
                ),
              ),
      ),
    );
  }
}

Future<void> _handleLessonStart({
  required BuildContext context,
  required WidgetRef ref,
  required String lessonId,
}) async {
  final locale = ref.read(contentLocaleProvider);
  final progress = ref.read(lessonProgressProvider).valueOrNull;
  final profile = ref.read(homeProfileProvider);
  final quote = ref.read(lessonQuoteProvider(lessonId)).valueOrNull;
  final bananaCost = LearnChapters.bananaCostForLesson(
    lessonId,
    progress: progress,
    quote: quote,
  );

  if (!LessonBriefings.isPlayable(lessonId)) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ContentLocaleResolver.learnComingSoonLabel(locale)),
      ),
    );
    return;
  }

  if (!canAffordBananas(ref, profile.bananaBalance, bananaCost)) {
    unawaited(showOutOfBananasSheet(context, cost: bananaCost));
    return;
  }

  final lessonTracker = ref.read(lessonSessionTrackerProvider);
  final pendingFrom = lessonTracker.pendingFromLessonId;
  final expectedNextId =
      pendingFrom == null ? null : LearnChapters.nextInChapter(pendingFrom)?.id;
  // Only treat as "next from result" when the started lesson is actually the
  // next one after [pendingFrom]. Otherwise clear a stale continue funnel so
  // catalog starts are not mis-tagged as lesson_next_started.
  final isNextFromResult = pendingFrom != null && expectedNextId == lessonId;
  if (pendingFrom != null) {
    lessonTracker.consumePendingFromLessonId();
  }

  final analytics = ref.read(analyticsServiceProvider);
  final chapterId = LearnChapters.chapterIdForLesson(lessonId);

  if (isNextFromResult) {
    await analytics.log(
      AnalyticsEvents.lessonNextStarted,
      {
        AnalyticsParams.lessonId: lessonId,
        AnalyticsParams.chapterId: chapterId,
        AnalyticsParams.from: pendingFrom,
      },
    );
  } else {
    await analytics.log(
      AnalyticsEvents.lessonStarted,
      {
        AnalyticsParams.lessonId: lessonId,
        AnalyticsParams.chapterId: chapterId,
      },
    );
  }
  lessonTracker.start(lessonId);

  await enterLearnLesson(
    context: context,
    ref: ref,
    lessonId: lessonId,
  );
}

class _LessonCoverContent extends ConsumerWidget {
  const _LessonCoverContent({
    required this.briefing,
    required this.lessonId,
    required this.onBack,
    this.pronunciationStyle = false,
  });

  final LessonBriefing briefing;
  final String lessonId;
  final bool pronunciationStyle;
  final VoidCallback onBack;

  /// Target phrases list — keep code, hide on cover until product wants it back.
  static const _showTargetPhrases = false;

  /// "What you'll do today" card — hidden until product wants it back.
  static const _showGoalCard = false;
  static const _ctaOrange = Color(0xFFF4A261);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final profile = ref.watch(homeProfileProvider);
    final progress = ref.watch(lessonProgressProvider).valueOrNull;
    final path = ref.watch(foundationV2PathProvider).valueOrNull;
    final quote = ref.watch(lessonQuoteProvider(lessonId)).valueOrNull;
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final title = LearnChapters.lessonTitleFor(lessonId, locale);
    final hasContent = LessonBriefings.isPlayable(lessonId);
    final isReview = LearnChapters.isLessonCompleted(
      lessonId,
      progress: progress,
      path: path,
      quote: quote,
    );
    final bananaCost = LearnChapters.bananaCostForLesson(
      lessonId,
      progress: progress,
      quote: quote,
    );
    final canStart = hasContent &&
        watchCanAffordBananas(ref, profile.bananaBalance, bananaCost);
    final startLabel = !hasContent
        ? ContentLocaleResolver.learnComingSoonLabel(locale)
        : !watchCanAffordBananas(ref, profile.bananaBalance, bananaCost)
            ? ContentLocaleResolver.notEnoughBananasShortLabel(locale)
            : isReview
                ? ContentLocaleResolver.learnReviewLessonLabel(locale)
                : ContentLocaleResolver.learnStartLessonLabel(locale);

    Widget bananaCostLeading({required bool enabled}) {
      final costColor = enabled ? AppColors.charcoal : AppColors.mutedGray;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: enabled
                  ? AppColors.levelCardYellow
                  : AppColors.levelCardYellow.withValues(alpha: 0.6),
              shape: BoxShape.circle,
            ),
            child: Image.asset(
              'assets/images/home/banana_icon.webp',
              width: 20,
              height: 20,
              errorBuilder: (_, __, ___) => Text(
                '🍌',
                style: AppTheme.emoji(16),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$bananaCost',
            style: AppTheme.latin(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: costColor,
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        Stack(
          children: [
            MissionBanner(
              assetPath: LessonBriefings.introBannerAssetFor(
                lessonId,
                pronunciationStyle: pronunciationStyle,
              ),
              fallbackEmoji: briefing.emoji,
              height: 200,
              borderRadius: 0,
            ),
            Positioned(
              top: AppSpacing.md,
              left: AppSpacing.md,
              child: IconButton(
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.92),
                ),
              ),
            ),
          ],
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: SizedBox(
              width: double.infinity,
              child: FlatCard(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.levelCardYellow,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        LearnChapters.badgeLabelForLesson(lessonId, locale),
                        style: textStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.landingBrown,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Builder(
                      builder: (context) {
                        final pronChapter =
                            PronunciationCourse.chapterForLesson(lessonId);
                        final titleWidget = Flexible(
                          child: Text(
                            title,
                            textAlign: TextAlign.center,
                            style: textStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: AppColors.charcoal,
                            ),
                          ),
                        );
                        if (pronChapter != null) {
                          return Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              ChapterIconBadge(
                                style: ChapterIcons.forPronunciation(
                                  pronChapter.id,
                                ),
                                size: 40,
                              ),
                              const SizedBox(width: 10),
                              titleWidget,
                            ],
                          );
                        }
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Image.asset(
                              briefing.iconAsset,
                              width: 32,
                              height: 32,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => Text(
                                briefing.emoji,
                                style: AppTheme.emoji(28),
                              ),
                            ),
                            const SizedBox(width: 8),
                            titleWidget,
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      briefing.goalFor(english: en),
                      textAlign: TextAlign.center,
                      style: textStyle(
                        fontSize: 15,
                        height: 1.4,
                        color: AppColors.mutedGray,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          size: 18,
                          color: AppColors.mutedGray,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          ContentLocaleResolver.learnDurationRange(
                            briefing.estimatedMinutesMin,
                            briefing.estimatedMinutesMax,
                            locale,
                          ),
                          style: textStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.charcoal,
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 16,
                          margin: const EdgeInsets.symmetric(horizontal: 14),
                          color: AppColors.cardBorder,
                        ),
                        const Icon(
                          Icons.signal_cellular_alt_rounded,
                          size: 18,
                          color: AppColors.accentGreen,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          ContentLocaleResolver.learnEasyLevelLabel(locale),
                          style: textStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.charcoal,
                          ),
                        ),
                      ],
                    ),
                    if (_showGoalCard) ...[
                      const SizedBox(height: AppSpacing.lg),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.landingCream,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              ContentLocaleResolver.learnLessonGoalSectionLabel(
                                locale,
                              ),
                              style: textStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppColors.landingBrown,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              briefing.outcomeFor(english: en),
                              style: textStyle(
                                fontSize: 14,
                                height: 1.45,
                                color: AppColors.landingBrown,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (_showTargetPhrases) ...[
                      const SizedBox(height: AppSpacing.lg),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Row(
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              size: 22,
                              color: AppColors.scoreYellow,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                ContentLocaleResolver
                                    .learnPhrasesYouWillLearnLabel(locale),
                                style: textStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.charcoal,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      for (final phrase in briefing.targetPhrases) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.creamBackground,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.cardBorder),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 24,
                                  height: 24,
                                  decoration: const BoxDecoration(
                                    color: _ctaOrange,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.check_rounded,
                                    size: 16,
                                    color: AppColors.white,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    phrase,
                                    style: AppTheme.latin(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.charcoal,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            children: [
              if (hasContent &&
                  !watchCanAffordBananas(
                      ref, profile.bananaBalance, bananaCost)) ...[
                const RewardedBananaCard(),
                const InviteFriendsCard(),
                const SizedBox(height: AppSpacing.sm),
              ],
              PrimaryButton(
                label: startLabel,
                leading: hasContent && bananaCost > 0
                    ? bananaCostLeading(enabled: canStart)
                    : null,
                enabled: canStart,
                onPressed: canStart
                    ? () => _handleLessonStart(
                          context: context,
                          ref: ref,
                          lessonId: lessonId,
                        )
                    : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
