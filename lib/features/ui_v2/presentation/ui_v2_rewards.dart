import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/theme/app_theme.dart';
import 'ui_v2_chrome.dart';
import 'ui_v2_transitions.dart';

/// How special a reward looks: tile border and a small tag.
enum UiV2RewardTier { common, rare, epic, legendary }

/// One special reward on the rewards page (a badge today; stars or bonus
/// bananas later use the same tile).
class UiV2RewardItem {
  const UiV2RewardItem({
    required this.art,
    required this.label,
    required this.title,
    this.detail,
    this.where,
    this.tier = UiV2RewardTier.common,
  });

  /// Picture of the reward, drawn inside the tile's icon box.
  final Widget art;

  /// Kind, e.g. "เหรียญตราใหม่". Shown once under the heading when every
  /// reward is the same kind.
  final String label;
  final String title;

  /// Why it was earned, e.g. "เรียนจบบทแรก".
  final String? detail;

  /// Where the learner finds it later (shown when there is one reward).
  final String? where;
  final UiV2RewardTier tier;
}

class _TierStyle {
  const _TierStyle({required this.tone, required this.border, this.tagColor});

  final Color tone;
  final Color border;

  /// Null for common rewards: no tag.
  final Color? tagColor;

  static _TierStyle of(UiV2RewardTier tier) => switch (tier) {
        UiV2RewardTier.common => const _TierStyle(
            tone: Color(0xFFFFF3D9),
            border: Color(0xFFF3E6CF),
          ),
        UiV2RewardTier.rare => const _TierStyle(
            tone: Color(0xFFE4F1FC),
            border: Color(0xFF7DB9EC),
            tagColor: Color(0xFF1F6AAE),
          ),
        UiV2RewardTier.epic => const _TierStyle(
            tone: Color(0xFFF1E7FC),
            border: Color(0xFFB48DEB),
            tagColor: Color(0xFF6B3FB8),
          ),
        UiV2RewardTier.legendary => const _TierStyle(
            tone: Color(0xFFFFF0C4),
            border: Color(0xFFE8B83A),
            tagColor: Color(0xFF946300),
          ),
      };
}

String? _tierTag(UiV2RewardTier tier, bool en) => switch (tier) {
      UiV2RewardTier.common => null,
      UiV2RewardTier.rare => en ? 'Rare' : 'หายาก',
      UiV2RewardTier.epic => en ? 'Epic' : 'หายากมาก',
      UiV2RewardTier.legendary => en ? 'Legendary' : 'ตำนาน',
    };

/// Layout by reward count: one hero, else a list (smaller rows for 4+).
enum UiV2RewardsLayout { one, list, compactList }

UiV2RewardsLayout uiV2RewardsLayoutFor(int count) => count <= 1
    ? UiV2RewardsLayout.one
    : count >= 4
        ? UiV2RewardsLayout.compactList
        : UiV2RewardsLayout.list;

const _boxAsset = 'assets/images/ui_v2/reward-box.webp';

/// "ได้รับรางวัลพิเศษ!" page after the lesson result (and Streak).
///
/// A gift box drops in and wiggles until tapped. Opening it flashes, bursts
/// confetti and lets each reward land at [firstAt] + i × [stepFor] with a
/// bell and a light haptic; then the Collect button fades in, so a quick tap
/// cannot skip the rewards before they are seen. Reduced motion skips the
/// box and shows everything at once.
class UiV2Rewards extends StatefulWidget {
  const UiV2Rewards({
    super.key,
    required this.locale,
    required this.items,
    required this.onContinue,
    this.playSound = true,
  });

  final ContentLocale locale;
  final List<UiV2RewardItem> items;
  final VoidCallback onContinue;

  /// Off in widget tests (no audio plugin).
  final bool playSound;

  static const boxKey = ValueKey('ui_v2_reward_box');

  /// After the box lands, it opens itself this much later.
  static const autoOpenAfter = Duration(milliseconds: 1100);
  static const firstAt = Duration(milliseconds: 450);
  static const confettiLength = Duration(milliseconds: 1600);

  static Duration stepFor(int count) =>
      Duration(milliseconds: count >= 4 ? 120 : 160);

  /// When the last reward lands, counted from opening the box.
  static Duration lastAt(int count) =>
      firstAt + stepFor(count) * math.max(0, count - 1);

  /// When the Collect button starts to fade in, counted from opening.
  static Duration continueAt(int count) =>
      lastAt(count) + const Duration(milliseconds: 650);

