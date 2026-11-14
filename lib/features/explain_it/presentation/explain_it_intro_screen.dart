import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/analytics/user_error_feedback.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/currency_chip_row.dart';
import '../../events/presentation/event_banner.dart';
import '../../home/presentation/widgets/out_of_bananas_sheet.dart';
import '../../subscription/subscription_access.dart';
import '../data/explain_it_providers.dart';
import '../domain/explain_it_progress.dart';
import '../domain/explain_it_topics.dart';
import 'widgets/explain_it_leaderboard_card.dart';
import 'widgets/explain_it_topic_confirm_sheet.dart';

/// Explain It hub — same layout as Word Cards: hero (with Challenge row),
/// topic cards grouped by difficulty, rank chip that opens the board.
class ExplainItIntroScreen extends ConsumerWidget {
  const ExplainItIntroScreen({super.key});

  static Future<void> startChallenge(
    BuildContext context,
    WidgetRef ref,
    ContentLocale locale,
  ) async {
    final profile = ref.read(homeProfileProvider);
    if (!canAffordBananas(
      ref,
      profile.bananaBalance,
      ExplainItTopics.bananaCost,
    )) {
      unawaited(
        showOutOfBananasSheet(context, cost: ExplainItTopics.bananaCost),
      );
      return;
    }

    try {
      await ref
          .read(explainItRepositoryProvider)
          .startTopic(ExplainItTopics.challengeId);
      final refreshed = await ref.refresh(userProfileProvider.future);
      await hydrateLocalProfileFromServer(
        ref.read(sharedPreferencesProvider),
        refreshed,
      );
      if (!context.mounted) return;
      context.push('/games/explain-it/challenge');
    } catch (_) {
      if (!context.mounted) return;
      showUserErrorSnackBar(
        context,
        source: 'explain_it_start',
        message: ContentLocaleResolver.isEnglish(locale)
            ? 'Could not start — try again'
            : 'เริ่มไม่ได้ — ลองอีกครั้ง',
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final topics =
        ref.watch(explainItTopicsProvider).valueOrNull ?? ExplainItTopics.all;
    final best = ref.watch(explainItChallengeHighScoreProvider);
    final discovered = ref.watch(explainItDiscoveredProvider);
    final tiers = <int>[
      for (final t in topics)
        if (topics.indexOf(t) == topics.indexWhere((x) => x.tier == t.tier))
          t.tier,
    ]..sort();

    return Scaffold(
      backgroundColor: ExplainItColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () =>
                        context.canPop() ? context.pop() : context.go('/games'),
                    style: IconButton.styleFrom(
                      foregroundColor: ExplainItColors.navy,
                    ),
                    icon: const Icon(Icons.arrow_back_rounded, size: 26),
                  ),
                  Expanded(
                    child: Text(
                      ContentLocaleResolver.navGames(locale),
                      textAlign: TextAlign.center,
                      style: textStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: ExplainItColors.navy,
                      ),
                    ),
                  ),
                  const _RankPill(),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                children: [
                  ActiveEventBanners(
                    gameKey: 'explain_it_challenge',
                    onOpenBoard: () => showExplainItLeaderboardSheet(
                      context,
                      initialEvent: true,
                    ),
                    onPlay: () => startChallenge(context, ref, locale),
                  ),
                  _Hero(
                    locale: locale,
                    best: best,
                    onChallenge: () => startChallenge(context, ref, locale),
                  ),
                  const _EventBoardOpener(),
                  for (final tier in tiers) ...[
                    _SectionHeader(
                      locale: locale,
                      title: ExplainItTopics.difficultyLabel(tier, english: en),
                      color: Color(ExplainItTopics.difficultyColorValue(tier)),
                      count: topics.where((t) => t.tier == tier).length,
                    ),
                    _TopicGrid(
                      locale: locale,
                      topics: [
                        for (final t in topics)
                          if (t.tier == tier) t,
                      ],
                      doneFor: (id) => discovered[id] ?? 0,
                      onTap: (t) {
                        if (t.locked) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                ContentLocaleResolver.explainItTopicLocked(
                                  locale,
                                ),
                              ),
                            ),
                          );
                          return;
                        }
                        showExplainItTopicConfirmSheet(context, ref, topic: t);
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Explain It palette — orange from the game icon / header banner.
abstract final class ExplainItColors {
  static const background = Color(0xFFFFF8F1);
  static const iconBackground = Color(0xFFFFF0D9);
  static const navy = Color(0xFF1E3A5F);
  static const heroTop = Color(0xFFF58A4F);
  static const primary = Color(0xFFEA693A);
  static const heroBottom = Color(0xFFD4522A);
  static const progress = Color(0xFFEA693A);
  static const progressTrack = Color(0xFFFCE6DA);
}

Future<void> showExplainItLeaderboardSheet(
  BuildContext context, {
  bool initialEvent = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => _LeaderboardSheet(initialEvent: initialEvent),
  );
}

class _LeaderboardSheet extends ConsumerWidget {
  const _LeaderboardSheet({this.initialEvent = false});

  final bool initialEvent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        16 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.creamBackground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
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
            const SizedBox(height: 12),
            ExplainItLeaderboardCard(
              locale: locale,
              english: en,
              textStyle: en ? AppTheme.latin : AppTheme.thai,
              accent: ExplainItColors.primary,
              initialEvent: initialEvent,
            ),
          ],
        ),
      ),
    );
  }
}

/// `?board=event` (from an event banner) opens the board on arrival.
class _EventBoardOpener extends StatefulWidget {
  const _EventBoardOpener();

  @override
  State<_EventBoardOpener> createState() => _EventBoardOpenerState();
}

