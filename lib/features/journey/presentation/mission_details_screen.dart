import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/simulation_display.dart';
import '../../mission_result/domain/practice_words.dart';
import '../../mission_result/presentation/mission_result_screen.dart';
import '../../mission_result/presentation/widgets/conversation_review_section.dart';
import '../../mission_result/presentation/widgets/key_takeaways_card.dart';
import '../../mission_result/presentation/widgets/overall_feedback_section.dart';
import '../../mission_result/presentation/widgets/session_score_ring.dart';
import '../../mission_result/presentation/widgets/speaking_skills_radar.dart';
import 'widgets/activity_list_tile.dart';
import 'widgets/star_rating.dart';

class MissionDetailsScreen extends ConsumerWidget {
  const MissionDetailsScreen({super.key, required this.sessionId});

  final String sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final resultAsync = ref.watch(missionResultProvider(sessionId));

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      body: SafeArea(
        child: resultAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                LoadingShimmer(height: 48),
                SizedBox(height: AppSpacing.lg),
                LoadingShimmer(height: 180),
                SizedBox(height: AppSpacing.md),
                LoadingShimmer(height: 120),
              ],
            ),
          ),
          error: (_, __) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    ContentLocaleResolver.journeyLoadFailed(locale),
                    textAlign: TextAlign.center,
                    style: AppTheme.thai(
                      fontSize: 15,
                      color: AppColors.mutedGray,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextButton(
                    onPressed: () =>
                        ref.invalidate(missionResultProvider(sessionId)),
                    child: Text(ContentLocaleResolver.retryLabel(locale)),
                  ),
                ],
              ),
            ),
          ),
          data: (result) => _MissionDetailsBody(
            result: result,
            locale: locale,
          ),
        ),
      ),
    );
  }
}

class _MissionDetailsBody extends StatelessWidget {
  const _MissionDetailsBody({
    required this.result,
    required this.locale,
  });

  final MissionResult result;
  final ContentLocale locale;

  String get _title {
    if (ContentLocaleResolver.isEnglish(locale)) {
      final simId = result.simulationId ?? result.topicId;
      final en = SimulationBriefings.englishMissionTitleFor(simId);
      if (en.isNotEmpty) return en;
    }
    return result.missionTitleTh;
  }

  String get _category {
    if (ContentLocaleResolver.isEnglish(locale)) {
      return result.seriesTitleEn ?? '';
    }
    return result.seriesTitleTh ?? result.seriesTitleEn ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final completedAt = result.completedAt;
    final xp = result.rewards?.xpEarned ?? result.goldBananasEarned;
    final seeds = result.rewards?.seedsEarned ?? 0;
    final grammarTip = ContentLocaleResolver.isEnglish(locale)
        ? result.grammarTip
        : (result.grammarTipTh.isNotEmpty
            ? result.grammarTipTh
            : result.grammarTip);
    final simulationId = result.simulationId ?? result.topicId;
    final issues = resolvePracticeWords(result);
    final hasTakeaways = result.bestSentenceEn.isNotEmpty ||
        issues.isNotEmpty ||
        grammarTip.isNotEmpty;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.sm,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: () => context.pop(),
                icon: const Icon(Icons.arrow_back_rounded),
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.white,
                  foregroundColor: AppColors.charcoal,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: AppColors.cardBorder),
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  _title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: (ContentLocaleResolver.isEnglish(locale)
                      ? AppTheme.latin
                      : AppTheme.thai)(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.landingBrown,
                  ),
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: [
              _SummaryCard(
                title: _title,
                category: _category,
                locale: locale,
                completedAt: completedAt,
                score: result.overallScore,
                starRating: result.starRating,
                xp: xp,
                seeds: seeds,
              ),
              if (result.speakingSkills != null) ...[
                const SizedBox(height: AppSpacing.lg),
                SpeakingSkillsRadar(
                  skills: result.speakingSkills!,
                  locale: locale,
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              OverallFeedbackSection(
                locale: locale,
                feedbackEn: result.feedbackEn,
                feedbackTh: result.feedbackTh,
              ),
              const SizedBox(height: AppSpacing.lg),
              ConversationReviewSection(
                result: result,
                locale: locale,
                showWordsToImprove: false,
                onPracticeWord: (word) {
                  context.push(
                    vocabDrillRouteForWord(
                      simulationId: simulationId,
                      word: word,
                      meaningTh: practiceWordMeaning(word, result),
                    ),
                  );
                },
              ),
              if (hasTakeaways) ...[
                const SizedBox(height: AppSpacing.lg),
                _SectionTitle(
                  ContentLocaleResolver.keyTakeawaysLabel(locale),
                ),
                const SizedBox(height: AppSpacing.sm),
                KeyTakeawaysCard(
                  locale: locale,
                  bestSentenceEn: result.bestSentenceEn,
                  bestSentenceNoteTh: result.bestSentenceNoteTh,
                  issueCount: issues.length,
                  grammarTip: grammarTip,
                ),
              ],
              if (issues.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                _SectionTitle(
                  ContentLocaleResolver.wordsToImproveLabel(locale),
                ),
                const SizedBox(height: AppSpacing.sm),
                for (var i = 0; i < issues.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.sm),
                  WordImproveTile(
                    issue: issues[i],
                    locale: locale,
                    onPractice: () {
                      context.push(
                        vocabDrillRouteForWord(
                          simulationId: simulationId,
                          word: issues[i].word,
                          meaningTh: practiceWordMeaning(
                            issues[i].word,
                            result,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
              const SizedBox(height: AppSpacing.xl),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => context.push('/mission/$simulationId'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.bananaYellow,
                    foregroundColor: AppColors.landingBrown,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    ContentLocaleResolver.practiceAgainLabel(locale),
                    style: AppTheme.thai(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppTheme.thai(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: AppColors.landingBrown,
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.category,
    required this.locale,
    required this.completedAt,
    required this.score,
    required this.starRating,
    required this.xp,
    required this.seeds,
  });

  final String title;
  final String category;
  final ContentLocale locale;
  final DateTime? completedAt;
  final int score;
  final int starRating;
  final int xp;
  final int seeds;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: (ContentLocaleResolver.isEnglish(locale)
                ? AppTheme.latin
                : AppTheme.thai)(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.landingBrown,
            ),
          ),
          if (category.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              category,
              style: AppTheme.thai(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.mutedGray,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  ContentLocaleResolver.activityCompletedLabel(locale),
                  style: AppTheme.thai(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.accentGreen,
                  ),
                ),
              ),
              if (completedAt != null) ...[
                const SizedBox(width: 8),
                Text(
                  '${activityRelativeDayLabel(completedAt!, locale)}, ${activityTimeLabel(completedAt!)}',
                  style: AppTheme.thai(
                    fontSize: 12,
                    color: AppColors.mutedGray,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          SessionScoreRing(score: score),
          const SizedBox(height: AppSpacing.md),
          StarRating(rating: starRating, size: 22),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _RewardChip(label: '+$xp XP'),
              const SizedBox(width: AppSpacing.sm),
              _RewardChip(label: '+$seeds', showSeed: true),
            ],
          ),
        ],
      ),
    );
  }
}

class _RewardChip extends StatelessWidget {
  const _RewardChip({required this.label, this.showSeed = false});

  final String label;
  final bool showSeed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5E9),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: AppTheme.latin(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.accentGreen,
            ),
          ),
          if (showSeed) ...[
            const SizedBox(width: 4),
            Image.asset(
              'assets/images/home/gem_icon.webp',
              width: 14,
              height: 14,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ],
        ],
      ),
    );
  }
}
