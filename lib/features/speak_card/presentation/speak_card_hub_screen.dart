import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/currency_chip_row.dart';
import '../../events/presentation/event_banner.dart';
import '../data/word_cards_leaderboard.dart';
import '../data/word_cards_progress.dart';
import 'word_cards_pack_progress.dart';
import '../domain/speak_card_rules.dart';
import 'speak_card_routes.dart';
import 'speak_card_theme.dart';
import 'word_cards_leaderboard_sheet.dart';
import 'widgets/word_cards_confirm_sheet.dart';

/// Intro: hero banner (with Endless) + topic packs grouped like Emoji Speak.
class SpeakCardHubScreen extends ConsumerWidget {
  const SpeakCardHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final prefs = ref.watch(sharedPreferencesProvider);
    final best = prefs.getInt(SpeakCardRoutes.endlessBestKey) ?? 0;
    final packs = SpeakCardPack.all();
    final progress = ref.watch(wordCardsProgressProvider);
    final groups = <String>[
      for (final p in packs)
        if (packs.indexOf(p) == packs.indexWhere((x) => x.groupTh == p.groupTh))
          p.groupTh,
    ];

    return Scaffold(
      backgroundColor: SpeakCardColors.previewBg,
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
                      foregroundColor: SpeakCardColors.navy,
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
                        color: SpeakCardColors.navy,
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
                    gameKey: 'word_cards_endless',
                    onOpenBoard: () => showWordCardsLeaderboardSheet(
                      context,
                      initialEvent: true,
                    ),
                    onPlay: () => context.push(SpeakCardRoutes.endless),
                  ),
                  _Hero(
                    locale: locale,
                    best: best,
                    onEndless: () => context.push(SpeakCardRoutes.endless),
                  ),
                  // Board lives behind the header rank chip, like Emoji Speak.
                  const _EventBoardOpener(),
                  for (final group in groups) ...[
                    _SectionHeader(
                      locale: locale,
                      title: ContentLocaleResolver.wordCardsGroupLabel(
                        locale,
                        group,
                      ),
                      count: packs.where((p) => p.groupTh == group).length,
                    ),
                    _PackGrid(
                      locale: locale,
                      packs: [
                        for (final p in packs)
                          if (p.groupTh == group) p,
                      ],
                      completedFor: (id) => progress[id]?.length ?? 0,
                      onTap: (p) =>
                          showWordCardsConfirmSheet(context, ref, pack: p),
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
      showWordCardsLeaderboardSheet(context, initialEvent: true);
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Same chip as the banana / seed balance: 🏆 + this week's Endless rank.
class _RankPill extends ConsumerWidget {
  const _RankPill();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Trophy only until there is a rank (also while loading / offline).
    final rank = ref.watch(wordCardsLeaderboardProvider).valueOrNull?.me?.rank;
    final medal = switch (rank) {
      1 => '🥇',
      2 => '🥈',
      3 => '🥉',
      _ => '🏆',
    };
    final locale = ref.watch(contentLocaleProvider);
    return Semantics(
      button: true,
      label: ContentLocaleResolver.wordCardsRankA11y(locale, rank),
      child: CurrencyChip(
        leading: Text(medal, style: AppTheme.emoji(16)),
        label: rank == null ? '' : '#$rank',
        onTap: () => showWordCardsLeaderboardSheet(context),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.locale,
    required this.best,
    required this.onEndless,
  });

  final ContentLocale locale;
  final int best;
  final VoidCallback onEndless;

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
            SpeakCardColors.heroTop,
            SpeakCardColors.primary,
            SpeakCardColors.heroBottom,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: SpeakCardColors.heroBottom.withValues(alpha: 0.35),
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
                        'Word Cards',
                        style: AppTheme.latin(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      ContentLocaleResolver.wordCardsTagline(locale),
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
              const _CardFan(),
            ],
          ),
          const SizedBox(height: 16),
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onEndless,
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
                      child: Text('♾️', style: AppTheme.emoji(18)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ContentLocaleResolver.wordCardsEndlessRow(locale),
                            style: textStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: SpeakCardColors.navy,
                            ),
                          ),
                          if (best > 0)
                            Text(
                              ContentLocaleResolver.wordCardsBestWords(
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
                      color: SpeakCardColors.primary,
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

/// Three fanned cards: two emoji fronts and a green back in the middle.
class _CardFan extends StatelessWidget {
  const _CardFan();

  @override
  Widget build(BuildContext context) {
    Widget card(Widget child, {bool back = false}) => Container(
          width: 52,
          height: 72,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: back ? null : Colors.white,
            gradient: back
                ? const LinearGradient(
                    colors: [Color(0xFF7FD86B), SpeakCardColors.heroBottom],
                  )
                : null,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFFFE38A), width: 2),
            boxShadow: const [
              BoxShadow(
                color: Color(0x2E000000),
                blurRadius: 12,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: child,
        );
    return SizedBox(
      width: 110,
      height: 92,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 4,
            top: 14,
            child: Transform.rotate(
              angle: -0.24,
              child: card(Text('🐶', style: AppTheme.emoji(26))),
            ),
          ),
          Positioned(
            right: 4,
            top: 14,
            child: Transform.rotate(
              angle: 0.24,
              child: card(Text('🍎', style: AppTheme.emoji(26))),
            ),
          ),
          Positioned(
            left: 29,
            top: 2,
            child: card(
              Text(
                '?',
                style: AppTheme.latin(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              back: true,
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
    required this.count,
  });

  final ContentLocale locale;
  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final textStyle = ContentLocaleResolver.isEnglish(locale)
        ? AppTheme.latin
        : AppTheme.thai;
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 18, 2, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: textStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: SpeakCardColors.navy,
              ),
            ),
          ),
          Text(
            ContentLocaleResolver.wordCardsPackCount(locale, count),
            style: textStyle(fontSize: 12, color: AppColors.mutedGray),
          ),
        ],
      ),
    );
  }
}

class _PackGrid extends StatelessWidget {
  const _PackGrid({
    required this.locale,
    required this.packs,
    required this.completedFor,
    required this.onTap,
  });

  final ContentLocale locale;
  final List<SpeakCardPack> packs;
  final int Function(String packId) completedFor;
  final ValueChanged<SpeakCardPack> onTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 10.0;
        final width = (constraints.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final p in packs)
              SizedBox(
                width: width,
                child: _PackCard(
                  locale: locale,
                  pack: p,
                  completed: completedFor(p.id),
                  onTap: () => onTap(p),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _PackCard extends StatelessWidget {
  const _PackCard({
    required this.locale,
    required this.pack,
    required this.completed,
    required this.onTap,
  });

  final ContentLocale locale;
  final SpeakCardPack pack;
  final int completed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      elevation: 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: AppColors.charcoal.withValues(alpha: 0.07),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
            color: Colors.white,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Image.asset(
                'assets/images/word_cards/${pack.id}.webp',
                width: 48,
                height: 48,
                fit: BoxFit.contain,
                excludeFromSemantics: true,
              ),
              const SizedBox(height: 8),
              Text(
                pack.titleFor(english: en),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: SpeakCardColors.navy,
                ),
              ),
              const SizedBox(height: 8),
              WordCardsPackProgress(
                completed: completed,
                total: pack.items.length,
                english: en,
                textStyle: textStyle(fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
