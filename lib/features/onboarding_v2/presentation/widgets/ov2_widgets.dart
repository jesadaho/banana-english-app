import 'package:flutter/material.dart';

import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/app_fonts.dart';
import 'ov2_motion.dart';

/// Visual tokens from `onboarding-minimal/ui-sequence.html`.
abstract final class Ov2Colors {
  static const background = Color(0xFFFFFCF8);
  static const yellow = Color(0xFFFFDA3D);
  static const ctaDisabled = Color(0xFFFFEDAA);
  static const ctaInk = Color(0xFF1A1A1A);
  static const ctaDisabledInk = Color(0xFF9A8B65);
  static const selectedFill = Color(0xFFFFF7D1);
  static const track = Color(0xFFE9E9E7);
  static const fieldBorder = Color(0xFFDDDDDD);
  static const ghost = Color(0xFFF5F5F3);
  static const ink = Color(0xFF191919);
  static const muted = Color(0xFF787878);
  /// Highlight text in the mock (`color: #f5ba00`).
  static const gold = Color(0xFFF5BA00);
  static const buttonEdge = Color(0xFFD9A400);
  /// Picked answer: strong enough to read at a glance next to white rows.
  static const pickedFill = Color(0xFFFFF1B8);
  static const sourcePickedFill = Color(0xFFFFF7D9);
  static const sourcePickedBorder = Color(0xFFDDBD55);
  static const sourceIconInk = Color(0xFF74685E);
}

abstract final class Ov2Text {
  static const _family = AppFonts.thai;

  static const title = TextStyle(
    fontFamily: _family,
    fontSize: 25,
    height: 1.16,
    fontWeight: FontWeight.w800,
    color: Ov2Colors.ink,
    letterSpacing: -0.7,
  );

  static const body = TextStyle(
    fontFamily: _family,
    fontSize: 12,
    height: 1.5,
    fontWeight: FontWeight.w400,
    color: Ov2Colors.muted,
  );

  static const label = TextStyle(
    fontFamily: _family,
    fontSize: 15,
    height: 1.3,
    fontWeight: FontWeight.w700,
    color: Ov2Colors.ink,
  );

  static const heading = TextStyle(
    fontFamily: _family,
    fontSize: 17,
    height: 1.2,
    fontWeight: FontWeight.w700,
    color: Ov2Colors.ink,
  );

  static const button = TextStyle(
    fontFamily: _family,
    fontSize: 14,
    height: 1.2,
    fontWeight: FontWeight.w800,
    color: Ov2Colors.ink,
  );
}

/// Scales mock CSS pixels (phone frame 310×570) to the device.
/// Extra height goes to spacers — type and heroes stay in proportion.
final class Ov2Metrics {
  const Ov2Metrics(this.s);

  static const identity = Ov2Metrics(1);
  static const mockW = 310.0;
  static const mockH = 570.0;

  /// Side gutter from the mock (`.phone` padding 18). Not scaled so
  /// fields/buttons can span the real screen width.
  static const gutter = 18.0;

  /// Tablet / large screens: centered column, do not stretch edge-to-edge.
  static const maxContentW = 480.0;

  final double s;

  factory Ov2Metrics.fromSize(Size size) {
    var s = size.width / mockW;
    final needed = mockH * s;
    if (size.height.isFinite && size.height > 0 && needed > size.height) {
      s = size.height / mockH;
    }
    return Ov2Metrics(s.clamp(0.82, 1.38));
  }

  double call(double px) => px * s;

  TextStyle text(TextStyle style) => style.copyWith(
        fontSize: style.fontSize == null ? null : call(style.fontSize!),
        letterSpacing:
            style.letterSpacing == null ? null : call(style.letterSpacing!),
      );
}

class Ov2Scale extends InheritedWidget {
  const Ov2Scale({super.key, required this.metrics, required super.child});

  final Ov2Metrics metrics;

  static Ov2Metrics of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Ov2Scale>()?.metrics ??
      Ov2Metrics.identity;