  /// Whole reveal after opening.
  static Duration totalFor(int count) {
    final cta = continueAt(count) + const Duration(milliseconds: 350);
    final confetti = const Duration(milliseconds: 60) + confettiLength;
    return cta > confetti ? cta : confetti;
  }

  @override
  State<UiV2Rewards> createState() => _UiV2RewardsState();
}

class _UiV2RewardsState extends State<UiV2Rewards>
    with TickerProviderStateMixin {
  late final AnimationController _reveal;
  late final AnimationController _rays;
  late final AnimationController _boxIn;
  late final AnimationController _wiggle;
  final List<AudioPlayer> _players = [];
  final List<Timer> _sfxTimers = [];
  bool _opened = false;
  Timer? _boxTimer;
  int _hapticsDone = 0;

  int get _count => widget.items.length;

  @override
  void initState() {
    super.initState();
    _reveal = AnimationController(
      vsync: this,
      duration: UiV2Rewards.totalFor(_count),
    )..addListener(_hapticTick);
    _rays = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    );
    _boxIn = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _wiggle = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
        _opened = true;
        _hapticsDone = _count;
        _reveal.value = 1;
        setState(() {});
        return;
      }
      _rays.repeat();
      // Drop the box once the page has faded in.
      _boxTimer = Timer(UiV2Motion.afterPageIn, () {
        if (!mounted) return;
        _boxIn.forward().whenComplete(() {
          if (!mounted || _opened) return;
          _wiggle.repeat();
          // One shake of suspense, then it opens itself; a tap opens sooner.
          _boxTimer = Timer(UiV2Rewards.autoOpenAfter, _open);
          _playShake();
        });
      });
    });
  }

  void _open() {
    if (_opened) return;
    _boxTimer?.cancel();
    if (_boxIn.value < 1) _boxIn.value = 1;
    setState(() => _opened = true);
    _wiggle.stop();
    unawaited(HapticFeedback.mediumImpact());
    _reveal.forward();
    _playSound();
  }

  /// One light tap per reward as it lands.
  void _hapticTick() {
    if (_hapticsDone >= _count) return;
    final ms = _reveal.value * UiV2Rewards.totalFor(_count).inMilliseconds;
    if (ms >= _itemStartMs(_hapticsDone)) {
      _hapticsDone++;
      unawaited(HapticFeedback.lightImpact());
    }
  }

  /// Short sounds from assets/audio: the shake rattle, the burst as the
  /// box opens, then one chime per reward as it lands (rising pitch).
  void _playSfx(String name, {double volume = 1}) {
    if (!widget.playSound) return;
    final player = AudioPlayer();
    _players.add(player);
    unawaited(
      player
          .play(AssetSource('audio/$name.wav'), volume: volume)
          .catchError((Object _) {}),
    );
  }

  void _playShake() => _playSfx('reward_box_shake', volume: 0.8);

  void _playSound() {
    if (!widget.playSound || _count == 0) return;
    _playSfx('reward_box_open');
    for (var i = 0; i < _count; i++) {
      _sfxTimers.add(
        Timer(Duration(milliseconds: _itemStartMs(i)), () {
          if (mounted) _playSfx('reward_land_${math.min(i, 5)}');
        }),
      );
    }
  }

  @override
  void dispose() {
    _boxTimer?.cancel();
    _reveal.dispose();
    _rays.dispose();
    _boxIn.dispose();
    _wiggle.dispose();
    for (final t in _sfxTimers) {
      t.cancel();
    }
    for (final p in _players) {
      unawaited(p.dispose());
    }
    super.dispose();
  }

  /// [startMs]..[startMs]+[durMs] after opening, curved.
  Animation<double> _at(
    int startMs,
    int durMs, [
    Curve curve = Curves.easeOut,
  ]) {
    final total = UiV2Rewards.totalFor(_count).inMilliseconds;
    final begin = (startMs / total).clamp(0.0, 1.0);
    final end = ((startMs + durMs) / total).clamp(begin, 1.0);
    return CurvedAnimation(
      parent: _reveal,
      curve: Interval(begin, end, curve: curve),
    );
  }

  int _itemStartMs(int i) =>
      UiV2Rewards.firstAt.inMilliseconds +
      UiV2Rewards.stepFor(_count).inMilliseconds * i;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(widget.locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final layout = uiV2RewardsLayoutFor(_count);
    final heading = _at(250, 380, Curves.easeOutBack);
    final chip = _at(380, 360);
    final cta = _at(UiV2Rewards.continueAt(_count).inMilliseconds, 320);
    final flash = _at(0, 420);
    final confetti = _at(
      60,
      UiV2Rewards.confettiLength.inMilliseconds,
      Curves.linear,
    );
    final sharedLabel = widget.items.isNotEmpty &&
            widget.items.every((i) => i.label == widget.items.first.label)
        ? widget.items.first.label
        : null;

    Widget body;
    switch (layout) {
      case UiV2RewardsLayout.one:
        body = _HeroReward(
          item: widget.items.first,
          en: en,
          showLabel: sharedLabel == null,
          textStyle: textStyle,
          pop: _at(300, 760),
          sparkle: _at(520, 700, Curves.easeOutCubic),
          shine: _at(1100, 700, Curves.easeInOut),
          text: _at(650, 380),
        );
      case UiV2RewardsLayout.list:
      case UiV2RewardsLayout.compactList:
        final compact = layout == UiV2RewardsLayout.compactList;
        body = Padding(
          padding: EdgeInsets.symmetric(horizontal: compact ? 18 : 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < _count; i++) ...[
                if (i > 0) SizedBox(height: compact ? 8 : 12),
                _RewardTile(
                  key: ValueKey('reward_tile_$i'),
                  item: widget.items[i],
                  en: en,
                  showLabel: sharedLabel == null,
                  textStyle: textStyle,
                  compact: compact,
                  reveal: _at(_itemStartMs(i), 420, Curves.easeOutBack),
                  pop: _at(_itemStartMs(i), 560),
                  sparkle: _at(_itemStartMs(i) + 110, 700, Curves.easeOutCubic),
                  glow: _at(_itemStartMs(i), 900),
                ),
              ],
            ],
          ),
        );
    }

    final opened = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ScaleTransition(
          scale: Tween(begin: 0.7, end: 1.0).animate(heading),
          child: FadeTransition(
            opacity: heading,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                ContentLocaleResolver.uiV2RewardsHeading(widget.locale, _count),
                textAlign: TextAlign.center,
                style: textStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: UiV2Colors.ink,
                  height: 1.25,
                ).copyWith(shadows: _softGlow),
              ),
            ),
          ),
        ),
        if (sharedLabel != null) ...[
          const SizedBox(height: 10),
          FadeTransition(
            opacity: chip,
            child: _LabelChip(label: sharedLabel, textStyle: textStyle),
          ),
        ],
        SizedBox(height: layout == UiV2RewardsLayout.one ? 4 : 22),
        body,
      ],
    );

    return LayoutBuilder(
      builder: (context, size) {
        final w = size.maxWidth;
        final h = size.maxHeight;
        final boxSize = math.min(230.0, w * 0.58);
        // The box opens where the reward art then appears (~38% down), so
        // the reward reads as coming out of it.
        final pedestalY = h * 0.38 + boxSize * 0.45;
        return Stack(
          fit: StackFit.expand,
          children: [
            // Plain warm backdrop with a soft glow where the box stands.
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center:
                        Alignment(0, (pedestalY - boxSize * 0.45) / h * 2 - 1),
                    radius: 0.9,
                    colors: const [
                      Color(0xFFFFF1C2),
                      Color(0xFFFFF8EC),
                      Color(0xFFFCEFDC),
                    ],
                    stops: const [0, 0.55, 1],
                  ),
                ),
              ),
            ),
            // Soft shadow the box sits on.
            if (!_opened)
              Positioned(
                left: w / 2 - boxSize * 0.4,
                top: pedestalY - boxSize * 0.1,
                width: boxSize * 0.8,
                height: boxSize * 0.16,
                child: FadeTransition(
                  opacity: _boxIn,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        colors: [Color(0x33A0782E), Color(0x00A0782E)],
                      ),
                      borderRadius:
                          BorderRadius.all(Radius.elliptical(200, 40)),
                    ),
                  ),
                ),
              ),
            // Golden rays behind the box.
            Positioned(
              left: w / 2 - 360,
              top: h * 0.38 - 360,
              width: 720,
              height: 720,
              child: IgnorePointer(
                child: RotationTransition(
                  turns: _rays,
                  child: CustomPaint(painter: _RaysPainter(strong: _opened)),
                ),
              ),
            ),
            if (!_opened)
              Positioned.fill(
                child: _ClosedBox(
                  boxIn: _boxIn,
                  wiggle: _wiggle,
                  textStyle: textStyle,
                  title:
                      ContentLocaleResolver.uiV2RewardsWaiting(widget.locale),
                  hint:
                      ContentLocaleResolver.uiV2RewardsTapToOpen(widget.locale),
                  onOpen: _open,
                  pedestalY: pedestalY,
                  boxSize: boxSize,
                ),
              ),
            SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: !_opened
                        ? const SizedBox.shrink()
                        : LayoutBuilder(
                            builder: (context, constraints) =>
                                SingleChildScrollView(
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: constraints.maxHeight,
                                ),
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 20),
                                  child: Align(
                                    // A little above centre reads better.
                                    alignment: const Alignment(0, -0.35),
                                    child: opened,
                                  ),
                                ),
                              ),
                            ),
                          ),
                  ),
                  if (_opened)
                    FadeTransition(
                      opacity: cta,
                      child: SlideTransition(
                        position: Tween(
                          begin: const Offset(0, 0.25),
                          end: Offset.zero,
                        ).animate(cta),
                        child: AnimatedBuilder(
                          animation: cta,
                          builder: (context, child) => IgnorePointer(
                            ignoring: cta.value < 0.5,
                            child: child,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
                            child: UiV2PrimaryButton(
                              label: ContentLocaleResolver.uiV2RewardsCollect(
                                widget.locale,
                              ),
                              textStyle: textStyle,
                              onPressed: widget.onContinue,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (_opened) ...[
              // White flash as the box bursts.
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: flash,
                    builder: (context, _) {
                      final t = flash.value;
                      final a = t <= 0 || t >= 1
                          ? 0.0
                          : (t < 0.2 ? t / 0.2 : 1 - (t - 0.2) / 0.8) * 0.75;
                      return ColoredBox(
                        color: Colors.white.withValues(alpha: a),
                      );
                    },
                  ),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: confetti,
                    builder: (context, _) => CustomPaint(
                      painter: _ConfettiPainter(progress: confetti.value),
                    ),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

typedef _TextStyleFn = TextStyle Function({
  double? fontSize,
  FontWeight? fontWeight,
  Color? color,
  double? height,
});

/// The closed gift box: drops in, then wiggles and glows until tapped.
const _softGlow = [Shadow(color: Color(0xCCFFFFFF), blurRadius: 12)];

/// The closed gift box: drops onto the pedestal, shakes, and opens itself
/// (or on tap).
class _ClosedBox extends StatelessWidget {
  const _ClosedBox({
    required this.boxIn,
    required this.wiggle,
    required this.textStyle,
    required this.title,
    required this.hint,
    required this.onOpen,
    required this.pedestalY,
    required this.boxSize,
  });

  final Animation<double> boxIn;
  final Animation<double> wiggle;
  final _TextStyleFn textStyle;
  final String title;
  final String hint;
  final VoidCallback onOpen;

  /// Where the box stands, in this widget's coordinates.
  final double pedestalY;
  final double boxSize;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onOpen,
      child: Stack(
        children: [
          Positioned(
            left: 24,
            right: 24,
            top: math.max(16, pedestalY - boxSize * 0.87 - 90),
            child: FadeTransition(
              opacity: boxIn,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: textStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: UiV2Colors.ink,
                ).copyWith(shadows: _softGlow),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            // The box art's bottom edge sits ~87% down its square.
            top: pedestalY - boxSize * 0.87,
            child: Center(
              child: AnimatedBuilder(
                animation: Listenable.merge([boxIn, wiggle]),
                builder: (context, child) {
                  final d = Curves.bounceOut.transform(boxIn.value);
                  // Quick shakes at the start of each wiggle cycle.
                  final w = wiggle.value;
                  final shake = w < 0.3 ? math.sin(w / 0.3 * math.pi * 4) : 0.0;
                  final breathe = 1 + 0.03 * math.sin(w * 2 * math.pi);
                  return Opacity(
                    opacity: boxIn.value.clamp(0.0, 1.0),
                    child: Transform.translate(
                      offset: Offset(0, -pedestalY * (1 - d)),
                      child: Transform.rotate(
                        alignment: Alignment.bottomCenter,
                        angle: shake * 0.09,
                        child: Transform.scale(
                          alignment: Alignment.bottomCenter,
                          scale: breathe,
                          child: child,
                        ),
                      ),
                    ),
                  );
                },
                child: SizedBox(
                  key: UiV2Rewards.boxKey,
                  width: boxSize,
                  height: boxSize,
                  child: Image.asset(_boxAsset, fit: BoxFit.contain),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: bottomInset + 36,
            child: Center(
              child: AnimatedBuilder(
                animation: wiggle,
                builder: (context, child) => Opacity(
                  opacity: wiggle.isAnimating
                      ? 0.6 + 0.4 * math.sin(wiggle.value * math.pi)
                      : boxIn.value,
                  child: child,
                ),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: const [
                      BoxShadow(color: Color(0x22000000), blurRadius: 10),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.touch_app_rounded,
                        size: 18,
                        color: UiV2Colors.ink,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        hint,
                        style: textStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: UiV2Colors.ink,
                        ),
                      ),
                    ],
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

class _LabelChip extends StatelessWidget {
  const _LabelChip({required this.label, required this.textStyle});

  final String label;
  final _TextStyleFn textStyle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFFFD84D),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.military_tech_rounded,
            size: 16,
            color: Color(0xFF6A4300),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: textStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF5A3A00),
            ),
          ),
        ],
      ),
    );
  }
}

class _TierTag extends StatelessWidget {
  const _TierTag({
    required this.text,
    required this.color,
    required this.textStyle,
  });

  final String text;
  final Color color;
  final _TextStyleFn textStyle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: textStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _HeroReward extends StatelessWidget {
  const _HeroReward({
    required this.item,
    required this.en,
    required this.showLabel,
    required this.textStyle,
    required this.pop,
    required this.sparkle,
    required this.shine,
    required this.text,
  });

  final UiV2RewardItem item;
  final bool en;
  final bool showLabel;
  final _TextStyleFn textStyle;
  final Animation<double> pop;
  final Animation<double> sparkle;
  final Animation<double> shine;
  final Animation<double> text;

  @override
  Widget build(BuildContext context) {
    final style = _TierStyle.of(item.tier);
    final tag = _tierTag(item.tier, en);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 300,
          height: 250,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              _Popping(
                pop: pop,
                hero: true,
                child: Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    color: style.tone,
                    shape: BoxShape.circle,
                    border:
                        Border.all(color: const Color(0xFFFFD84D), width: 4),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x99FFD84D),
                        blurRadius: 40,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(width: 130, height: 130, child: item.art),
                        _Shine(progress: shine),
                      ],
                    ),
                  ),
                ),
              ),
              IgnorePointer(
                child: AnimatedBuilder(
                  animation: sparkle,
                  builder: (context, _) => CustomPaint(
                    size: const Size(1, 1),
                    painter: _SparklePainter(
                      progress: sparkle.value,
                      offsets: _SparklePainter.heroOffsets,
                      size: 11,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        FadeTransition(
          opacity: text,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, 0.15), end: Offset.zero)
                .animate(text),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                children: [
                  if (showLabel)
                    Text(
                      item.label,
                      style: textStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF6B594C),
                      ),
                    ),
                  if (tag != null) ...[
                    _TierTag(
                      text: tag,
                      color: style.border,
                      textStyle: textStyle,
                    ),
                    const SizedBox(height: 4),
                  ],
                  Text(
                    item.title,
                    textAlign: TextAlign.center,
                    style: textStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w700,
                      color: UiV2Colors.ink,
                    ),
                  ),
                  if (item.detail != null && item.detail!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      item.detail!,
                      textAlign: TextAlign.center,
                      style: textStyle(
                        fontSize: 15,
                        color: UiV2Colors.muted,
                        height: 1.4,
                      ),
                    ),
                  ],
                  if (item.where != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      item.where!,
                      style: textStyle(
                        fontSize: 13,
                        color: const Color(0xFF8A7A6E),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RewardTile extends StatelessWidget {
  const _RewardTile({
    super.key,
    required this.item,
    required this.en,
    required this.showLabel,
    required this.textStyle,
    required this.compact,
    required this.reveal,
    required this.pop,
    required this.sparkle,
    required this.glow,
  });

  final UiV2RewardItem item;
  final bool en;
  final bool showLabel;
  final _TextStyleFn textStyle;

  /// 4+ rewards: shorter rows so five fit without scrolling.
  final bool compact;
  final Animation<double> reveal;
  final Animation<double> pop;
  final Animation<double> sparkle;
  final Animation<double> glow;

  @override
  Widget build(BuildContext context) {
    final style = _TierStyle.of(item.tier);
    final tag = _tierTag(item.tier, en);
    final box = compact ? 54.0 : 64.0;
    final icon = Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        AnimatedBuilder(
          animation: glow,
          builder: (context, child) {
            final t = glow.value;
            final ring = t < 0.3 ? t / 0.3 : 1 - (t - 0.3) / 0.7;
            return Container(
              width: box,
              height: box,
              decoration: BoxDecoration(
                color: style.tone,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  if (t > 0 && t < 1)
                    BoxShadow(
                      color: const Color(0xFFFFD94E)
                          .withValues(alpha: 0.7 * ring.clamp(0, 1)),
                      spreadRadius: 4 + 10 * t,
                    ),
                ],
              ),
              child: child,
            );
          },
          child: Center(
            child: _Popping(
              pop: pop,
              child: SizedBox(
                width: box - 12,
                height: box - 12,
                child: item.art,
              ),
            ),
          ),
        ),
        IgnorePointer(
          child: AnimatedBuilder(
            animation: sparkle,
            builder: (context, _) => CustomPaint(
              size: const Size(1, 1),
              painter: _SparklePainter(
                progress: sparkle.value,
                offsets: _SparklePainter.tileOffsets,
                size: 7,
              ),
            ),
          ),
        ),
      ],
    );
    final hasDetail = item.detail != null && item.detail!.isNotEmpty;
    final texts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showLabel || tag != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Wrap(
              spacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (showLabel)
                  Text(
                    item.label,
                    style: textStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF6B594C),
                    ),
                  ),
                if (tag != null)
                  _TierTag(
                    text: tag,
                    color: style.tagColor!,
                    textStyle: textStyle,
                  ),
              ],
            ),
          ),
        Text(
          item.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textStyle(
            fontSize: compact ? 16 : 18,
            fontWeight: FontWeight.w700,
            color: UiV2Colors.ink,
            height: 1.3,
          ),
        ),
        if (hasDetail)
          Text(
            item.detail!,
            maxLines: compact ? 1 : 2,
            overflow: TextOverflow.ellipsis,
            style: textStyle(
              fontSize: compact ? 12.5 : 13.5,
              color: UiV2Colors.muted,
              height: 1.35,
            ),
          ),
      ],
    );
    return AnimatedBuilder(
      animation: reveal,
      // Flies up out of the box, overshoots a little, settles.
      builder: (context, child) => Opacity(
        opacity: (reveal.value / 0.6).clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, 60 * (1 - reveal.value)),
          child: Transform.scale(
            scale: 0.7 + 0.3 * reveal.value,
            child: child,
          ),
        ),
      ),
      child: Container(
        padding: EdgeInsets.all(compact ? 10 : 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: style.border,
            width: item.tier == UiV2RewardTier.common ? 1 : 2,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x40000000),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            icon,
            SizedBox(width: compact ? 12 : 14),
            Expanded(child: texts),
          ],
        ),
      ),
    );
  }
}

