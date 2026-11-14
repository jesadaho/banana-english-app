import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';

typedef MinigameResultTextStyle = TextStyle Function({
  double? fontSize,
  FontWeight? fontWeight,
  Color? color,
});

/// Per-game result backdrop, tinted to match the game's banner.
enum MinigameResultTheme {
  standard('assets/images/minigame_result/bg_default.jpg'),
  sayIt('assets/images/minigame_result/bg_say_it.jpg'),
  emojiSpeak('assets/images/minigame_result/bg_emoji_speak.jpg'),
  newWords('assets/images/minigame_result/bg_new_words.jpg'),
  describeIt('assets/images/minigame_result/bg_describe_it.jpg'),
  explainIt('assets/images/minigame_result/bg_explain_it.jpg'),
  listenUp('assets/images/minigame_result/bg_listen_up.jpg'),
  speakCard('assets/images/minigame_result/bg_speak_card.jpg');

  const MinigameResultTheme(this.backgroundAsset);

  final String backgroundAsset;
}

/// Result header tier: no misses → Perfect, one miss → Great Job, else Complete.
enum MinigameResultTier {
  perfect('assets/images/minigame_result/header_perfect.webp'),
  greatJob('assets/images/minigame_result/header_great_job.webp'),
  complete('assets/images/minigame_result/header_complete.webp');

  const MinigameResultTier(this.asset);

  final String asset;

  static MinigameResultTier of({
    required int correct,
    required int total,
    bool forcePerfect = false,
  }) {
    if (forcePerfect || (total > 0 && correct >= total)) {
      return MinigameResultTier.perfect;
    }
    if (total > 0 && total - correct == 1) return greatJob;
    return complete;
  }
}

/// Shared minigame result layout (Emoji Speak design): purple backdrop,
/// tier header, score badge, white card, and pinned bottom actions.
class MinigameResultView extends StatelessWidget {
  const MinigameResultView({
    super.key,
    required this.correct,
    required this.total,
    required this.subtitle,
    required this.textStyle,
    required this.primaryLabel,
    required this.onPrimary,
    this.theme = MinigameResultTheme.standard,
    this.perfect = false,
    this.scoreLabel,
    this.xpEarned = 0,
    this.seedsEarned = 0,
    this.extra,
    this.detailsTitle,
    this.details,
    this.playAgainLabel,
    this.onPlayAgain,
    this.secondaryLabel,
    this.onSecondary,
  });

  final int correct;
  final int total;
  final MinigameResultTheme theme;

  /// Forces the Perfect header (e.g. persisted perfect after hot reload).
  final bool perfect;

  /// Score text; defaults to `correct / total`.
  final String? scoreLabel;
  final String subtitle;
  final MinigameResultTextStyle textStyle;
  final int xpEarned;
  final int seedsEarned;

  /// Shown under the rewards row (e.g. Say It's discovered count).
  final Widget? extra;
  final String? detailsTitle;
  final Widget? details;
  final String? playAgainLabel;
  final VoidCallback? onPlayAgain;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final tier = MinigameResultTier.of(
      correct: correct,
      total: total,
      forcePerfect: perfect,
    );
    final showRewards = xpEarned > 0 || seedsEarned > 0;