  @override
  bool updateShouldNotify(Ov2Scale oldWidget) =>
      oldWidget.metrics.s != metrics.s;
}

/// Page frame: top bar (back · stepper · skip), scrollable body, pinned
/// bottom actions.
class Ov2Scaffold extends StatelessWidget {
  const Ov2Scaffold({
    super.key,
    required this.body,
    this.bottom,
    this.onBack,
    this.step,
    this.onSkip,
    this.skipLabel = 'ข้าม',
    this.showTopBar = true,
    this.scrollBody = true,
  });

  final Widget body;
  final Widget? bottom;
  final VoidCallback? onBack;

  /// 1..3 for the survey stepper; null hides it.
  final int? step;
  final VoidCallback? onSkip;
  final String skipLabel;
  final bool showTopBar;

  /// When false, [body] fills the space above the pinned button so spacers work.
  final bool scrollBody;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Ov2Colors.background,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final frameW = constraints.maxWidth > Ov2Metrics.maxContentW
                ? Ov2Metrics.maxContentW
                : constraints.maxWidth;
            final mq = MediaQuery.of(context);
            // Scale from the full safe-area size, not the keyboard-shrunk
            // viewport — otherwise type and fields compress when focused.
            final fullH = mq.size.height - mq.padding.top - mq.padding.bottom;
            final metrics = Ov2Metrics.fromSize(
              Size(frameW, fullH > 0 ? fullH : constraints.maxHeight),
            );
            final m = metrics;
            return Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: frameW,
                height: constraints.maxHeight,
                child: Ov2Scale(
                  metrics: metrics,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Ov2Metrics.gutter,
                      0,
                      Ov2Metrics.gutter,
                      Ov2Metrics.gutter,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (showTopBar)
                          SizedBox(
                            height: m(39),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: m(40),
                                  child: onBack == null
                                      ? null
                                      : IconButton(
                                          padding: EdgeInsets.zero,
                                          alignment: Alignment.centerLeft,
                                          onPressed: onBack,
                                          tooltip: MaterialLocalizations.of(
                                            context,
                                          ).backButtonTooltip,
                                          icon: Icon(
                                            Icons.chevron_left_rounded,
                                            size: m(22),
                                            color: Ov2Colors.ink,
                                          ),
                                        ),
                                ),
                                const Spacer(),
                                if (step != null)
                                  Text(
                                    '$step / 3',
                                    style: m.text(Ov2Text.label).copyWith(
                                          color: Ov2Colors.muted,
                                          fontSize: m(12),
                                          fontWeight: FontWeight.w500,
                                        ),
                                  ),
                                if (onSkip != null) ...[
                                  SizedBox(width: m(4)),
                                  TextButton(
                                    onPressed: onSkip,
                                    style: TextButton.styleFrom(
                                      foregroundColor: Ov2Colors.ink,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                      minimumSize: const Size(44, 44),
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: Text(
                                      skipLabel,
                                      style: m.text(Ov2Text.label).copyWith(
                                            fontSize: m(12.7),
                                          ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        if (step != null)
                          Padding(
                            padding: EdgeInsets.only(
                              top: m(7),
                              bottom: m(12),
                            ),
                            child: Ov2Stepper(step: step!, total: 3),
                          ),
                        Expanded(
                          child: scrollBody
                              ? SingleChildScrollView(
                                  physics: const AlwaysScrollableScrollPhysics(),
                                  padding: EdgeInsets.only(bottom: m(12)),
                                  child: body,
                                )
                              : body,
                        ),
                        if (bottom != null) bottom!,
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class Ov2Stepper extends StatefulWidget {
  const Ov2Stepper({super.key, required this.step, required this.total});

  final int step;
  final int total;

  static int _last = 0;

  static void reset() => _last = 0;

  @override
  State<Ov2Stepper> createState() => _Ov2StepperState();
}

class _Ov2StepperState extends State<Ov2Stepper> {
  late int _visual;

  @override
  void initState() {
    super.initState();
    _visual = Ov2Stepper._last.clamp(0, widget.total);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _visual = widget.step);
      Ov2Stepper._last = widget.step;
    });
  }

  @override
  void didUpdateWidget(covariant Ov2Stepper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.step != widget.step) {
      setState(() => _visual = widget.step);
      Ov2Stepper._last = widget.step;
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduce = ov2ReduceMotion(context);
    return Semantics(
      label: '${widget.step} / ${widget.total}',
      child: Row(
        children: [
          for (var i = 0; i < widget.total; i++) ...[
            if (i > 0) SizedBox(width: Ov2Scale.of(context)(6)),
            Expanded(
              child: AnimatedContainer(
                duration: reduce ? Duration.zero : Ov2Motion.progress,
                curve: Ov2Motion.easeInOut,
                height: Ov2Scale.of(context)(8),
                decoration: BoxDecoration(
                  color: i < _visual ? Ov2Colors.yellow : Ov2Colors.track,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class Ov2PrimaryButton extends StatefulWidget {
  static const baseHeight = 48.0;

  const Ov2PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.ghost = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool ghost;

  @override
  State<Ov2PrimaryButton> createState() => _Ov2PrimaryButtonState();
}

class _Ov2PrimaryButtonState extends State<Ov2PrimaryButton> {
  bool _pressed = false;
  DateTime? _lastTap;

  bool get _enabled => widget.onPressed != null && !widget.loading;

  void _handle() {
    if (!_enabled) return;
    final now = DateTime.now();
    if (_lastTap != null &&
        now.difference(_lastTap!) < Ov2Motion.screen) {
      return;
    }
    _lastTap = now;
    AppHaptics.light();
    widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final m = Ov2Scale.of(context);
    final bg = widget.ghost ? Ov2Colors.ghost : Ov2Colors.yellow;
    final scale = !ov2ReduceMotion(context) && _pressed && _enabled
        ? Ov2Motion.buttonScale
        : 1.0;
    return Listener(
      onPointerDown: _enabled ? (_) => setState(() => _pressed = true) : null,
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: scale,
        duration: Ov2Motion.press,
        curve: Ov2Motion.easeOut,
        child: Container(
          height: m(Ov2PrimaryButton.baseHeight),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(m(13)),
            boxShadow: [
              if (_enabled && !widget.ghost)
                BoxShadow(
                  color: Ov2Colors.buttonEdge,
                  offset: Offset(0, _pressed ? 2 : 4),
                ),
            ],
          ),
          child: ElevatedButton(
            onPressed: _enabled ? _handle : null,
            style: ElevatedButton.styleFrom(
              elevation: 0,
              // Keep the painted button as tall as its edge shadow expects.
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              minimumSize: Size.fromHeight(m(Ov2PrimaryButton.baseHeight)),
              backgroundColor: bg,
              foregroundColor:
                  widget.ghost ? Ov2Colors.ink : Ov2Colors.ctaInk,
              disabledBackgroundColor: widget.ghost
                  ? bg.withValues(alpha: 0.45)
                  : Ov2Colors.ctaDisabled,
              disabledForegroundColor: widget.ghost
                  ? Ov2Colors.ink.withValues(alpha: 0.45)
                  : Ov2Colors.ctaDisabledInk,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(m(13)),
              ),
            ),
            child: widget.loading
                ? SizedBox(
                    width: m(22),
                    height: m(22),
                    child: const CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Ov2Colors.ink,
                    ),
                  )
                : Text(
                    widget.label,
                    textAlign: TextAlign.center,
                    style: m.text(Ov2Text.button).copyWith(
                      fontSize: m(widget.ghost ? 12 : 14),
                      fontWeight:
                          widget.ghost ? FontWeight.w700 : FontWeight.w800,
                      color: widget.ghost
                          ? (_enabled
                              ? Ov2Colors.ink
                              : Ov2Colors.ink.withValues(alpha: 0.45))
                          : (_enabled
                              ? Ov2Colors.ctaInk
                              : Ov2Colors.ctaDisabledInk),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

Widget _ov2MaybeEnter({
  required Widget child,
  Duration? delay,
  Duration duration = Ov2Motion.content,
  double translateY = Ov2Motion.contentDy,
}) {
  if (delay == null) return child;
  return Ov2Enter(
    delay: delay,
    duration: duration,
    translateY: translateY,
    child: child,
  );
}

/// Full-width answer row (`.choice`).
class Ov2Choice extends StatelessWidget {
  const Ov2Choice({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.leading,
    this.center = false,
    this.compact = false,
    this.enterDelay,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final Widget? leading;
  final bool center;
  final bool compact;
  final Duration? enterDelay;

  @override
  Widget build(BuildContext context) {
    final m = Ov2Scale.of(context);
    final radius = BorderRadius.circular(m(13));
    return _ov2MaybeEnter(
      delay: enterDelay,
      duration: Ov2Motion.cardEnter,
      child: Semantics(
        button: true,
        selected: selected,
        child: Ov2Pressable(
          scale: Ov2Motion.cardScale,
          onTap: onTap,
          child: AnimatedContainer(
            duration: Ov2Motion.color,
            curve: Ov2Motion.easeOut,
            decoration: BoxDecoration(
              color: selected ? Ov2Colors.selectedFill : Colors.white,
              borderRadius: radius,
              border: Border.all(
                color: selected ? Ov2Colors.yellow : Ov2Colors.track,
                width: 1.5,
              ),
            ),
            child: Padding(
              padding: compact
                  ? EdgeInsets.symmetric(horizontal: m(12), vertical: m(7))
                  : EdgeInsets.symmetric(horizontal: m(14), vertical: m(12)),
              child: Row(
                mainAxisAlignment:
                    center ? MainAxisAlignment.center : MainAxisAlignment.start,
                children: [
                  if (leading != null) ...[leading!, SizedBox(width: m(10))],
                  Flexible(
                    child: Text(
                      label,
                      textAlign: center ? TextAlign.center : TextAlign.start,
                      style: m.text(Ov2Text.label).copyWith(fontSize: m(13)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pill chip (`.chip`).
class Ov2Chip extends StatelessWidget {
  const Ov2Chip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.enterDelay,
    this.enterDuration = Ov2Motion.pillEnter,
    this.leading,
    this.subtleSelection = false,
    this.hug = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Duration? enterDelay;
  final Duration enterDuration;

  /// Mark before the label; the row then reads from the left.
  final Widget? leading;
  final bool subtleSelection;

  /// As wide as its label (inside a [Wrap]) instead of filling the cell.
  final bool hug;

  @override
  Widget build(BuildContext context) {
    final pickedFill =
        subtleSelection ? Ov2Colors.sourcePickedFill : Ov2Colors.pickedFill;
    final pickedBorder =
        subtleSelection ? Ov2Colors.sourcePickedBorder : Ov2Colors.gold;
    return _ov2MaybeEnter(
      delay: enterDelay,
      duration: enterDuration,
      child: Semantics(
        button: true,
        selected: selected,
        child: Ov2Pressable(
          scale: Ov2Motion.pillScale,
          onTap: () {
            AppHaptics.selection();
            onTap();
          },
          child: AnimatedContainer(
            duration: Ov2Motion.color,
            curve: Ov2Motion.easeOut,
            width: hug ? null : double.infinity,
            constraints: BoxConstraints(minHeight: hug ? 44 : 50),
            padding: EdgeInsets.symmetric(horizontal: hug ? 16 : 12),
            alignment: hug ? null : Alignment.center,
            decoration: BoxDecoration(
              color: selected ? pickedFill : Colors.white,
              borderRadius: BorderRadius.circular(leading == null ? 999 : 16),
              border: Border.all(
                color: selected ? pickedBorder : Ov2Colors.track,
                width: selected && !subtleSelection ? 2 : 1,
                strokeAlign: BorderSide.strokeAlignInside,
              ),
            ),
            child: Row(
              mainAxisSize: hug ? MainAxisSize.min : MainAxisSize.max,
              mainAxisAlignment: leading == null
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.start,
              children: [
                if (leading case final icon?) ...[
                  icon,
                  const SizedBox(width: 10),
                ],
                Flexible(
                  child: Text(
                    label,
                    textAlign:
                        leading == null ? TextAlign.center : TextAlign.start,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Ov2Text.label.copyWith(
                      fontSize: 15,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                      color: Ov2Colors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Equal-width pill rows. Extra cells on the last row stay empty so the
/// last item keeps a single-column slot (e.g. 5 items in 2 columns).
class Ov2ChipGrid extends StatelessWidget {
  const Ov2ChipGrid({
    super.key,
    required this.columns,
    required this.itemCount,
    required this.itemBuilder,
    this.gap = 8,
  });

  final int columns;
  final int itemCount;
  final Widget Function(int index) itemBuilder;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var start = 0; start < itemCount; start += columns) {
      if (rows.isNotEmpty) rows.add(SizedBox(height: gap));
      rows.add(
        Row(
          children: [
            for (var i = 0; i < columns; i++) ...[
              if (i > 0) SizedBox(width: gap),
              Expanded(
                child: start + i < itemCount
                    ? itemBuilder(start + i)
                    : const SizedBox.shrink(),
              ),
            ],
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}

/// Reminder time card (`.time-pill`).
class Ov2TimePill extends StatelessWidget {
  const Ov2TimePill({
    super.key,
    required this.emoji,
    required this.label,
    required this.time,
    required this.selected,
    required this.onTap,
    this.enterDelay,
  });

  final String emoji;
  final String label;
  final String time;
  final bool selected;
  final VoidCallback onTap;
  final Duration? enterDelay;

  @override
  Widget build(BuildContext context) {
    final m = Ov2Scale.of(context);
    return _ov2MaybeEnter(
      delay: enterDelay,
      duration: Ov2Motion.cardEnter,
      child: Semantics(
      button: true,
      selected: selected,
      child: Ov2Pressable(
        scale: Ov2Motion.pillScale,
        onTap: onTap,
        child: AnimatedContainer(
          duration: Ov2Motion.color,
          curve: Ov2Motion.easeOut,
          decoration: BoxDecoration(
            color: selected ? Ov2Colors.pickedFill : Colors.white,
            borderRadius: BorderRadius.circular(m(19)),
            border: Border.all(
              color: selected ? Ov2Colors.gold : Ov2Colors.track,
              width: 1.5,
            ),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: m(78)),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: m(10), horizontal: m(4)),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(emoji, style: TextStyle(fontSize: m(17))),
                  SizedBox(height: m(4)),
                  Text(
                    label,
                    style: m.text(Ov2Text.label).copyWith(fontSize: m(11)),
                  ),
                  Text(
                    time,
                    style: m.text(Ov2Text.body).copyWith(
                      fontSize: m(10),
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
    );
  }
}

/// One icon and one message, centred a little above the middle. Shared by the
/// path, mic, result and reminder pages so the icon keeps one size.
class Ov2Focus extends StatelessWidget {
  const Ov2Focus({
    super.key,
    required this.children,
    this.alignHero = false,
  });

  final List<Widget> children;

  /// Keeps the hero and headline on one row across adjacent screens.
  final bool alignHero;

  @override
  Widget build(BuildContext context) {
    final m = Ov2Scale.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final content = Column(
          mainAxisSize: MainAxisSize.min,
          children: children,
        );
        final extra = (constraints.maxHeight - m(330)).clamp(
          0.0,
          constraints.maxHeight,
        );
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: alignHero
                ? Padding(
                    padding: EdgeInsets.only(top: extra * .4),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: content,
                    ),
                  )
                : Align(
                    alignment: const Alignment(0, -0.2),
                    child: content,
                  ),
          ),
        );
      },
    );
  }
}

class Ov2Hero extends StatelessWidget {
  const Ov2Hero(this.asset, {super.key, this.artScale = 1});

  final String asset;
  final double artScale;

  @override
  Widget build(BuildContext context) {
    final m = Ov2Scale.of(context);
    return Ov2Enter(
      delay: Ov2Motion.heroDelay,
      duration: Ov2Motion.hero,
      translateY: 0,
      scaleFrom: Ov2Motion.heroScale,
      child: Padding(
        padding: EdgeInsets.only(bottom: m(19)),
        child: SizedBox.square(
          dimension: m(130),
          child: Center(
            child: Image.asset(
              asset,
              width: m(130) * artScale,
              height: m(130) * artScale,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }
}

class Ov2Title extends StatelessWidget {
  const Ov2Title(
    this.text, {
    super.key,
    this.subtitle,
    this.center = false,
    this.showAccentBar = false,
    this.title,
    this.headlineDelay = Ov2Motion.headlineDelay,
    this.subtitleDelay = Ov2Motion.subtitleDelay,
    this.subtitleSpacing,
  });

  final String text;
  final Widget? title;
  final String? subtitle;
  final bool center;
  final bool showAccentBar;
  final Duration headlineDelay;
  final Duration subtitleDelay;
  final double? subtitleSpacing;

  @override
  Widget build(BuildContext context) {
    final m = Ov2Scale.of(context);
    final align = center ? TextAlign.center : TextAlign.start;
    return Column(
      crossAxisAlignment:
          center ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        Ov2Enter(
          delay: headlineDelay,
          duration: Ov2Motion.headline,
          translateY: Ov2Motion.headlineDy,
          child: title ??
              Text(text, style: m.text(Ov2Text.title), textAlign: align),
        ),
        if (showAccentBar) ...[
          SizedBox(height: m(8)),
          Ov2Enter(
            delay: Ov2Motion.underlineDelay,
            duration: Ov2Motion.subtitle,
            translateY: 0,
            child: Container(
              width: m(40),
              height: m(3),
              decoration: BoxDecoration(
                color: Ov2Colors.yellow,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ],
        if (subtitle != null) ...[
          SizedBox(height: subtitleSpacing ?? m(showAccentBar ? 13 : 9)),
          Ov2Enter(
            delay: subtitleDelay,
            duration: Ov2Motion.subtitle,
            translateY: Ov2Motion.subtitleDy,
            child: Text(
              subtitle!,
              style: m.text(Ov2Text.body),
              textAlign: align,
            ),
          ),
        ],
      ],
    );
  }
}

abstract final class Ov2Assets {
  static const _dir = 'assets/images/onboarding_v2';
  static const logo = 'assets/images/streak/v4/brand-banana.webp';
  static const landingHeroes = '$_dir/welcome_heroes.webp';
  static const mic = '$_dir/mic_icon.webp';
  static const placement = '$_dir/level_test_icon.webp';
  static const bell = '$_dir/bell_icon.webp';
  static const letsGo = '$_dir/ready_heroes.webp';

  /// Badge for a placement band; null when the band is unknown.
  static String? levelBadge(String band) => switch (band) {
        'Seed' => '$_dir/level_seed.webp',
        'Seed+' => '$_dir/level_seed_plus.webp',
        'Seed++' => '$_dir/level_seed_plus_plus.webp',
        'A1' => '$_dir/level_a1.webp',
        'A1+' => '$_dir/level_a1_plus.webp',
        'A2' => '$_dir/level_a2.webp',
        'A2+' => '$_dir/level_a2_plus.webp',
        'B1' => '$_dir/level_b1.webp',
        _ => null,
      };

  static String source(String id) => switch (id) {
        'friend_line' => '$_dir/source_friend.webp',
        'app_store' => '$_dir/source_store.webp',
        _ => '$_dir/source_$id.webp',
      };
}