/// Pops from small to slightly too big and settles; the hero also tilts.
class _Popping extends StatelessWidget {
  const _Popping({required this.pop, required this.child, this.hero = false});

  final Animation<double> pop;
  final Widget child;
  final bool hero;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: pop,
      builder: (context, child) {
        final t = pop.value;
        double scale;
        double angle = 0;
        if (hero) {
          if (t < 0.5) {
            scale = 1.18 * (t / 0.5);
            angle = -14 + 19 * (t / 0.5);
          } else if (t < 0.72) {
            final k = (t - 0.5) / 0.22;
            scale = 1.18 - 0.23 * k;
            angle = 5 - 7 * k;
          } else {
            final k = (t - 0.72) / 0.28;
            scale = 0.95 + 0.05 * k;
            angle = -2 + 2 * k;
          }
        } else {
          scale = t < 0.55
              ? 0.5 + 0.62 * (t / 0.55)
              : 1.12 - 0.12 * ((t - 0.55) / 0.45);
        }
        return Opacity(
          opacity: (t * 3).clamp(0.0, 1.0),
          child: Transform.rotate(
            angle: angle * math.pi / 180,
            child: Transform.scale(scale: scale, child: child),
          ),
        );
      },
      child: child,
    );
  }
}

class _Shine extends StatelessWidget {
  const _Shine({required this.progress});