    return Scaffold(
      backgroundColor: AppColors.white,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            theme.backgroundAsset,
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
                  stops: const [0.0, 0.42, 0.58, 1.0],
                  colors: [
                    Colors.transparent,
                    Colors.transparent,
                    AppColors.white.withValues(alpha: 0.88),
                    AppColors.white,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: _ResultSequence(
              tier: tier,
              headerAsset: tier.asset,
              showRewards: showRewards,
              scoreLabel: scoreLabel ?? '$correct / $total',
              subtitle: subtitle,
              textStyle: textStyle,
              xpEarned: xpEarned,
              seedsEarned: seedsEarned,
              extra: extra,
              detailsTitle: detailsTitle,
              details: details,
              playAgainLabel: playAgainLabel,
              onPlayAgain: onPlayAgain,
              primaryLabel: primaryLabel,
              onPrimary: onPrimary,
              secondaryLabel: secondaryLabel,
              onSecondary: onSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// One answered item in the result card: ✓ / 💡, main line, optional sub line.
class MinigameResultRow extends StatelessWidget {
  const MinigameResultRow({
    super.key,
    required this.success,
    required this.text,
    this.leading,
    this.subtext,
  });

  final bool success;

  /// Emoji or short marker before the text.
  final String? leading;
  final String text;
  final String? subtext;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7F9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          if (leading != null && leading!.isNotEmpty) ...[
            Text(leading!, style: AppTheme.emoji(22)),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text,
                  style: AppTheme.latin(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.charcoal,
                  ),
                ),
                if (subtext != null && subtext!.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtext!,
                    style: AppTheme.thai(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.mutedGray,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            success ? Icons.check_circle_rounded : Icons.lightbulb_rounded,
            size: 18,
            color: success ? AppColors.accentGreen : AppColors.landingYellow,
          ),
        ],
      ),
    );
  }
}

class MinigameRewardsRow extends StatelessWidget {
  const MinigameRewardsRow({
    super.key,
    required this.xpEarned,
    required this.seedsEarned,
    this.reveal = 1,
  });

  final int xpEarned;
  final int seedsEarned;

  /// 0–1 count-up. Defaults to the full amount.
  final double reveal;

