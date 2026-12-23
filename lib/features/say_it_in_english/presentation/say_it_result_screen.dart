import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../learn/data/foundation_path_providers.dart';
import '../../membership/membership_providers.dart';
import '../../learn/learn_navigation.dart';
import '../../minigames/presentation/minigame_result_view.dart';
import '../../learn/domain/foundation_path.dart';
import '../../ui_v2/domain/ui_v2_game_result_copy.dart';
import '../../ui_v2/domain/ui_version.dart';
import '../../ui_v2/presentation/ui_v2_game_celebration.dart';
import '../../ui_v2/presentation/ui_v2_game_flow.dart';
import '../../ui_v2/presentation/ui_v2_game_result.dart';
import '../../ui_v2/presentation/ui_v2_game_share.dart';
import '../../../domain/entities/entities.dart';
import '../data/say_it_providers.dart';
import '../domain/say_it_pools.dart';
import '../domain/say_it_progress.dart';
import '../domain/say_it_result.dart';
import '../domain/say_it_topics.dart';

class SayItResultScreen extends ConsumerStatefulWidget {
  const SayItResultScreen({
    super.key,
    required this.topicId,
    required this.args,
  });

  final String topicId;
  final SayItResultArgs? args;

  @override
  ConsumerState<SayItResultScreen> createState() => _SayItResultScreenState();
}

class _SayItResultScreenState extends ConsumerState<SayItResultScreen> {
  final AudioPlayer _bgmPlayer = AudioPlayer();
  bool _bgmStarted = false;
  Future<StreakActivity?>? _streak;
  MiniGameRewardResult? _pathReward;
  bool _rewardsSettled = false;
  UiV2GameResultCopy? _v2Copy;
  bool _leaving = false;

  bool _useV2({bool watch = false}) => uiV2GameIntroApplies(
        version: watch
            ? ref.watch(uiVersionProvider)
            : ref.read(uiVersionProvider),
        itemId: widget.topicId,
        kind: FoundationNodeType.sayIt,
        path: uiV2OwningPath(
          widget.topicId,
          foundation: (watch
                  ? ref.watch(foundationV2PathProvider)
                  : ref.read(foundationV2PathProvider))
              .valueOrNull,
          adventure: (watch
                  ? ref.watch(adventureA2PathProvider)
                  : ref.read(adventureA2PathProvider))
              .valueOrNull,
        ),
      );

