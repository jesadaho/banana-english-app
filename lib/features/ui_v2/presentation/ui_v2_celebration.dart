import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/entities.dart';
import '../domain/ui_v2_lesson_stats.dart';
import 'flutter_celebration/flutter_celebration_film.dart';
import 'ui_v2_chrome.dart';

class UiV2Celebration extends StatefulWidget {
  const UiV2Celebration({
    super.key,
    required this.locale,
    required this.level,
    required this.onContinue,
    this.rewards,
    this.castTurn = 0,
    this.rewardsSettled = false,
    this.playSound = true,
    this.perfectFilm,
  });

  final ContentLocale locale;
  final UiV2CelebrationLevel level;
  final SessionRewardSummary? rewards;
  final VoidCallback onContinue;
  final int castTurn;

  /// The lesson save finished (rewards may still be null if it failed).
  /// Lets the panel stop waiting for XP and Gems.
  final bool rewardsSettled;

  /// Off in widget tests (no audio plugin).
  final bool playSound;

  /// Forces the Perfect film (previews); null picks one at random.
  final UiV2BigFilm? perfectFilm;

  /// How long the film plays before the panel slides up.
  static Duration panelDelay(UiV2CelebrationLevel level) => switch (level) {
        UiV2CelebrationLevel.normal ||
        UiV2CelebrationLevel.great =>
          const Duration(milliseconds: 1600),
        UiV2CelebrationLevel.perfect ||
        UiV2CelebrationLevel.milestone =>
          const Duration(milliseconds: 3200),
      };

  /// Longest extra wait for XP and Gems after [panelDelay].
  static const rewardsWait = Duration(seconds: 3);

  @override
  State<UiV2Celebration> createState() => _UiV2CelebrationState();
}