  @override
  Widget build(BuildContext context) {
    final xpShown = (xpEarned * reveal).round();
    final seedsShown = (seedsEarned * reveal).round();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F7),
        borderRadius: BorderRadius.circular(16),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            if (xpEarned > 0)
              Expanded(
                child: _RewardMetric(
                  icon: Image.asset(
                    'assets/images/home/xp_icon.webp',
                    width: 28,
                    height: 28,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.star_rounded,
                      color: AppColors.landingYellow,
                      size: 28,
                    ),
                  ),
                  amount: '+$xpShown XP',
                ),
              ),
            if (xpEarned > 0 && seedsEarned > 0)
              const VerticalDivider(
                width: 1,
                thickness: 1,
                color: AppColors.cardBorder,
              ),
            if (seedsEarned > 0)
              Expanded(
                child: _RewardMetric(
                  icon: Image.asset(
                    'assets/images/home/gem_icon.webp',
                    width: 28,
                    height: 28,
                    errorBuilder: (_, __, ___) => const Text(
                      '💎',
                      style: TextStyle(fontSize: 24),
                    ),
                  ),
                  amount: '+$seedsShown Gems',
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RewardMetric extends StatelessWidget {
  const _RewardMetric({required this.icon, required this.amount});

  final Widget icon;
  final String amount;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        icon,
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            amount,
            style: AppTheme.latin(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.charcoal,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _ScoreLine extends StatelessWidget {
  const _ScoreLine({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.check_circle_rounded,
          size: 20,
          color: AppColors.accentGreen,
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: AppTheme.latin(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.charcoal,
          ),
        ),
      ],
    );
  }
}

/// Entrance: header pop, score line, then the card body.
class _ResultSequence extends StatefulWidget {
  const _ResultSequence({
    required this.tier,
    required this.headerAsset,
    required this.showRewards,
    required this.scoreLabel,
    required this.subtitle,
    required this.textStyle,
    required this.xpEarned,
    required this.seedsEarned,
    required this.extra,
    required this.detailsTitle,
    required this.details,
    required this.playAgainLabel,
    required this.onPlayAgain,
    required this.primaryLabel,
    required this.onPrimary,
    required this.secondaryLabel,
    required this.onSecondary,
  });

  final MinigameResultTier tier;
  final String headerAsset;
  final bool showRewards;
  final String scoreLabel;
  final String subtitle;
  final MinigameResultTextStyle textStyle;
  final int xpEarned;
  final int seedsEarned;
  final Widget? extra;
  final String? detailsTitle;
  final Widget? details;
  final String? playAgainLabel;
  final VoidCallback? onPlayAgain;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  State<_ResultSequence> createState() => _ResultSequenceState();
}

class _Spark {
  const _Spark(this.alignment, this.size, this.degrees, this.color);

  final Alignment alignment;
  final double size;
  final double degrees;
  final Color color;
}

class _ResultSequenceState extends State<_ResultSequence>
    with SingleTickerProviderStateMixin {
  static const _totalMs = 1150.0;
  static const _sparks = [
    _Spark(Alignment(-0.86, -0.15), 16, 12, Color(0xFFFFC107)),
    _Spark(Alignment(0.84, -0.55), 12, -14, Color(0xFFFFF4C4)),
    _Spark(Alignment(-0.68, 0.72), 11, 10, Color(0xFFFFE082)),
    _Spark(Alignment(0.78, 0.58), 14, -12, Color(0xFFFFC107)),
    _Spark(Alignment(0.02, -0.92), 10, 15, Color(0xFFFFF8E1)),
  ];

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1150),
  );
  var _started = false;
  var _impacted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.addListener(_maybeImpact);
      _controller.forward();
    }
  }

  void _maybeImpact() {
    if (_impacted || _window(200, 580) < 0.62) return;
    _impacted = true;
    switch (widget.tier) {
      case MinigameResultTier.perfect:
        HapticFeedback.mediumImpact();
      case MinigameResultTier.greatJob:
      case MinigameResultTier.complete:
        HapticFeedback.lightImpact();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _replay() {
    _impacted = false;
    _controller.forward(from: 0);
  }

  double _headerScale() {
    final t = _window(200, 580);
    if (t < 0.58) {
      return _lerp(0.7, 1.08, Curves.easeOut.transform((t / 0.58).clamp(0.0, 1.0)));
    }
    return _lerp(
      1.08,
      1,
      Curves.easeInOut.transform(((t - 0.58) / 0.42).clamp(0.0, 1.0)),
    );
  }

  /// Perfect only: a short white/gold flash as the page appears.
  double _flash() {
    if (widget.tier != MinigameResultTier.perfect) return 0;
    final t = _window(40, 150);
    if (t <= 0 || t >= 1) return 0;
    return t < 0.4 ? t / 0.4 : (1 - t) / 0.6;
  }

  double _lerp(double a, double b, double t) => a + (b - a) * t;

  /// 0–1 progress of the [startMs]–[endMs] window.
  double _window(double startMs, double endMs) {
    final t = _controller.value;
    final start = startMs / _totalMs;
    final end = endMs / _totalMs;
    if (t <= start) return 0;
    if (t >= end) return 1;
    return (t - start) / (end - start);
  }

  @override
  Widget build(BuildContext context) {
    final textStyle = widget.textStyle;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final spotlight = Curves.easeOut.transform(_window(0, 200));
        final headerFade = Curves.easeOut.transform(_window(200, 420));
        final cardT = Curves.easeOut.transform(_window(520, 820));
        final scoreT = Curves.easeOut.transform(_window(760, 1000));
        final rewardT = Curves.easeOut.transform(_window(880, 1150));
        final actions = Curves.easeOut.transform(_window(980, 1150));
        final flash = _flash();
        return Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0, -1.05),
                      radius: 1.15,
                      colors: [
                        Colors.white.withValues(alpha: 0.62 * spotlight),
                        Colors.white.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.xl,
                      AppSpacing.lg,
                      AppSpacing.md,
                    ),
                    child: Column(
                      children: [
                        _header(headerFade),
                        const SizedBox(height: AppSpacing.lg),
                        _card(cardT, scoreT, rewardT, textStyle),
                      ],
                    ),
                  ),
                ),
                IgnorePointer(
                  ignoring: actions < 0.6,
                  child: Opacity(
                    opacity: actions,
                    child: _actions(textStyle),
                  ),
                ),
              ],
            ),
            if (flash > 0)
              Positioned.fill(
                child: IgnorePointer(
                  child: ColoredBox(
                    color:
                        const Color(0xFFFFF4CC).withValues(alpha: 0.8 * flash),
                  ),
                ),
              ),
            if (kDebugMode)
              Positioned(
                top: 4,
                right: 4,
                child: Material(
                  color: Colors.black.withValues(alpha: 0.4),
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: _replay,
                    child: const SizedBox(
                      width: 32,
                      height: 32,
                      child: Icon(
                        Icons.replay_rounded,
                        size: 16,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _header(double fade) {
    return SizedBox(
      height: 148,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Opacity(
            opacity: fade,
            child: Transform.scale(
              scale: _headerScale(),
              child: Image.asset(
                widget.headerAsset,
                height: 120,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const SizedBox(height: 120),
              ),
            ),
          ),
          for (var i = 0; i < _sparks.length; i++) _sparkle(i),
        ],
      ),
    );
  }

  Widget _sparkle(int index) {
    final start = 340.0 + index * 55;
    final t = _window(start, start + 170);
    if (t <= 0) return const SizedBox.shrink();
    final spark = _sparks[index];
    final scale = t < 0.55
        ? _lerp(0, 1.14, Curves.easeOut.transform((t / 0.55).clamp(0.0, 1.0)))
        : _lerp(1.14, 1, Curves.easeIn.transform(((t - 0.55) / 0.45).clamp(0.0, 1.0)));
    final degrees = t < 0.5
        ? _lerp(0, spark.degrees, t / 0.5)
        : _lerp(spark.degrees, 0, (t - 0.5) / 0.5);
    return Align(
      alignment: spark.alignment,
      child: Opacity(
        opacity: (t / 0.25).clamp(0.0, 1.0),
        child: Transform.rotate(
          angle: degrees * math.pi / 180,
          child: Transform.scale(
            scale: scale,
            child: Icon(
              index.isEven ? Icons.star_rounded : Icons.auto_awesome,
              size: spark.size,
              color: spark.color,
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(
    double cardT,
    double scoreT,
    double rewardT,
    MinigameResultTextStyle textStyle,
  ) {
    return Opacity(
      opacity: cardT,
      child: Transform.translate(
        offset: Offset(0, (1 - cardT) * 26),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [
              Text(
                widget.subtitle,
                textAlign: TextAlign.center,
                style: textStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.mutedGray,
                ),
              ),
              const SizedBox(height: 6),
              Opacity(
                opacity: scoreT,
                child: Transform.translate(
                  offset: Offset(0, (1 - scoreT) * 10),
                  child: _ScoreLine(label: '${widget.scoreLabel} correct'),
                ),
              ),
              ClipRect(
                child: Align(
                  alignment: Alignment.topCenter,
                  heightFactor: rewardT,
                  child: Opacity(
                    opacity: rewardT,
                    child: _cardBody(textStyle, rewardT),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cardBody(MinigameResultTextStyle textStyle, double rewardT) {
    return Column(
      children: [
        if (widget.showRewards) ...[
          const SizedBox(height: AppSpacing.md),
          MinigameRewardsRow(
            xpEarned: widget.xpEarned,
            seedsEarned: widget.seedsEarned,
            reveal: rewardT,
          ),
        ],
        if (widget.extra != null) ...[
          const SizedBox(height: AppSpacing.md),
          widget.extra!,
        ],
        if (widget.details != null) ...[
          const SizedBox(height: AppSpacing.lg),
          if (widget.detailsTitle != null) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                widget.detailsTitle!,
                style: textStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.mutedGray,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          widget.details!,
        ],
        if (widget.onPlayAgain != null) ...[
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton(
              onPressed: widget.onPlayAgain,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.charcoal,
                backgroundColor: AppColors.white,
                side: const BorderSide(color: AppColors.cardBorder),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.refresh_rounded, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    widget.playAgainLabel ?? 'Play Again',
                    style: textStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.charcoal,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _actions(MinigameResultTextStyle textStyle) {
    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: widget.onPrimary,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.bananaYellow,
                foregroundColor: AppColors.charcoal,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                widget.primaryLabel,
                style: textStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.charcoal,
                ),
              ),
            ),
          ),
          if (widget.secondaryLabel != null && widget.onSecondary != null) ...[
            const SizedBox(height: AppSpacing.xs),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: TextButton(
                onPressed: widget.onSecondary,
                child: Text(
                  widget.secondaryLabel!,
                  style: textStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.mutedGray,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
