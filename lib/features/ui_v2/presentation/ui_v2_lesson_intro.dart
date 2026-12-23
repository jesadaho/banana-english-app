import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../home/presentation/widgets/out_of_bananas_sheet.dart';
import '../../learn/data/foundation_path_providers.dart';
import '../../learn/domain/learn_chapters.dart';
import '../../learn/domain/lesson_briefings.dart';
import '../../home/presentation/widgets/rewarded_banana_card.dart';
import '../../referral/presentation/invite_friends_card.dart';
import '../../subscription/subscription_access.dart';
import '../domain/ui_version.dart';
import 'ui_v2_chrome.dart';

class UiV2LessonIntroBody extends ConsumerWidget {
  const UiV2LessonIntroBody({
    super.key,
    required this.lessonId,
    required this.briefing,
    required this.onBack,
    required this.onStart,
  });

  final String lessonId;
  final LessonBriefing briefing;
  final VoidCallback onBack;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final profile = ref.watch(homeProfileProvider);
    final progress = ref.watch(lessonProgressProvider).valueOrNull;
    final path = uiV2OwningPath(
      lessonId,
      foundation: ref.watch(foundationV2PathProvider).valueOrNull,
      adventure: ref.watch(adventureA2PathProvider).valueOrNull,
    );
    final quote = ref.watch(lessonQuoteProvider(lessonId)).valueOrNull;
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final node = path?.nodeByContentId(lessonId);
    final chapter = node == null ? null : path?.chapterForNode(node.id);
    final chapterNumber = uiV2ChapterNumberFor(lessonId, path: path);
    final title = node?.titleFor(english: en) ??
        LearnChapters.lessonTitleFor(lessonId, locale);
    final chapterName = chapter == null
        ? (en
            ? (chapterNumber == 2
                ? 'Be Polite & Say Goodbye'
                : 'Hello & My Name')
            : (chapterNumber == 2
                ? 'พูดอย่างสุภาพและบอกลา'
                : 'สวัสดีและชื่อของฉัน'))
        : (en ? chapter.titleEn : chapter.titleTh);
    final code = node?.code ?? (chapterNumber == 2 ? '2.2' : '1.1');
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
    final affordable =
        watchCanAffordBananas(ref, profile.bananaBalance, bananaCost);
    final canStart = hasContent && affordable;
    final startLabel = !hasContent
        ? ContentLocaleResolver.learnComingSoonLabel(locale)
        : !affordable
            ? ContentLocaleResolver.notEnoughBananasShortLabel(locale)
            : isReview
                ? ContentLocaleResolver.uiV2ReviewAgain(locale)
                : ContentLocaleResolver.learnStartLessonLabel(locale);

    return ColoredBox(
      color: UiV2Colors.page,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 16, 22, 0),
              child: Row(
                children: [
                  UiV2RoundBack(onPressed: onBack),
                  Expanded(
                    child: Text(
                      ContentLocaleResolver.uiV2LessonCode(code, locale),
                      textAlign: TextAlign.center,
                      style: textStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF6B5543),
                      ),
                    ),
                  ),
                  UiV2BananaBalance(balance: profile.bananaBalance),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
                child: Column(
                  children: [
                    AspectRatio(
                      aspectRatio: 4 / 3,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF785028)
                                  .withValues(alpha: 0.14),
                              blurRadius: 28,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Image.asset(
                            uiV2LessonCoverAsset,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Image.asset(
                              'assets/images/ui_v2/teacher-full.png',
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      chapterName.toUpperCase(),
                      textAlign: TextAlign.center,
                      style: textStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: UiV2Colors.gold,
                      ),
                    ),
                    if (isReview) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: UiV2Colors.doneBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          ContentLocaleResolver.uiV2LessonDone(locale),
                          style: textStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: UiV2Colors.doneFg,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: textStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        color: UiV2Colors.ink,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      briefing.goalFor(english: en),
                      textAlign: TextAlign.center,
                      style: textStyle(
                        fontSize: 16,
                        color: UiV2Colors.muted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          size: 18,
                          color: Color(0xFFB08A3A),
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
                            color: UiV2Colors.muted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 18),
              child: Column(
                children: [
                  if (hasContent && !affordable) ...[
                    const RewardedBananaCard(),
                    const InviteFriendsCard(),
                    const SizedBox(height: 10),
                  ],
                  UiV2PrimaryButton(
                    label: startLabel,
                    cost: hasContent && bananaCost > 0 ? bananaCost : null,
                    enabled: canStart || (hasContent && !affordable),
                    textStyle: textStyle,
                    onPressed: canStart
                        ? onStart
                        : (!affordable && hasContent
                            ? () => showOutOfBananasSheet(
                                  context,
                                  cost: bananaCost,
                                )
                            : null),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
