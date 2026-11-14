import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/entities.dart';
import '../domain/daily_speak_local_feedback.dart';
import '../domain/daily_speak_sentence.dart';
import '../../speak_challenge/domain/speak_challenge_match.dart';
import '../../streak/domain/streak_motivation.dart';

class DailySpeakResultScreen extends ConsumerStatefulWidget {
  const DailySpeakResultScreen({
    super.key,
    required this.args,
  });

  final DailySpeakResultArgs? args;

  @override
  ConsumerState<DailySpeakResultScreen> createState() =>
      _DailySpeakResultScreenState();
}

class _DailySpeakResultScreenState
    extends ConsumerState<DailySpeakResultScreen> {
  static const _purple = Color(0xFF6B4EFF);

  final AudioPlayer _bgmPlayer = AudioPlayer();
  bool _bgmStarted = false;
  bool _claiming = false;
  Future<void>? _claimFuture;
  SessionRewardSummary? _rewards;
  bool _alreadyClaimed = false;
  String? _aiFeedback;

  DailySpeakResultArgs get _args =>
      widget.args ??
      const DailySpeakResultArgs(
        sentence: DailySpeakSentence(
          dayNumber: 1,
          id: 'fallback',
          en: 'Sometimes, the hardest step is simply getting started.',
          th: 'บางครั้งขั้นตอนที่ยากที่สุดคือการเริ่มต้น',
        ),
        transcript: '',
        tier: SpeakChallengeAnswerTier.closeEnough,
      );

  @override
  void initState() {
    super.initState();
    final preloaded = _args.aiFeedback?.trim();
    if (preloaded != null && preloaded.isNotEmpty) {
      _aiFeedback = preloaded;
    } else if (_args.transcript.trim().isNotEmpty) {
      _aiFeedback = dailySpeakLocalFeedback(
        transcript: _args.transcript,
        targetEn: _args.sentence.en,
        tier: _args.tier,
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_playBgmOnce());
      unawaited(_ensureRewardsClaimed());
    });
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
      debugPrint('Daily speak result BGM failed: $e');
    }
  }

  Future<void> _ensureRewardsClaimed() {
    return _claimFuture ??= _claimRewardsImpl();
  }

  Future<void> _claimRewardsImpl() async {
    if (_claiming) return _claimFuture ?? Future.value();
    _claiming = true;
    try {
      final result = await ref.read(dailySpeakRepositoryProvider).complete();
      if (!mounted) return;
      setState(() {
        _rewards = result.rewards;
        _alreadyClaimed = result.alreadyClaimed;
      });
      final prefs = ref.read(sharedPreferencesProvider);
      await markDailySpeakCompleted(prefs);
      ref.read(dailySpeakBannerTickProvider.notifier).state++;
      ref.invalidate(userProfileProvider);
      ref.invalidate(streakProvider);
    } catch (e) {
      debugPrint('Daily speak reward claim failed: $e');
      if (!mounted) return;
      // Still hide banner for the day after a successful speak attempt.
      final prefs = ref.read(sharedPreferencesProvider);
      await markDailySpeakCompleted(prefs);
      ref.read(dailySpeakBannerTickProvider.notifier).state++;
      setState(() {
        _rewards = const SessionRewardSummary(
          xpEarned: 0,
          seedsEarned: 0,
          ratingLabel: 'Speak Today',
          streakDays: 0,
          previousStreakDays: 0,
          streakIncreased: false,
          balances: RewardBalances(bananas: 0, xp: 0, seeds: 0),
          isDailyMission: false,
        );
        _alreadyClaimed = true;
      });
    }
  }

  Future<void> _onDone() async {
    await _ensureRewardsClaimed();
    if (!mounted) return;

    final rewards = _rewards;
    final today = DateTime.now();
    final dateKey =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

    if (rewards != null && shouldShowStreakScreen(rewards)) {
      ref.read(pendingStreakRewardsProvider.notifier).state = rewards;
      ref.read(pendingStreakReturnRouteProvider.notifier).state = '/train';
      context.go('/streak/daily_speak_$dateKey');
      return;
    }
    context.go('/train');
  }

  @override
  Widget build(BuildContext context) {
    final natural = _args.soundsNatural;
    final xp = _rewards?.xpEarned ?? (_alreadyClaimed ? 0 : 10);
    final seeds = _rewards?.seedsEarned ?? (_alreadyClaimed ? 0 : 1);
    final showTip = !_args.soundsNatural &&
        _args.sentence.tipWord != null &&
        _args.sentence.tipIpa != null;

    return Scaffold(
      backgroundColor: AppColors.white,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/emoji_speak/result_bg.webp',
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            errorBuilder: (_, __, ___) => Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFE8DEFF), Color(0xFF9B7BFF)],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.28, 0.48, 1.0],
                  colors: [
                    Colors.transparent,
                    Colors.transparent,
                    AppColors.white.withValues(alpha: 0.92),
                    AppColors.white,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.sm,
                      AppSpacing.lg,
                      AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: AppSpacing.sm),
                        const _ResultSparkles(),
                        const SizedBox(height: 10),
                        Text(
                          'Great job!',
                          textAlign: TextAlign.center,
                          style: AppTheme.latin(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'วันนี้คุณพูดภาษาอังกฤษแล้ว',
                          textAlign: TextAlign.center,
                          style: AppTheme.thai(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: Colors.white.withValues(alpha: 0.92),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Center(
                          child: Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.22),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.35),
                                width: 2,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Image.asset(
                              'assets/images/home/banana_icon.webp',
                              width: 42,
                              height: 42,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Text(
                                '🍌',
                                style: TextStyle(fontSize: 34),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        _SectionCard(
                          child: Column(
                            children: [
                              Text(
                                '🗣️ ประโยคที่พูด',
                                style: AppTheme.thai(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.charcoal,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                _args.sentence.en,
                                textAlign: TextAlign.center,
                                style: AppTheme.latin(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF2B2550),
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _SectionCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '🎙️ Feedback',
                                style: AppTheme.thai(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.charcoal,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              _FeedbackRow(
                                emoji: '💬',
                                label: 'Pronunciation',
                                value: natural ? 'Great!' : 'Keep practicing',
                              ),
                              const SizedBox(height: 8),
                              _FeedbackRow(
                                emoji: '🌱',
                                label: 'Naturalness',
                                value: natural
                                    ? 'Sounds natural!'
                                    : (_args.tier ==
                                            SpeakChallengeAnswerTier.closeEnough
                                        ? 'Almost there'
                                        : 'Nice try'),
                              ),
                              if (showTip) ...[
                                const SizedBox(height: AppSpacing.md),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFF8E1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '💡 Try this:\n“${_args.sentence.tipWord}” → ${_args.sentence.tipIpa}',
                                    style: AppTheme.latin(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.charcoal,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                              if (_aiFeedback != null &&
                                  _aiFeedback!.isNotEmpty) ...[
                                const SizedBox(height: AppSpacing.md),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF3EFFF),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '🍌 Teacher Banana',
                                        style: AppTheme.thai(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: _purple,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        _aiFeedback!,
                                        style: AppTheme.thai(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.charcoal,
                                          height: 1.4,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _SectionCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '🎁 Reward',
                                style: AppTheme.thai(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.charcoal,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                '+$xp XP ⭐',
                                style: AppTheme.latin(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.charcoal,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '+$seeds Gems',
                                style: AppTheme.latin(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.charcoal,
                                ),
                              ),
                            ],
                          ),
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
                    AppSpacing.lg,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: FilledButton(
                      onPressed:
                          _rewards == null && !_alreadyClaimed ? null : _onDone,
                      style: FilledButton.styleFrom(
                        backgroundColor: _purple,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: _purple.withValues(alpha: 0.5),
                        disabledForegroundColor:
                            Colors.white.withValues(alpha: 0.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        textStyle: AppTheme.latin(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      child: Text(
                        'Done',
                        style: AppTheme.latin(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultSparkles extends StatelessWidget {
  const _ResultSparkles();

  @override
  Widget build(BuildContext context) {
    final color = Colors.white.withValues(alpha: 0.95);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8, right: 18),
          child: Icon(Icons.auto_awesome, size: 10, color: color),
        ),
        Icon(Icons.auto_awesome, size: 16, color: color),
        Padding(
          padding: const EdgeInsets.only(top: 6, left: 18),
          child: Icon(Icons.auto_awesome, size: 11, color: color),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _FeedbackRow extends StatelessWidget {
  const _FeedbackRow({
    required this.emoji,
    required this.label,
    required this.value,
  });

  final String emoji;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text('$emoji $label', style: AppTheme.latin(fontSize: 14)),
        const Spacer(),
        Text(
          value,
          style: AppTheme.latin(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.charcoal,
          ),
        ),
      ],
    );
  }
}