  SayItResultArgs get _args =>
      widget.args ?? SayItResultArgs(topicId: widget.topicId, rounds: const []);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_useV2()) unawaited(_playBgmOnce());
      _streak = _recordStreak();
      unawaited(_completeFoundationPathNode());
      if (!SayItTopics.isFoundationTopic(widget.topicId)) {
        unawaited(recordPresaleGamePlay(ref));
      }
    });
  }

  Future<StreakActivity?> _recordStreak() async {
    try {
      final streak =
          await ref.read(miniGameRepositoryProvider).recordStreakActivity();
      ref.invalidate(userProfileProvider);
      ref.invalidate(streakProvider);
      return streak;
    } catch (_) {
      return null;
    }
  }

  /// v2 page: one short ding as the score lands (no long music).
  Future<void> _playV2DingOnce() async {
    if (_bgmStarted) return;
    _bgmStarted = true;
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    try {
      await _bgmPlayer.setReleaseMode(ReleaseMode.release);
      await _bgmPlayer.play(AssetSource('audio/lesson_result_ding.wav'));
    } catch (e) {
      debugPrint('Say It result ding failed: $e');
    }
  }

  Future<void> _continueV2() async {
    if (_leaving) return;
    setState(() => _leaving = true);
    final streak = await (_streak ?? Future.value(null))
        .timeout(const Duration(seconds: 4), onTimeout: () => null);
    if (!mounted) return;
    continueAfterUiV2Game(
      context,
      ref,
      contentId: widget.topicId,
      streak: streak,
      nextRoute: learnPathRouteAfter(widget.topicId) ?? '/train',
    );
  }

  Widget _buildV2(ContentLocale locale, int correct, int total) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final unit = en ? 'sentences' : 'ประโยค';
    final copy = _v2Copy ??= takeUiV2GameResultCopy(
      prefs: ref.read(sharedPreferencesProvider),
      tier: uiV2GameTierFor(correct: correct, total: total),
      locale: locale,
      unit: unit,
    );
    const gameName = 'Say It in English';
    return UiV2GameCelebrationGate(
      celebrate: true,
      locale: locale,
      correct: correct,
      total: total,
      rewards: uiV2GameCelebrationRewards(_pathReward),
      rewardsSettled: _rewardsSettled,
      onResultShown: () => unawaited(_playV2DingOnce()),
      result: Scaffold(
      backgroundColor: const Color(0xFFFFFCF8),
      body: UiV2GameResultBody(
        locale: locale,
        gameName: gameName,
        unit: unit,
        correct: correct,
        total: total,
        elapsedSec: _args.elapsedSec,
        copy: copy,
        misses: [
          for (final r in _args.rounds)
            if (!r.success)
              UiV2GameMiss(text: r.answerEn, translation: r.promptTh),
        ],
        leaving: _leaving,
        onContinue: _continueV2,
        onReplay: () =>
            context.go('/games/say-it-in-english/${widget.topicId}/intro'),
        onSpeak: (text) => unawaited(ref.read(ttsServiceProvider).speak(text)),
        onShare: (origin) => unawaited(
          shareUiV2GameResult(
            context: context,
            locale: locale,
            sharePositionOrigin: origin,
            data: UiV2GameShareData(
              copy: copy,
              gameName: gameName,
              correct: correct,
              total: total,
              english: en,
            ),
          ),
        ),
      ),
    ),
    );
  }

  Future<void> _completeFoundationPathNode() async {
    if (!SayItTopics.isFoundationTopic(widget.topicId)) {
      if (mounted) setState(() => _rewardsSettled = true);
      return;
    }
    try {
      final result = _args;
      final total =
          result.totalCount == 0 ? SayItPools.dealCount : result.totalCount;
      final reward = await ref.read(sayItRepositoryProvider).completeTopic(
            widget.topicId,
            correctCount: result.correctCount,
            totalCount: total,
            hintsUsed: result.hintsUsed,
          );
      if (mounted) setState(() => _pathReward = reward);
      await rememberUiV2GameBadges(ref);
      await refreshLearnPaths(ref);
      ref.invalidate(userProfileProvider);
    } catch (_) {}
    if (mounted) setState(() => _rewardsSettled = true);
  }

  @override
  void dispose() {
    unawaited(_bgmPlayer.dispose());
    super.dispose();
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
      debugPrint('Say It result BGM failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final topic = SayItTopics.byId(widget.topicId);
    final result = _args;
    final correct = result.correctCount;
    final total =
        result.totalCount == 0 ? SayItPools.dealCount : result.totalCount;
    ref.watch(sayItDiscoveredProvider);
    final discoveredAfter =
        ref.read(sayItDiscoveredProvider.notifier).countFor(widget.topicId);
    final discoveredBefore =
        (result.discoveredBefore ?? discoveredAfter).clamp(0, discoveredAfter);
    final seenThisRound = result.rounds.map((r) => r.itemId).toSet().length;
    final poolTotal = [
      result.poolSize ?? topic?.poolSize ?? SayItPools.poolSize(widget.topicId),
      discoveredAfter,
      seenThisRound,
    ].reduce((a, b) => a > b ? a : b);
    final isPerfect =
        correct == total && total == SayItPools.dealCount && total > 0;
    if (_useV2(watch: true)) return _buildV2(locale, correct, total);

    return MinigameResultView(
      theme: MinigameResultTheme.sayIt,
      correct: correct,
      total: total,
      perfect: isPerfect,
      textStyle: textStyle,
      subtitle: isPerfect
          ? ContentLocaleResolver.sayItResultPerfectTitle(locale)
          : (en
              ? 'You said $correct out of $total'
              : 'พูดได้ $correct จาก $total ประโยค'),
      extra: _DiscoveredCard(
        discoveredBefore: discoveredBefore,
        discoveredAfter: discoveredAfter,
        poolTotal: poolTotal == 0 ? 20 : poolTotal,
        locale: locale,
        textStyle: textStyle,
      ),
      detailsTitle: result.rounds.isEmpty
          ? null
          : (en ? 'Your sentences' : 'ประโยคของคุณ'),
      details: result.rounds.isEmpty
          ? null
          : Column(
              children: [
                for (final r in result.rounds)
                  MinigameResultRow(
                    success: r.success,
                    text: r.answerEn,
                    subtext: r.promptTh,
                  ),
              ],
            ),
      playAgainLabel: en ? 'Play Again' : 'เล่นอีกครั้ง',
      onPlayAgain: () =>
          context.go('/games/say-it-in-english/${widget.topicId}/intro'),
      primaryLabel: ContentLocaleResolver.sayItContinueCta(locale),
      onPrimary: () {
        if (SayItTopics.isFoundationTopic(widget.topicId)) {
          final next = learnPathRouteAfter(widget.topicId);
          goLearnPathRoute(context, next ?? '/train');
          return;
        }
        context.go('/games/say-it-in-english');
      },
    );
  }
}