class _EventBoardOpenerState extends State<_EventBoardOpener> {
  var _opened = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_opened || !mounted) return;
      if (GoRouterState.of(context).uri.queryParameters['board'] != 'event') {
        return;
      }
      _opened = true;
      showExplainItLeaderboardSheet(context, initialEvent: true);
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// 🏆 + Challenge rank, same chip as Word Cards. Opens the board.
class _RankPill extends ConsumerWidget {
  const _RankPill();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rank = ref
        .watch(explainItChallengeLeaderboardProvider)
        .valueOrNull
        ?.me
        ?.rank;
    final medal = switch (rank) {
      1 => '🥇',
      2 => '🥈',
      3 => '🥉',
      _ => '🏆',
    };
    final locale = ref.watch(contentLocaleProvider);
    return Semantics(
      button: true,
      label: ContentLocaleResolver.explainItRankA11y(locale, rank),
      child: CurrencyChip(
        leading: Text(medal, style: AppTheme.emoji(16)),
        label: rank == null ? '' : '#$rank',
        onTap: () => showExplainItLeaderboardSheet(context),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.locale,
    required this.best,
    required this.onChallenge,
  });

  final ContentLocale locale;
  final int best;
  final VoidCallback onChallenge;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            ExplainItColors.heroTop,
            ExplainItColors.primary,
            ExplainItColors.heroBottom,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: ExplainItColors.heroBottom.withValues(alpha: 0.18),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Explain It',
                        style: AppTheme.latin(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      ContentLocaleResolver.explainItTagline(locale),
                      style: textStyle(
                        fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.92),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Image.asset(
                'assets/images/explain_it/intro_hero_v2.png',
                width: 100,
                height: 100,
                fit: BoxFit.contain,
                excludeFromSemantics: true,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.tips_and_updates_rounded,
                  size: 64,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onChallenge,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.bananaYellow,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.bolt_rounded,
                        color: ExplainItColors.navy,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ContentLocaleResolver.explainItChallengeRow(locale),
                            style: textStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: ExplainItColors.navy,
                            ),
                          ),
                          if (best > 0)
                            Text(
                              ContentLocaleResolver.explainItBestPoints(
                                locale,
                                best,
                              ),
                              style: textStyle(
                                fontSize: 12,
                                color: AppColors.mutedGray,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.play_arrow_rounded,
                      color: ExplainItColors.primary,
                      size: 28,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.locale,
    required this.title,
    required this.color,
    required this.count,
  });

  final ContentLocale locale;
  final String title;
  final Color color;
  final int count;

  @override
  Widget build(BuildContext context) {
    final textStyle = ContentLocaleResolver.isEnglish(locale)
        ? AppTheme.latin
        : AppTheme.thai;
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 24, 2, 12),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: textStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: ExplainItColors.navy,
              ),
            ),
          ),
          Text(
            ContentLocaleResolver.explainItTopicCount(locale, count),
            style: textStyle(fontSize: 12, color: AppColors.mutedGray),
          ),
        ],
      ),
    );
  }
}

class _TopicGrid extends StatelessWidget {
  const _TopicGrid({
    required this.locale,
    required this.topics,
    required this.doneFor,
    required this.onTap,
  });

  final ContentLocale locale;
  final List<ExplainItTopic> topics;
  final int Function(String topicId) doneFor;
  final ValueChanged<ExplainItTopic> onTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 12.0;
        final columns =
            constraints.maxWidth < 300 ||
                MediaQuery.textScalerOf(context).scale(14) > 20
            ? 1
            : 2;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final t in topics)
              SizedBox(
                width: width,
                child: _TopicCard(
                  locale: locale,
                  topic: t,
                  done: doneFor(t.id),
                  onTap: () => onTap(t),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _TopicCard extends StatelessWidget {
  const _TopicCard({
    required this.locale,
    required this.topic,
    required this.done,
    required this.onTap,
  });

  final ContentLocale locale;
  final ExplainItTopic topic;
  final int done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final total = topic.poolSize < 0 ? 0 : topic.poolSize;
    final count = done.clamp(0, total);
    final fraction = total == 0 ? 0.0 : count / total;
    final label = ContentLocaleResolver.explainItWordsProgress(
      locale,
      count,
      total,
    );
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: AppColors.charcoal.withValues(alpha: 0.035),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
            color: Colors.white,
          ),
          child: Opacity(
            opacity: topic.locked ? 0.5 : 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _TopicIcon(topicId: topic.id),
                    const Spacer(),
                    if (topic.locked)
                      const Icon(
                        Icons.lock_rounded,
                        size: 18,
                        color: AppColors.mutedGray,
                      )
                    else
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: AppColors.mutedGray,
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: MediaQuery.textScalerOf(context).scale(14) * 2.8,
                  child: Text(
                    topic.titleFor(english: en),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: ExplainItColors.navy,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: textStyle(
                          fontSize: 11,
                          color: AppColors.mutedGray,
                        ),
                      ),
                    ),
                    Text(
                      '${(fraction * 100).round()}%',
                      style: textStyle(
                        fontSize: 11,
                        color: ExplainItColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: fraction,
                  minHeight: 5,
                  borderRadius: BorderRadius.circular(99),
                  color: ExplainItColors.progress,
                  backgroundColor: ExplainItColors.progressTrack,
                  semanticsLabel: label,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Same navy / banana-yellow visual language as the Word Cards pack icons.
class _TopicIcon extends StatelessWidget {
  const _TopicIcon({required this.topicId});
  final String topicId;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/explain_it/pack_$topicId.png',
      width: 52,
      height: 52,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
      errorBuilder: (_, __, ___) => const SizedBox(
        width: 52,
        height: 52,
        child: Icon(
          Icons.chat_bubble_outline_rounded,
          size: 28,
          color: ExplainItColors.navy,
        ),
      ),
    );
  }
}
