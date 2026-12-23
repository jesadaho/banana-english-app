import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/currency_chip_row.dart';
import '../../../core/widgets/game_leaderboard.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../domain/entities/entities.dart';
import '../../events/data/events_repository.dart';
import '../../events/presentation/event_banner.dart';
import '../../events/presentation/event_leaderboard_tabs.dart';
import '../domain/emoji_speak_progress.dart';
import '../domain/emoji_speak_endless_progress.dart';
import '../domain/emoji_speak_event_themes.dart';
import '../domain/emoji_speak_world_map.dart';
import 'widgets/emoji_speak_confirm_sheet.dart';

const _purple = Color(0xFF7040C7);
const _navy = Color(0xFF1E3A5F);
const _background = Color(0xFFF8F5FC);

/// Illustrated pack hub — packs are open like Word Cards / other Games hubs.
class EmojiSpeakIntroScreen extends ConsumerStatefulWidget {
  const EmojiSpeakIntroScreen({super.key});
  @override
  ConsumerState<EmojiSpeakIntroScreen> createState() =>
      _EmojiSpeakIntroScreenState();
}

class _EmojiSpeakIntroScreenState extends ConsumerState<EmojiSpeakIntroScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          GoRouterState.of(context).uri.queryParameters['board'] == 'event') {
        _showBoard();
      }
    });
  }

  void _showBoard({bool? event}) {
    final locale = ref.read(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final initialEvent = event ??
        GoRouterState.of(context).uri.queryParameters['board'] == 'event';
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: _background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.85,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: _WeeklyLeaderboardCard(
              initialEvent: initialEvent,
              locale: locale,
              english: en,
              textStyle: en ? AppTheme.latin : AppTheme.thai,
              purple: _purple,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final style = en ? AppTheme.latin : AppTheme.thai;
    final completed = ref.watch(emojiSpeakCompletedProvider);
    final perfect = ref.watch(emojiSpeakPerfectProvider);
    final best = ref.watch(emojiSpeakEndlessHighScoreProvider);
    final rank = ref
        .watch(emojiSpeakEndlessWeeklyLeaderboardProvider)
        .valueOrNull
        ?.me
        ?.rank;
    final stages = EmojiSpeakWorldMap.stages;
    final event = ref.watch(eventForGameProvider('emoji_speak_endless'));
    final forcedTheme = ref.watch(emojiSpeakDebugThemeProvider);
    final christmasEndsAt = event?.topicId == EmojiSpeakEventThemes.christmasId
        ? event!.endsAt
        : forcedTheme == EmojiSpeakEventThemes.christmasId
            ? DateTime(DateTime.now().year, 12, 31, 23, 59)
            : null;
    const groups = ['พื้นฐาน', 'เกี่ยวกับฉัน', 'ชีวิตประจำวัน', 'เรื่องราว'];

    void openPack(EmojiSpeakMapStage stage) {
      showFoundationEmojiSpeakConfirmSheet(
        context,
        ref,
        poolId: stage.poolId,
        titleEn: stage.titleEn,
        titleTh: stage.titleTh,
      );
    }

    return Scaffold(
      backgroundColor: _background,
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
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      size: 26,
                      color: _navy,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      ContentLocaleResolver.navGames(locale),
                      textAlign: TextAlign.center,
                      style: style(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: _navy,
                      ),
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: ContentLocaleResolver.emojiSpeakWeeklyLeaderboard(
                      locale,
                    ),
                    child: CurrencyChip(
                      leading: Text('🏆', style: AppTheme.emoji(16)),
                      label: rank == null ? '' : '#$rank',
                      onTap: _showBoard,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                children: [
                  ActiveEventBanners(
                    gameKey: 'emoji_speak_endless',
                    onOpenBoard: () => _showBoard(event: true),
                    onPlay: () =>
                        showEmojiSpeakEndlessConfirmSheet(context, ref),
                  ),
                  _Hero(
                    english: en,
                    best: best,
                    christmasEndsAt: christmasEndsAt,
                    onPlay: () =>
                        showEmojiSpeakEndlessConfirmSheet(context, ref),
                  ),
                  for (final group in groups) ...[
                    _GroupHeader(
                      title: ContentLocaleResolver.wordCardsGroupLabel(
                        locale,
                        group,
                      ),
                      english: en,
                      total: stages
                          .where((s) => _groupFor(s.poolId) == group)
                          .length,
                      done: stages
                          .where(
                            (s) =>
                                _groupFor(s.poolId) == group &&
                                completed.contains(s.poolId),
                          )
                          .length,
                    ),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        const gap = 12.0;
                        final columns = constraints.maxWidth < 300 ||
                                MediaQuery.textScalerOf(context).scale(14) > 20
                            ? 1
                            : 2;
                        final width =
                            (constraints.maxWidth - gap * (columns - 1)) /
                                columns;
                        return Wrap(
                          spacing: gap,
                          runSpacing: gap,
                          children: [
                            for (final stage in stages.where(
                              (s) => _groupFor(s.poolId) == group,
                            ))
                              SizedBox(
                                width: width,
                                child: _PackCard(
                                  stage: stage,
                                  english: en,
                                  completed: completed.contains(stage.poolId),
                                  perfect: perfect.contains(stage.poolId),
                                  locked: false,
                                  onTap: () => openPack(stage),
                                ),
                              ),
                          ],
                        );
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

String _groupFor(String id) {
  if (id.contains('ee_about_me')) return 'เกี่ยวกับฉัน';
  if (id.contains('ee_everyday_life')) return 'ชีวิตประจำวัน';
  if (id.contains('ee_stories')) return 'เรื่องราว';
  return 'พื้นฐาน';
}

typedef _TextStyleBuilder = TextStyle Function({
  double? fontSize,
  FontWeight? fontWeight,
  Color? color,
  double? height,
});

class _Hero extends StatelessWidget {
  const _Hero({
    required this.english,
    required this.best,
    required this.onPlay,
    this.christmasEndsAt,
  });
  final bool english;
  final int best;
  final VoidCallback onPlay;

  /// Set while a `christmas` Emoji Speak event runs: night-green card.
  final DateTime? christmasEndsAt;

  static const _thMonths = [
    'ม.ค.',
    'ก.พ.',
    'มี.ค.',
    'เม.ย.',
    'พ.ค.',
    'มิ.ย.',
    'ก.ค.',
    'ส.ค.',
    'ก.ย.',
    'ต.ค.',
    'พ.ย.',
    'ธ.ค.',
  ];
  static const _enMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  String _until(DateTime ends) {
    // An event ending at 00:00 on 1 Jan reads "until 31 Dec".
    final d = ends.subtract(const Duration(minutes: 1));
    return english
        ? 'until ${d.day} ${_enMonths[d.month - 1]}'
        : 'ถึง ${d.day} ${_thMonths[d.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final style = english ? AppTheme.latin : AppTheme.thai;
    final xmas = christmasEndsAt != null;
    const night = Color(0xFF123B2C);
    const gold = Color(0xFFFFD93D);
    final accent = xmas ? night : _purple;
    return Container(
      padding: const EdgeInsets.all(18),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: xmas
              ? const [Color(0xFF1F5C45), night, Color(0xFF0B2A1F)]
              : const [Color(0xFF9362DC), _purple, Color(0xFF552C96)],
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.18),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (xmas) ...[
            for (final (x, y, r) in const [
              (0.42, 0.04, 2.5),
              (0.60, 0.20, 1.6),
              (0.05, 0.62, 1.8),
              (0.50, 0.48, 1.4),
              (0.92, 0.58, 2.2),
            ])
              Positioned.fill(
                child: Align(
                  alignment: Alignment(x * 2 - 1, y * 2 - 1),
                  child: Container(
                    width: r * 2,
                    height: r * 2,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.7),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
          ],
          Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Emoji Speak',
                            style: AppTheme.latin(
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          english
                              ? 'Look at the emoji.\nSay the word in English.'
                              : 'ดูอีโมจิ แล้วพูด\nคำศัพท์เป็นภาษาอังกฤษ',
                          style: style(
                            fontSize: 14,
                            height: 1.5,
                            color: Colors.white,
                          ),
                        ),
                        if (xmas) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: gold,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${english ? '🎄 Christmas Edition' : '🎄 ฉบับคริสต์มาส'}'
                              ' · ${_until(christmasEndsAt!)}',
                              style: AppTheme.thai(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: night,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Image.asset(
                    'assets/images/emoji_speak/game_icon.webp',
                    width: 90,
                    height: 90,
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  onTap: onPlay,
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: xmas
                                ? const Color(0xFFE53935)
                                : AppColors.bananaYellow,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: xmas
                              ? Text('🎄', style: AppTheme.emoji(22))
                              : const Icon(
                                  Icons.all_inclusive_rounded,
                                  color: _navy,
                                ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                xmas
                                    ? 'Christmas Challenge'
                                    : 'Endless Challenge',
                                style: style(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: _navy,
                                ),
                              ),
                              if (xmas || best > 0)
                                Text(
                                  [
                                    if (xmas)
                                      english
                                          ? 'Scores count for the event'
                                          : 'คะแนนนับเข้า event',
                                    if (best > 0)
                                      english
                                          ? 'Best score $best'
                                          : 'คะแนนสูงสุด $best',
                                  ].join(' · '),
                                  style: style(
                                    fontSize: 12,
                                    color: AppColors.mutedGray,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.play_arrow_rounded,
                          color: xmas ? const Color(0xFFE53935) : _purple,
                          size: 28,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({
    required this.title,
    required this.english,
    required this.done,
    required this.total,
  });
  final String title;
  final bool english;
  final int done;
  final int total;
  @override
  Widget build(BuildContext context) {
    final style = english ? AppTheme.latin : AppTheme.thai;
    final label =
        english ? '$done/$total completed' : 'จบแล้ว $done/$total หมวด';
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 24, 2, 12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: style(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: _navy,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: style(fontSize: 11, color: AppColors.mutedGray),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: total == 0 ? 0 : done / total,
            minHeight: 4,
            borderRadius: BorderRadius.circular(99),
            color: _purple,
            backgroundColor: const Color(0xFFEAE2F4),
            semanticsLabel: label,
          ),
        ],
      ),
    );
  }
}

class _PackCard extends ConsumerWidget {
  const _PackCard({
    required this.stage,
    required this.english,
    required this.completed,
    required this.perfect,
    required this.locked,
    required this.onTap,
  });
  final EmojiSpeakMapStage stage;
  final bool english;
  final bool completed;
  final bool perfect;
  final bool locked;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final practiced = ref.watch(emojiSpeakPracticedProvider(stage.poolId));
    final catalog = ref.watch(emojiSpeakPracticeCatalogProvider);
    final keys = catalog.valueOrNull?[stage.poolId];
    final total = keys?.length;
    final done =
        keys == null ? practiced.length : practiced.intersection(keys).length;
    final progressLabel = english
        ? (total == null
            ? 'Practiced $done questions'
            : 'Practiced $done/$total questions')
        : (total == null ? 'ฝึกแล้ว $done ข้อ' : 'ฝึกแล้ว $done/$total ข้อ');
    final style = english ? AppTheme.latin : AppTheme.thai;
    final status = locked
        ? (english ? 'Locked' : 'ยังไม่ปลดล็อก')
        : perfect
            ? (english ? 'Perfect round' : 'เคยตอบถูกครบ')
            : completed
                ? (english ? 'Completed' : 'เล่นจบแล้ว')
                : (english ? 'Ready to play' : 'พร้อมฝึก');
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Opacity(
            opacity: locked ? 0.5 : 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Image.asset(
                      'assets/images/word_cards/${stage.poolId}.webp',
                      width: 52,
                      height: 52,
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                    ),
                    const Spacer(),
                    Icon(
                      locked
                          ? Icons.lock_outline_rounded
                          : perfect
                              ? Icons.star_rounded
                              : completed
                                  ? Icons.check_circle_rounded
                                  : Icons.chevron_right_rounded,
                      color: perfect && !locked
                          ? const Color(0xFFE4AC16)
                          : completed && !locked
                              ? _purple
                              : AppColors.mutedGray,
                      size: 21,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: MediaQuery.textScalerOf(context).scale(14) * 2.8,
                  child: Text(
                    english ? stage.titleEn : stage.titleTh,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: style(
                      fontSize: 14,
                      height: 1.4,
                      fontWeight: FontWeight.w800,
                      color: _navy,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  locked ? status : progressLabel,
                  style: style(fontSize: 11, color: AppColors.mutedGray),
                ),
                const SizedBox(height: 8),
                if (total != null && total > 0)
                  LinearProgressIndicator(
                    value: done / total,
                    minHeight: 5,
                    borderRadius: BorderRadius.circular(99),
                    color: _purple,
                    backgroundColor: const Color(0xFFEAE2F4),
                    semanticsLabel: progressLabel,
                  )
                else if (catalog.isLoading)
                  const SizedBox(height: 5)
                else
                  InkWell(
                    onTap: () =>
                        ref.invalidate(emojiSpeakPracticeCatalogProvider),
                    child: Text(
                        english ? 'Retry progress' : 'โหลดข้อมูลอีกครั้ง',
                        style: style(fontSize: 11, color: _purple)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WeeklyLeaderboardCard extends ConsumerWidget {
  const _WeeklyLeaderboardCard({
    required this.initialEvent,
    required this.locale,
    required this.english,
    required this.textStyle,
    required this.purple,
  });

  final bool initialEvent;
  final ContentLocale locale;
  final bool english;
  final _TextStyleBuilder textStyle;
  final Color purple;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(homeProfileProvider);
    final localHigh = ref.watch(emojiSpeakEndlessHighScoreProvider);
    final boardAsync = ref.watch(emojiSpeakEndlessWeeklyLeaderboardProvider);

    final board = boardAsync.asData?.value;
    final top = board?.top ?? const <EmojiSpeakEndlessLeaderboardEntry>[];
    final me = board?.me;
    final resetsIn = board?.resetsIn.trim() ?? '';
    final youScore = me?.score ?? localHigh;
    final youRank = me?.rank;
    final youInTop = top.any((row) => row.isYou);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Text('🏆', style: TextStyle(fontSize: 16)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  ContentLocaleResolver.emojiSpeakWeeklyLeaderboard(locale),
                  style: textStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.headingBrown,
                  ),
                ),
              ),
              if (resetsIn.isNotEmpty)
                Text(
                  ContentLocaleResolver.emojiSpeakResetsIn(locale, resetsIn),
                  style: textStyle(fontSize: 11, color: AppColors.mutedGray),
                ),
            ],
          ),
          const SizedBox(height: 10),
          EventOrClassicBoard(
            english: english,
            eventLabel: english ? 'Event' : 'อีเวนต์',
            classicLabel: english ? 'All-time' : 'ตลอดกาล',
            initialEvent: initialEvent,
            eventTab: EventBoardList(
              gameKey: 'emoji_speak_endless',
              english: english,
              accent: purple,
              textStyle: textStyle,
            ),
            classicTab: Column(
              children: [
                if (boardAsync.isLoading && board == null)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                else if (boardAsync.hasError && board == null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Column(
                      children: [
                        Text(
                          english
                              ? 'Couldn\'t load leaderboard'
                              : 'โหลดกระดานไม่สำเร็จ',
                          style: textStyle(
                            fontSize: 13,
                            color: AppColors.mutedGray,
                          ),
                        ),
                        TextButton(
                          onPressed: () => ref.invalidate(
                            emojiSpeakEndlessWeeklyLeaderboardProvider,
                          ),
                          child: Text(
                            english ? 'Retry' : 'ลองอีกครั้ง',
                            style: textStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: purple,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else if (top.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      english
                          ? 'Be the first on the board!'
                          : 'เป็นคนแรกบนกระดานเลย!',
                      style: textStyle(
                        fontSize: 13,
                        color: AppColors.mutedGray,
                      ),
                    ),
                  )
                else
                  for (final row in top)
                    GameLeaderboardRow(
                      name: row.name,
                      score: '${row.score}',
                      rank: row.rank,
                      avatar: row.isYou
                          ? const UserAvatar(
                              size: 40,
                              borderWidth: 0,
                              showShadow: false,
                              showMembershipFrame: true,
                            )
                          : GameLeaderboardAvatar(
                              avatarId: row.avatarId ?? 'bogy',
                              size: 40,
                              membership: row.subscriptionTier,
                            ),
                      textStyle: textStyle,
                      highlight: row.isYou,
                      accent: purple,
                      youLabel: row.isYou,
                    ),
                if (!youInTop)
                  GameLeaderboardRow(
                    name: profile.userName.isEmpty
                        ? ContentLocaleResolver.emojiSpeakYou(locale)
                        : profile.userName,
                    score: '$youScore',
                    rank: youRank ?? 0,
                    avatar: const UserAvatar(
                      size: 40,
                      borderWidth: 0,
                      showShadow: false,
                      showMembershipFrame: true,
                    ),
                    textStyle: textStyle,
                    highlight: true,
                    accent: purple,
                    youLabel: true,
                    hideRank: youRank == null || youRank <= 0,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