  final Animation<double> progress;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: progress,
        builder: (context, _) {
          final t = progress.value;
          if (t <= 0 || t >= 1) return const SizedBox.shrink();
          final opacity = t < 0.15 ? t / 0.15 : 1 - (t - 0.15) / 0.85;
          return Align(
            alignment: Alignment(-1.6 + 3.2 * t, 0),
            child: Opacity(
              opacity: opacity,
              child: Transform(
                transform: Matrix4.skewX(-0.32),
                child: Container(
                  width: 58,
                  height: 220,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0x00FFFFFF),
                        Color(0xCCFFFFFF),
                        Color(0x00FFFFFF),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RaysPainter extends CustomPainter {
  const _RaysPainter({required this.strong});

  /// Brighter once the box is open.
  final bool strong;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final a = strong ? 1.0 : 0.55;
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFFD24A).withValues(alpha: 0.55 * a),
          const Color(0xFFFFD24A).withValues(alpha: 0.22 * a),
          const Color(0x00FFD24A),
        ],
        stops: const [0.1, 0.5, 1],
      ).createShader(rect);
    const rays = 14;
    const sweep = 2 * math.pi / rays;
    for (var i = 0; i < rays; i++) {
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..arcTo(rect, i * sweep, sweep * 0.45, false)
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RaysPainter old) => old.strong != strong;
}

class _SparklePainter extends CustomPainter {
  const _SparklePainter({
    required this.progress,
    required this.offsets,
    required this.size,
  });

  static const heroOffsets = [
    Offset(-96, -70),
    Offset(98, -60),
    Offset(-110, 22),
    Offset(112, 30),
    Offset(-44, -112),
    Offset(52, -110),
    Offset(-70, 92),
    Offset(76, 88),
  ];

  static const tileOffsets = [
    Offset(-40, -34),
    Offset(42, -30),
    Offset(-38, 36),
    Offset(40, 34),
  ];

  final double progress;
  final List<Offset> offsets;
  final double size;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final t = progress;
    if (t <= 0 || t >= 1) return;
    final opacity = t < 0.25 ? t / 0.25 : 1 - (t - 0.25) / 0.75;
    for (var i = 0; i < offsets.length; i++) {
      final s = (i.isEven ? size : size * 0.7) * (0.3 + 0.7 * t);
      final paint = Paint()
        ..color = (i.isEven ? const Color(0xFFFFD84D) : const Color(0xFFFFFFFF))
            .withValues(alpha: opacity.clamp(0, 1));
      canvas.save();
      canvas.translate(offsets[i].dx * t, offsets[i].dy * t);
      canvas.rotate((45 + 180 * t) * math.pi / 180);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: s, height: s),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _SparklePainter old) => old.progress != progress;
}

/// One burst of confetti from where the box was.
class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({required this.progress});

