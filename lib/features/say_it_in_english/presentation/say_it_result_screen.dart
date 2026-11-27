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

  SayItResultArgs get _args =>
      widget.args ?? SayItResultArgs(topicId: widget.topicId, rounds: const []);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_playBgmOnce());
      unawaited(_recordStreak());
      unawaited(_completeFoundationPathNode());
      if (!SayItTopics.isFoundationTopic(widget.topicId)) {
        unawaited(recordPresaleGamePlay(ref));
      }
    });
  }

  Future<void> _recordStreak() async {
    try {
      await ref.read(miniGameRepositoryProvider).recordStreakActivity();
      ref.invalidate(userProfileProvider);
      ref.invalidate(streakProvider);
    } catch (_) {}
  }

  Future<void> _completeFoundationPathNode() async {
    if (!SayItTopics.isFoundationTopic(widget.topicId)) return;
    try {
      final result = _args;
      final total =
          result.totalCount == 0 ? SayItPools.dealCount : result.totalCount;
      await ref.read(sayItRepositoryProvider).completeTopic(
            widget.topicId,
            correctCount: result.correctCount,
            totalCount: total,
            hintsUsed: result.hintsUsed,
          );
      await refreshLearnPaths(ref);
      ref.invalidate(userProfileProvider);
    } catch (_) {}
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