class _UiV2CelebrationState extends State<UiV2Celebration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _delayTimer;
  Timer? _rewardsTimer;
  bool _delayPassed = false;
  bool _stopWaitingForRewards = false;
  bool _panelShown = false;

  /// Perfect picks its film here, so the panel can wait for that film's payoff.
  late final UiV2BigFilm? _perfectFilm =
      widget.level == UiV2CelebrationLevel.perfect
          ? widget.perfectFilm ?? pickUiV2PerfectFilm()
          : null;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
    // The judges film peaks later (all three 10s, then the cheer).
    final delay = _perfectFilm == UiV2BigFilm.judges
        ? const Duration(milliseconds: 4800)
        : UiV2Celebration.panelDelay(widget.level);
    _delayTimer = Timer(delay, () {
      if (!mounted) return;
      _delayPassed = true;
      _rewardsTimer = Timer(UiV2Celebration.rewardsWait, () {
        if (!mounted) return;
        _stopWaitingForRewards = true;
        _maybeShowPanel();
      });
      _maybeShowPanel();
    });
  }

  @override
  void didUpdateWidget(covariant UiV2Celebration oldWidget) {
    super.didUpdateWidget(oldWidget);
    _maybeShowPanel();
  }

  /// Panel waits for the film, then for XP and Gems so they arrive together.
  void _maybeShowPanel() {
    if (_panelShown || !_delayPassed) return;
    final rewardsReady = widget.rewards != null || widget.rewardsSettled;
    if (!rewardsReady && !_stopWaitingForRewards) return;
    _rewardsTimer?.cancel();
    if (!mounted) return;
    setState(() => _panelShown = true);
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _rewardsTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(widget.locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final rewards = widget.rewards;
    final showRewards =
        rewards != null && (rewards.xpEarned > 0 || rewards.seedsEarned > 0);
    // Saved with nothing to give: a lesson replayed after today's review reward.
    final noRewardToday =
        rewards != null && rewards.xpEarned <= 0 && rewards.seedsEarned <= 0;
    final bg = switch (widget.level) {
      UiV2CelebrationLevel.milestone => const Color(0xFF0D1238),
      UiV2CelebrationLevel.perfect => const Color(0xFF0D1238),
      UiV2CelebrationLevel.great => const Color(0xFF1594EC),
      UiV2CelebrationLevel.normal => const Color(0xFFFFD94E),
    };

    return ColoredBox(
      color: bg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          FlutterCelebrationFilm(
            key: ValueKey((widget.level, widget.castTurn)),
            level: widget.level,
            castTurn: widget.castTurn,
            playSound: widget.playSound,
            perfectFilm: _perfectFilm,
          ),
          if (widget.level == UiV2CelebrationLevel.milestone)
            AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => CustomPaint(
                painter: _ConfettiPainter(progress: _controller.value),
              ),
            ),
          if (widget.level == UiV2CelebrationLevel.perfect)
            const Align(
              alignment: Alignment(0, -0.7),
              child: Text(
                'Perfect!',
                style: TextStyle(
                  fontFamily: 'LilitaOne',
                  fontSize: 64,
                  height: 1,
                  color: Color(0xFFFFE27A),
                  shadows: [
                    Shadow(color: Color(0xFF2E211B), offset: Offset(0, 5)),
                  ],
                ),
              ),
            ),
          Align(
            alignment: Alignment.bottomCenter,
            child: IgnorePointer(
              ignoring: !_panelShown,
              child: AnimatedSlide(
                offset: _panelShown ? Offset.zero : const Offset(0, 1),
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutBack,
                child: AnimatedOpacity(
                  opacity: _panelShown ? 1 : 0,
                  duration: const Duration(milliseconds: 260),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(22, 26, 22, 28),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xEBFFFCF8), Color(0xFFFFFCF8)],
                        stops: [0, 0.28],
                      ),
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(28)),
                    ),
                    child: SafeArea(
                      top: false,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            ContentLocaleResolver.learnLessonCompleteRibbon(
                              widget.locale,
                            ),
                            textAlign: TextAlign.center,
                            style: textStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w700,
                              color: UiV2Colors.ink,
                              height: 1.15,
                            ),
                          ),
                          if (showRewards) ...[
                            const SizedBox(height: 15),
                            Row(
                              children: [
                                if (rewards.xpEarned > 0)
                                  Expanded(
                                    child: _RewardChip(
                                      asset: 'assets/images/ui_v2/xp_icon.webp',
                                      label: '+${rewards.xpEarned} XP',
                                    ),
                                  ),
                                if (rewards.xpEarned > 0 &&
                                    rewards.seedsEarned > 0)
                                  const SizedBox(width: 10),
                                if (rewards.seedsEarned > 0)
                                  Expanded(
                                    child: _RewardChip(
                                      asset:
                                          'assets/images/ui_v2/gem_icon.webp',
                                      label: '+${rewards.seedsEarned} Gems',
                                    ),
                                  ),
                              ],
                            ),
                          ] else if (noRewardToday) ...[
                            const SizedBox(height: 10),
                            Text(
                              ContentLocaleResolver
                                  .uiV2ReviewRewardAlreadyToday(
                                widget.locale,
                              ),
                              textAlign: TextAlign.center,
                              style: textStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                color: UiV2Colors.ink.withValues(alpha: 0.65),
                              ),
                            ),
                            const SizedBox(height: 6),
                          ] else
                            const SizedBox(height: 20),
                          const SizedBox(height: 18),
                          UiV2PrimaryButton(
                            label: ContentLocaleResolver.uiV2Continue(
                                widget.locale),
                            textStyle: textStyle,
                            onPressed: widget.onContinue,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RewardChip extends StatelessWidget {
  const _RewardChip({required this.asset, required this.label});

  final String asset;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE7DED2)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(asset, width: 25, height: 25),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTheme.latin(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: UiV2Colors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({required this.progress});

  final double progress;

  static const _colors = [
    Color(0xFFFFDB52),
    Color(0xFFFB7B83),
    Color(0xFF65CBF0),
    Color(0xFFFFFFFF),
    Color(0xFFAD85EC),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 24; i++) {
      final x = ((i * 41) % 100) / 100 * size.width;
      final y = ((progress + i * 0.07) % 1.0) * size.height;
      final paint = Paint()..color = _colors[i % _colors.length];
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate((i * 33 + progress * 360) * math.pi / 180);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-4, -8, 9, 17),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