class _DiscoveredCard extends StatefulWidget {
  const _DiscoveredCard({
    required this.discoveredBefore,
    required this.discoveredAfter,
    required this.poolTotal,
    required this.locale,
    required this.textStyle,
  });

  final int discoveredBefore;
  final int discoveredAfter;
  final int poolTotal;
  final ContentLocale locale;
  final TextStyle Function({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
  }) textStyle;

  @override
  State<_DiscoveredCard> createState() => _DiscoveredCardState();
}

class _DiscoveredCardState extends State<_DiscoveredCard>
    with SingleTickerProviderStateMixin {
  static const _navy = Color(0xFF1E3A5F);
  static const _startDelay = Duration(milliseconds: 820);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  late final Animation<double> _progress = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );
  Timer? _startTimer;

  @override
  void initState() {
    super.initState();
    _startTimer = Timer(_startDelay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _startTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final before = widget.discoveredBefore;
    final after = widget.discoveredAfter;
    final total = widget.poolTotal;
    final gain = after - before;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F7),
        borderRadius: BorderRadius.circular(16),
      ),
      child: AnimatedBuilder(
        animation: _progress,
        builder: (context, _) {
          final t = _progress.value;
          final shown = (before + (after - before) * t).round();
          final done = _controller.isCompleted;
          return Row(
            children: [
              AnimatedScale(
                scale: done && gain > 0 ? 1.12 : 1.0,
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutBack,
                child: Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE8F5E9),
                    shape: BoxShape.circle,
                  ),
                  child: Text('🌱', style: AppTheme.emoji(22)),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ContentLocaleResolver.sayItResultDiscoveredLine(
                        widget.locale,
                        shown,
                        total,
                      ),
                      style: AppTheme.latin(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: _navy,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: total == 0
                            ? 0
                            : ((before + (after - before) * t) / total)
                                .clamp(0.0, 1.0),
                        minHeight: 6,
                        backgroundColor: const Color(0xFFE3E5EA),
                        valueColor: const AlwaysStoppedAnimation(
                          AppColors.accentGreen,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    AnimatedOpacity(
                      opacity: done ? 1 : 0,
                      duration: const Duration(milliseconds: 250),
                      child: Text(
                        ContentLocaleResolver.sayItResultThisRound(
                          widget.locale,
                          gain,
                        ),
                        style: widget.textStyle(
                          fontSize: 13,
                          fontWeight: gain > 0 ? FontWeight.w700 : null,
                          color: gain > 0
                              ? AppColors.accentGreen
                              : AppColors.mutedGray,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