  final double progress;

  static const _colors = [
    Color(0xFFFFD84D),
    Color(0xFFFF8A5B),
    Color(0xFF5BC0EB),
    Color(0xFFB794F6),
    Color(0xFF6CCB7A),
    Color(0xFFFF6FA3),
  ];

  static final List<(double, double, double, double, int)> _pieces = () {
    final r = math.Random(11);
    return [
      for (var i = 0; i < 48; i++)
        (
          // angle (upward fan), speed, spin, size, colour
          -math.pi / 2 + (r.nextDouble() - 0.5) * 2.8,
          0.45 + r.nextDouble() * 0.7,
          (r.nextDouble() - 0.5) * 16,
          6 + r.nextDouble() * 6,
          i % _colors.length,
        ),
    ];
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress;
    if (t <= 0 || t >= 1) return;
    final origin = Offset(size.width / 2, size.height * 0.42);
    final reach = size.height * 0.6;
    final opacity = t < 0.7 ? 1.0 : 1 - (t - 0.7) / 0.3;
    for (final (angle, speed, spin, s, c) in _pieces) {
      // Fast start, then gravity pulls the piece down.
      final out = speed * reach * (1 - math.pow(1 - t, 2.4));
      final dx = math.cos(angle) * out;
      final dy = math.sin(angle) * out + reach * 0.85 * t * t;
      final paint = Paint()..color = _colors[c].withValues(alpha: opacity);
      canvas.save();
      canvas.translate(origin.dx + dx, origin.dy + dy);
      canvas.rotate(spin * t);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: s, height: s * 0.55),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) =>
      old.progress != progress;
}
