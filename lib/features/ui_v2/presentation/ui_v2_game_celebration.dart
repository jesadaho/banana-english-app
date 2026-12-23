import 'package:flutter/material.dart';

import '../../../core/config/content_locale.dart';
import '../../../domain/entities/entities.dart';
import '../domain/ui_v2_lesson_stats.dart';
import 'ui_v2_celebration.dart';

/// Path-game finish: celebration film, then the result page.
/// New Words skips the film and opens the result directly.
class UiV2GameCelebrationGate extends StatefulWidget {
  const UiV2GameCelebrationGate({
    super.key,
    required this.celebrate,
    required this.locale,
    required this.correct,
    required this.total,
    required this.result,
    this.rewards,
    this.rewardsSettled = false,
    this.castTurn = 0,
    this.onResultShown,
  });

  final bool celebrate;
  final ContentLocale locale;
  final int correct;
  final int total;
  final Widget result;
  final SessionRewardSummary? rewards;
  final bool rewardsSettled;
  final int castTurn;
  final VoidCallback? onResultShown;

  @override
  State<UiV2GameCelebrationGate> createState() =>
      _UiV2GameCelebrationGateState();
}

class _UiV2GameCelebrationGateState extends State<UiV2GameCelebrationGate> {
  late bool _celebrationDone = !widget.celebrate;
  bool _announcedResult = false;

  @override
  void didUpdateWidget(covariant UiV2GameCelebrationGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.celebrate) _celebrationDone = true;
  }

  void _showResult() {
    if (_celebrationDone) return;
    setState(() => _celebrationDone = true);
  }

  @override
  Widget build(BuildContext context) {
    if (!_celebrationDone) {
      return Scaffold(
        backgroundColor: const Color(0xFF1A2740),
        body: UiV2Celebration(
          locale: widget.locale,
          level: uiV2GameCelebrationLevel(
            correct: widget.correct,
            total: widget.total,
          ),
          rewards: widget.rewards,
          rewardsSettled: widget.rewardsSettled,
          castTurn: widget.castTurn,
          onContinue: _showResult,
        ),
      );
    }
    if (!_announcedResult) {
      _announcedResult = true;
      final shown = widget.onResultShown;
      if (shown != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => shown());
      }
    }
    return widget.result;
  }
}

/// XP and gems for the celebration panel, from a mini-game claim.
SessionRewardSummary? uiV2GameCelebrationRewards(MiniGameRewardResult? reward) {
  if (reward == null) return null;
  final streak = reward.streak;
  return SessionRewardSummary(
    xpEarned: reward.xpEarned,
    seedsEarned: reward.seedsEarned,
    ratingLabel: '',
    streakDays: streak?.streakDays ?? 0,
    previousStreakDays: streak?.previousStreakDays ?? 0,
    balances: const RewardBalances(bananas: 0, xp: 0, seeds: 0),
    isDailyMission: false,
    streakBonus: streak?.streakBonus,
    streakIncreased: streak?.streakIncreased,
  );
}

MiniGameRewardResult miniGameRewardFromJson(Map<String, dynamic>? data) {
  final json = data ?? const <String, dynamic>{};
  return MiniGameRewardResult(
    xpEarned: (json['xpEarned'] as num?)?.toInt() ?? 0,
    seedsEarned: (json['seedsEarned'] as num?)?.toInt() ?? 0,
    alreadyClaimed: json['alreadyClaimed'] as bool? ?? false,
    streak: StreakActivity.fromJson(json),
  );
}
