import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/streak_day_copy.dart';
import '../../domain/streak_week_model.dart';
import 'streak_share.dart';
import 'streak_v4_scene.dart';

/// What kind of day this is, which sets how big the moment is.
enum StreakDayKind {
  /// Same tree as yesterday: it perks up, the count steps up.
  ordinary,

  /// A new tree appears: it grows from the pedestal.
  stage,

  /// Day 7, 30, 100: new tree plus confetti and a fanfare.
  celebration,
}

StreakDayKind streakDayKindFor(int days) {
  if (streakV4CelebrationDays.contains(days)) return StreakDayKind.celebration;
  if (streakV4StageDays.contains(days)) return StreakDayKind.stage;
  return StreakDayKind.ordinary;
}

/// v4 Streak page, shared by UI v1 and v2.
///
/// Timeline: tree grows (or perks up) → yesterday's count slides out and
/// today's bounces in → today's circle ticks → stage card → buttons.
class SpeakingTreeView extends StatefulWidget {
  const SpeakingTreeView({
    super.key,
    required this.streakDays,
    required this.locale,
    required this.onHome,
    required this.onContinue,
    this.bonusLabel,
    this.playSound = true,
  });

  final int streakDays;
  final ContentLocale locale;

  /// Kept for callers; the v4 page leads with Share instead of Home.
  final VoidCallback onHome;
  final VoidCallback onContinue;

  /// Optional milestone bonus line (e.g. "+5 seeds").
  final String? bonusLabel;
  final bool playSound;

  static const shareKey = ValueKey('streak_share');
  static const continueKey = ValueKey('streak_continue');

  /// Whole intro, after which everything is in place.
  static const introLength = Duration(milliseconds: 2300);

  @override
  State<SpeakingTreeView> createState() => _SpeakingTreeViewState();
}

class _SpeakingTreeViewState extends State<SpeakingTreeView>
    with TickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: SpeakingTreeView.introLength,
  );
  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 34),
  )..repeat();
  late final AnimationController _leave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  );
  final List<Timer> _timers = [];
  final List<AudioPlayer> _players = [];
  var _sharing = false;
  var _leaving = false;

  StreakDayKind get _kind => streakDayKindFor(widget.streakDays);
  bool get _ordinary => _kind == StreakDayKind.ordinary;

  // ---- timeline (ms) ----
  int get _numberAt => _ordinary ? 710 : 810;
  int get _todayAt => _numberAt + 450;
  int get _cardAt => _numberAt + 700;
  int get _buttonsAt => _numberAt + 900;
  int get _progressAt => _numberAt + 900;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  void _start() {
    if (!mounted) return;
    if (MediaQuery.of(context).disableAnimations) {
      _intro.value = 1;
      _sfx(_kind == StreakDayKind.celebration
          ? 'streak_fanfare'
          : 'streak_land');
      return;
    }
    _intro.forward();
    if (_ordinary) {
      _at(200, () => _sfx('streak_today', .45));
    } else {
      _at(120, () => _sfx('streak_grow', .75));
    }
    _at(_numberAt + 140, () {
      if (_kind == StreakDayKind.celebration) {
        _sfx('streak_fanfare', .85);
        unawaited(HapticFeedback.heavyImpact());
      } else {
        _sfx('streak_land', .8);
        unawaited(HapticFeedback.mediumImpact());
      }
    });
    _at(_todayAt, () {
      _sfx('streak_today', .8);
      unawaited(HapticFeedback.lightImpact());
    });
  }

  void _at(int ms, VoidCallback fn) => _timers.add(
        Timer(Duration(milliseconds: ms), () {
          if (mounted) fn();
        }),
      );

  void _sfx(String name, [double volume = 1]) {
    if (!widget.playSound) return;
    final p = AudioPlayer();
    _players.add(p);
    unawaited(
      p
          .play(AssetSource('audio/$name.mp3'), volume: volume)
          .catchError((Object _) {}),
    );
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    for (final p in _players) {
      unawaited(p.dispose());
    }
    _intro.dispose();
    _ambient.dispose();
    _leave.dispose();
    super.dispose();
  }

  /// 0..1 progress of a beat starting at [startMs] lasting [ms].
  double _beat(int startMs, int ms) {
    final now = _intro.value * SpeakingTreeView.introLength.inMilliseconds;
    return ((now - startMs) / ms).clamp(0.0, 1.0);
  }

  Future<void> _continue() async {
    if (_leaving) return;
    _leaving = true;
    // Tree sways as we leave.
    unawaited(_leave.forward(from: 0));
    await Future<void>.delayed(const Duration(milliseconds: 200));
    widget.onContinue();
  }

  Future<void> _onShare(BuildContext buttonContext) async {
    if (_sharing) return;
    setState(() => _sharing = true);
    final box = buttonContext.findRenderObject() as RenderBox?;
    final origin = box != null && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
    try {
      await shareStreakCelebration(
        context: context,
        streakDays: widget.streakDays,
        locale: widget.locale,
        sharePositionOrigin: origin,
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final days = widget.streakDays;
    final look = streakV4LookFor(days);
    final en = ContentLocaleResolver.isEnglish(widget.locale);
    final copy = streakDayCopyFor(days);
    final next = streakV4NextStageDay(days);

    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final h = c.maxHeight;
        final safe = MediaQuery.paddingOf(context);
        final treeW = w * look.treeWidth;
        final treeBottom = h * StreakV4Layout.treeBottom;

        return Stack(
          fit: StackFit.expand,
          children: [
            StreakV4Backdrop(look: look, clouds: _ambient),
            if (look.birds) _Birds(animation: _ambient, w: w, h: h),
            // Light from the pedestal as a new tree grows.
            if (!_ordinary)
              Positioned(
                left: w * .15,
                width: w * .70,
                bottom: treeBottom - w * .35,
                height: w * .70,
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _intro,
                    builder: (_, __) {
                      final t = _beat(0, 1300);
                      final a = t < .35 ? t / .35 : 1 - (t - .35) / .65;
                      return Opacity(
                        opacity: a.clamp(0.0, 1.0),
                        child: Transform.scale(
                          scale: .4 + .9 * t,
                          child: const DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  Color(0xFFFFF6C4),
                                  Color(0x88FFE27A),
                                  Color(0x00FFE27A),
                                ],
                                stops: [0, .45, 1],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            // The tree.
            Positioned(
              left: (w - treeW) / 2,
              width: treeW,
              bottom: treeBottom,
              child: AnimatedBuilder(
                animation: Listenable.merge([_intro, _ambient, _leave]),
                builder: (context, child) {
                  final sway =
                      math.sin(_ambient.value * 2 * math.pi * 34 / 5) * .026;
                  final leave = math.sin(_leave.value * math.pi * 2) *
                      (1 - _leave.value) *
                      .07;
                  var sx = 1.0, sy = 1.0, opacity = 1.0;
                  if (_ordinary) {
                    final t = _beat(150, 700);
                    sx = 1 + .05 * math.sin(t * math.pi * 2) * (1 - t);
                    sy = 1 - .05 * math.sin(t * math.pi * 2) * (1 - t);
                  } else {
                    final t = _beat(150, 900);
                    if (t <= 0) opacity = 0;
                    final g = _grow(t);
                    sx = g.$1;
                    sy = g.$2;
                    opacity = t <= 0 ? 0 : math.min(1, t / .3);
                  }
                  return Opacity(
                    opacity: opacity,
                    child: Transform(
                      alignment: Alignment.bottomCenter,
                      transform: Matrix4.identity()
                        ..rotateZ(sway + leave)
                        ..scaleByDouble(sx, sy, 1, 1),
                      child: child,
                    ),
                  );
                },
                child: Image.asset(look.treeAsset, fit: BoxFit.contain),
              ),
            ),
            if (look.capybara)
              Positioned(
                left: w * .64,
                width: w * .27,
                bottom: h * StreakV4Layout.capyBottom,
                child: Image.asset(streakV4CapyAsset, fit: BoxFit.contain),
              ),
            _FloatingMagic(
              animation: _ambient,
              stageDay: look.stageDay,
              w: w,
              h: h,
            ),
            // Falling leaves (new tree) or rising sparkles (ordinary day).
            _IntroParticles(
              intro: _intro,
              ordinary: _ordinary,
              stageDay: look.stageDay,
              startMs: _ordinary ? 200 : 650,
              w: w,
              h: h,
            ),
            if (_kind == StreakDayKind.celebration)
              _Confetti(intro: _intro, startMs: _numberAt + 140, w: w, h: h),
            // Count, label and stage card.
            Positioned(
              left: 0,
              right: 0,
              top: math.max(h * .06, safe.top + 8),
              child: Column(
                children: [
                  AnimatedBuilder(
                    animation: _intro,
                    builder: (_, __) => _Count(
                      fadeIn: _beat(350, 200),
                      swap: _beat(_numberAt, 140),
                      landed: _beat(_numberAt + 140, 480),
                      glow: _beat(_numberAt + 140, 900),
                      days: days,
                      night: look.night,
                      fontSize: w * .22,
                    ),
                  ),
                  Text(
                    ContentLocaleResolver.streakDaysLabel(widget.locale),
                    style: (en ? AppTheme.latin : AppTheme.thai)(
                      fontSize: math.min(22, w * .05),
                      fontWeight: FontWeight.w700,
                      color: look.night
                          ? const Color(0xFFFFF6D4)
                          : const Color(0xFF33251E),
                    ),
                  ),
                  SizedBox(height: w * .03),
                  _reveal(
                    _cardAt,
                    360,
                    dy: 12,
                    child: _StageCard(
                      title: copy.titleFor(english: en),
                      message: copy.messageFor(english: en),
                      english: en,
                      w: w,
                      progress: !_ordinary || next == null
                          ? null
                          : _Progress(
                              english: en,
                              label:
                                  ContentLocaleResolver.streakDaysToNextStage(
                                next - days,
                                streakDayCopyFor(next).titleFor(english: en),
                                widget.locale,
                              ),
                              from: _stageFraction(days - 1),
                              to: _stageFraction(days),
                              fill: _intro,
                              beat: () => _beat(_progressAt, 600),
                            ),
                      bonus: widget.bonusLabel,
                    ),
                  ),
                ],
              ),
            ),
            // Week + buttons.
            Positioned(
              left: w * .04,
              right: w * .04,
              bottom: math.max(h * .026, safe.bottom + 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedBuilder(
                    animation: _intro,
                    builder: (_, __) => _Week(
                      slots: buildStreakWeekSlots(
                        streakDays: days,
                        english: en,
                      ),
                      todayPop: _beat(_todayAt, 420),
                      english: en,
                      w: w,
                    ),
                  ),
                  SizedBox(height: w * .025),
                  _reveal(
                    _buttonsAt,
                    320,
                    dy: 14,
                    child: Row(
                      children: [
                        Builder(
                          builder: (buttonContext) => _ShareButton(
                            label: ContentLocaleResolver.streakShareAction(
                              widget.locale,
                            ),
                            english: en,
                            invite: _ordinary ? null : _ambient,
                            onPressed: _sharing
                                ? null
                                : () => _onShare(buttonContext),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _ContinueButton(
                            label: ContentLocaleResolver.streakContinueLabel(
                              widget.locale,
                            ),
                            english: en,
                            onPressed: _continue,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  /// Fraction of the way from this stage to the next.
  double _stageFraction(int day) {
    final stage = streakV4LookFor(widget.streakDays).stageDay;
    final next = streakV4NextStageDay(widget.streakDays);
    if (next == null) return 1;
    return ((day - stage) / (next - stage)).clamp(0.0, 1.0);
  }

  /// Hidden until [startMs], then fades and slides up into place.
  Widget _reveal(int startMs, int ms, {required double dy, required Widget child}) {
    return AnimatedBuilder(
      animation: _intro,
      builder: (context, child) {
        final t = Curves.easeOutBack.transform(_beat(startMs, ms));
        final shown = _beat(startMs, ms) > 0;
        return IgnorePointer(
          ignoring: _beat(startMs, ms) < .5,
          child: Opacity(
            opacity: shown ? _beat(startMs, ms) : 0,
            child: Transform.translate(
              offset: Offset(0, dy * (1 - t)),
              child: child,
            ),
          ),
        );
      },
      child: child,
    );
  }

  /// Squash-and-stretch growth from the pedestal: (scaleX, scaleY).
  static (double, double) _grow(double t) {
    if (t <= 0) return (.55, .05);
    if (t < .55) {
      final u = Curves.easeOut.transform(t / .55);
      return (.55 + .35 * u, .05 + 1.07 * u);
    }
    if (t < .78) {
      final u = (t - .55) / .23;
      return (.9 + .16 * u, 1.12 - .18 * u);
    }
    final u = (t - .78) / .22;
    return (1.06 - .06 * u, .94 + .06 * u);
  }
}

class _Count extends StatelessWidget {
  const _Count({
    required this.fadeIn,
    required this.swap,
    required this.landed,
    required this.glow,
    required this.days,
    required this.night,
    required this.fontSize,
  });

  final double fadeIn;
  final double swap;
  final double landed;
  final double glow;
  final int days;
  final bool night;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final color = night ? const Color(0xFFFFF6D4) : const Color(0xFF33251E);
    final glowA = math.sin(glow * math.pi);
    final style = TextStyle(
      fontFamily: 'LilitaOne',
      fontSize: fontSize,
      height: .99,
      color: color,
      shadows: [
        Shadow(
          color: const Color(0xFFFFD24A).withValues(alpha: glowA),
          blurRadius: fontSize * .28 * glowA,
        ),
      ],
    );
    final showNew = swap >= 1;
    final Widget number;
    if (!showNew) {
      // Yesterday's count fades in, then slides up and out.
      number = Opacity(
        opacity: (fadeIn * (1 - swap)).clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, -fontSize * .4 * swap + 8 * (1 - fadeIn)),
          child: Text('${math.max(0, days - 1)}', style: style),
        ),
      );
    } else {
      final t = landed;
      final scale = t < .55
          ? .6 + .65 * Curves.easeOut.transform(t / .55)
          : 1.25 - .25 * Curves.easeOut.transform((t - .55) / .45);
      number = Opacity(
        opacity: math.min(1, t / .3),
        child: Transform.translate(
          offset: Offset(0, fontSize * .4 * (1 - math.min(1, t / .55))),
          child: Transform.scale(
            scale: scale,
            child: Text('$days', style: style),
          ),
        ),
      );
    }
    return Semantics(
      header: true,
      label: '$days',
      child: ExcludeSemantics(child: number),
    );
  }
}

class _StageCard extends StatelessWidget {
  const _StageCard({
    required this.title,
    required this.message,
    required this.english,
    required this.w,
    this.progress,
    this.bonus,
  });

  final String title;
  final String message;
  final bool english;
  final double w;
  final Widget? progress;
  final String? bonus;

  @override
  Widget build(BuildContext context) {
    final style = english ? AppTheme.latin : AppTheme.thai;
    return Container(
      constraints: BoxConstraints(maxWidth: w * .94),
      padding: EdgeInsets.symmetric(horizontal: w * .04, vertical: w * .025),
      decoration: BoxDecoration(
        color: const Color(0xF7FFFDF9),
        borderRadius: BorderRadius.circular(w * .05),
        boxShadow: const [
          BoxShadow(color: Color(0x0F432716), blurRadius: 15, offset: Offset(0, 5)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: style(
              fontSize: math.min(18, w * .042),
              fontWeight: FontWeight.w700,
              color: const Color(0xFF33251E),
            ),
          ),
          Text(
            message,
            textAlign: TextAlign.center,
            style: style(
              fontSize: math.min(15, w * .034),
              color: const Color(0xFF675B50),
            ),
          ),
          if (progress != null) ...[
            SizedBox(height: w * .016),
            progress!,
          ],
          if (bonus != null) ...[
            SizedBox(height: w * .016),
            Text(
              bonus!,
              textAlign: TextAlign.center,
              style: style(
                fontSize: math.min(14, w * .032),
                fontWeight: FontWeight.w700,
                color: const Color(0xFFB06A00),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// "N days to the next stage" with a bar that fills a notch today.
class _Progress extends StatelessWidget {
  const _Progress({
    required this.label,
    required this.english,
    required this.from,
    required this.to,
    required this.fill,
    required this.beat,
  });

  final String label;
  final bool english;
  final double from;
  final double to;
  final Animation<double> fill;
  final double Function() beat;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          key: const ValueKey('streak_next_stage'),
          style: (english ? AppTheme.latin : AppTheme.thai)(
            fontSize: 12.5,
            color: const Color(0xFF8A7A6E),
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          width: 190,
          height: 7,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: ColoredBox(
              color: const Color(0xFFEFE6DA),
              child: AnimatedBuilder(
                animation: fill,
                builder: (_, __) {
                  final t =
                      Curves.easeOutBack.transform(beat()).clamp(0.0, 1.2);
                  final v = (from + (to - from) * t).clamp(0.0, 1.0);
                  return FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: v,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFFFFC83A), Color(0xFFF39A1F)],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Week extends StatelessWidget {
  const _Week({
    required this.slots,
    required this.todayPop,
    required this.english,
    required this.w,
  });

  final List<StreakDaySlot> slots;

  /// 0..1: today's circle is empty until this starts, then pops in.
  final double todayPop;
  final bool english;
  final double w;

  @override
  Widget build(BuildContext context) {
    final dot = w * .075;
    return Container(
      padding: EdgeInsets.all(w * .024),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFDF9),
        borderRadius: BorderRadius.circular(w * .05),
      ),
      child: Row(
        children: [
          for (final s in slots)
            Expanded(
              child: Column(
                children: [
                  Text(
                    s.dayLabel,
                    style: (english ? AppTheme.latin : AppTheme.thai)(
                      fontSize: math.min(13, w * .032),
                      color: const Color(0xFF74665A),
                    ),
                  ),
                  SizedBox(height: w * .01),
                  _dot(s, dot),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _dot(StreakDaySlot s, double size) {
    final done = s.isCompleted && (!s.isToday || todayPop > 0);
    var scale = 1.0;
    var ring = 0.0;
    if (s.isToday && todayPop > 0) {
      final t = todayPop;
      scale = t < .6
          ? 1.35 * Curves.easeOut.transform(t / .6)
          : 1.35 - .35 * Curves.easeOut.transform((t - .6) / .4);
      ring = t;
    }
    return Transform.scale(
      scale: scale,
      child: Container(
        key: s.isToday ? const ValueKey('streak_today_dot') : null,
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: done ? const Color(0xFFDC6700) : null,
          border: Border.all(
            color: done ? const Color(0xFFDC6700) : const Color(0xFFECE6DE),
            width: 2,
          ),
          boxShadow: ring > 0 && ring < 1
              ? [
                  BoxShadow(
                    color: const Color(0xFFDC6700)
                        .withValues(alpha: .66 * (1 - ring)),
                    spreadRadius: size * .4 * ring,
                  ),
                ]
              : null,
        ),
        child: done
            ? Icon(Icons.check_rounded, size: size * .72, color: Colors.white)
            : null,
      ),
    );
  }
}

class _ShareButton extends StatelessWidget {
  const _ShareButton({
    required this.label,
    required this.english,
    required this.onPressed,
    this.invite,
  });

  final String label;
  final bool english;
  final VoidCallback? onPressed;

  /// On stage days, a gentle pulse every few seconds invites sharing.
  final Animation<double>? invite;

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE9E1D4)),
      ),
      child: InkWell(
        key: SpeakingTreeView.shareKey,
        borderRadius: BorderRadius.circular(16),
        onTap: onPressed,
        child: SizedBox(
          height: 52,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(streakShareIcon(), size: 20, color: const Color(0xFF38281E)),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: (english ? AppTheme.latin : AppTheme.thai)(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF38281E),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final a = invite;
    if (a == null) return button;
    return AnimatedBuilder(
      animation: a,
      builder: (context, child) {
        // 34 s loop: pulse once every ~2.8 s after the intro.
        final s = a.value * 34 % 2.8 / 2.8;
        final p = s > .7 && s < .9 ? math.sin((s - .7) / .2 * math.pi) : 0.0;
        return Transform.scale(
          scale: 1 + .06 * p,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFFD43B).withValues(alpha: .35 * p),
                  spreadRadius: 6 * p,
                ),
              ],
            ),
            child: child,
          ),
        );
      },
      child: button,
    );
  }
}

class _ContinueButton extends StatelessWidget {
  const _ContinueButton({
    required this.label,
    required this.english,
    required this.onPressed,
  });

  final String label;
  final bool english;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(color: Color(0xFFE5AA10), offset: Offset(0, 4)),
        ],
      ),
      child: Material(
        color: const Color(0xFFFFDA37),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          key: SpeakingTreeView.continueKey,
          borderRadius: BorderRadius.circular(16),
          onTap: onPressed,
          child: SizedBox(
            height: 52,
            child: Center(
              child: Text(
                label,
                style: (english ? AppTheme.latin : AppTheme.thai)(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF2E211B),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Slow floating sparkles and notes around the tree (always on).
class _FloatingMagic extends StatelessWidget {
  const _FloatingMagic({
    required this.animation,
    required this.stageDay,
    required this.w,
    required this.h,
  });

  final Animation<double> animation;
  final int stageDay;
  final double w;
  final double h;

  @override
  Widget build(BuildContext context) {
    final count = stageDay == 100 ? 36 : 12;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: animation,
        builder: (_, __) {
          final secs = animation.value * 34;
          return Stack(
            children: [
              for (var n = 0; n < count; n++)
                _particle(n, ((secs + n * .41) % 3) / 3),
            ],
          );
        },
      ),
    );
  }

  Widget _particle(int n, double t) {
    final opacity = t < .35 ? t / .35 : 1 - (t - .35) / .65;
    final note = n % 4 == 0 && stageDay >= 14;
    final left = w * (5 + (n * 37) % 89) / 100;
    final top = h * (stageDay == 100 ? 5 + n * 23 % 65 : 42 + n * 17 % 28) / 100;
    return Positioned(
      left: left + w * .03 * t,
      top: top - w * .20 * t,
      child: Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: Transform.rotate(
          angle: t * 25 * math.pi / 180,
          child: Text(
            note ? '♪' : '•',
            style: TextStyle(
              fontFamily: 'LilitaOne',
              fontSize: w * .05,
              color: const Color(0xFFFFF7BC),
              shadows: const [Shadow(color: Color(0xFFFFBE38), blurRadius: 6)],
            ),
          ),
        ),
      ),
    );
  }
}

/// Leaves falling as a new tree grows, or sparkles rising on an ordinary day.
class _IntroParticles extends StatelessWidget {
  const _IntroParticles({
    required this.intro,
    required this.ordinary,
    required this.stageDay,
    required this.startMs,
    required this.w,
    required this.h,
  });

  final Animation<double> intro;
  final bool ordinary;
  final int stageDay;
  final int startMs;
  final double w;
  final double h;

  @override
  Widget build(BuildContext context) {
    if (!ordinary && stageDay < 3) return const SizedBox.shrink();
    final leafColor = stageDay == 30
        ? const Color(0xFFF6A3B4)
        : stageDay >= 60
            ? const Color(0xFFF5C443)
            : const Color(0xFF7CC35A);
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: intro,
        builder: (_, __) {
          final ms = intro.value * SpeakingTreeView.introLength.inMilliseconds;
          final children = <Widget>[];
          final n = ordinary ? 9 : 7;
          for (var k = 0; k < n; k++) {
            final delay = ordinary ? k * 70 : k * 90;
            final life = ordinary ? 1200 : 1600;
            final t = ((ms - startMs - delay) / life).clamp(0.0, 1.0);
            if (t <= 0 || t >= 1) continue;
            if (ordinary) {
              final a = t < .3 ? t / .3 : 1 - (t - .3) / .7;
              children.add(Positioned(
                left: w * (34 + (k * 17) % 34) / 100,
                top: h * (36 + (k * 11) % 16) / 100 - w * .14 * t,
                child: Opacity(
                  opacity: a.clamp(0.0, 1.0),
                  child: Transform.scale(
                    scale: .6 + .5 * t,
                    child: Text(
                      k % 3 == 0 ? '♪' : '✦',
                      style: TextStyle(
                        fontFamily: 'LilitaOne',
                        fontSize: w * .045,
                        color: const Color(0xFFFFF3A6),
                        shadows: const [
                          Shadow(color: Color(0xFFFFBE38), blurRadius: 6),
                        ],
                      ),
                    ),
                  ),
                ),
              ));
            } else {
              final dir = k.isOdd ? 1 : -1;
              final a = t < .15 ? t / .15 : 1 - t;
              children.add(Positioned(
                left: w * (38 + (k * 29) % 26) / 100 + w * (.04 + k * .02) * dir * t,
                top: h * .44 + w * .24 * Curves.easeIn.transform(t),
                child: Opacity(
                  opacity: a.clamp(0.0, 1.0),
                  child: Transform.rotate(
                    angle: dir * (120 + k * 40) * math.pi / 180 * t,
                    child: Container(
                      width: w * .024,
                      height: w * .014,
                      decoration: BoxDecoration(
                        color: leafColor,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(99),
                          bottomRight: Radius.circular(99),
                        ),
                      ),
                    ),
                  ),
                ),
              ));
            }
          }
          return Stack(children: children);
        },
      ),
    );
  }
}

/// Gold confetti from the number on day 7, 30 and 100.
class _Confetti extends StatelessWidget {
  const _Confetti({
    required this.intro,
    required this.startMs,
    required this.w,
    required this.h,
  });

  final Animation<double> intro;
  final int startMs;
  final double w;
  final double h;

  static const _colors = [
    Color(0xFFFFD43B),
    Color(0xFFFFB02E),
    Color(0xFFFFF3A6),
    Color(0xFFFF8A5C),
    Color(0xFF9BE36D),
    Color(0xFF7CC8FF),
  ];

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: intro,
        builder: (_, __) {
          final ms = intro.value * SpeakingTreeView.introLength.inMilliseconds;
          final t = ((ms - startMs) / 1300).clamp(0.0, 1.0);
          if (t <= 0 || t >= 1) return const SizedBox.shrink();
          final e = Curves.easeOutCubic.transform(t);
          return Stack(
            children: [
              for (var k = 0; k < 44; k++)
                () {
                  final a = k / 44 * math.pi * 2;
                  final d = w * (24 + (k * 7) % 26) / 100;
                  final x = math.cos(a) * d * e;
                  final y = (math.sin(a) * d - w * .10) * e + w * .14 * t * t;
                  return Positioned(
                    left: w / 2 + x - w * .015,
                    top: h * .16 + y,
                    child: Opacity(
                      opacity: t < .7 ? 1 : (1 - (t - .7) / .3),
                      child: Transform.rotate(
                        angle: k * 47 * math.pi / 180 * t,
                        child: Container(
                          width: w * .03,
                          height: w * .017,
                          decoration: BoxDecoration(
                            color: _colors[k % _colors.length],
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                  );
                }(),
            ],
          );
        },
      ),
    );
  }
}

/// Small birds crossing the sky now and then (days 14–59).
class _Birds extends StatelessWidget {
  const _Birds({required this.animation, required this.w, required this.h});

  final Animation<double> animation;
  final double w;
  final double h;

  // (top, width, period s, start offset s, extra x, extra y)
  static const _birds = <(double, double, double, double, double, double)>[
    (.30, .07, 17, 0, 0, 0),
    (.25, .05, 17, .3, -.06, .02),
    (.36, .06, 22.6, 6, 0, 0),
  ];

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: animation,
        builder: (_, __) {
          final secs = animation.value * 34;
          return Stack(
            children: [
              for (final b in _birds) _bird(b, secs),
            ],
          );
        },
      ),
    );
  }

  Widget _bird((double, double, double, double, double, double) b, double secs) {
    final t = ((secs - b.$4) % b.$3) / b.$3;
    // Crosses in the first half of each cycle, then rests off screen.
    if (t > .48) return const SizedBox.shrink();
    final x = t / .48;
    final flap = math.sin(secs * 2 * math.pi / .9);
    return Positioned(
      left: -w * .12 + w * b.$5 + w * 1.4 * x,
      top: h * b.$1 + w * b.$6 + w * .015 * math.sin(x * math.pi * 3),
      width: w * b.$2,
      height: w * b.$2 * .5,
      child: CustomPaint(painter: _BirdPainter(flap)),
    );
  }
}

class _BirdPainter extends CustomPainter {
  _BirdPainter(this.flap);

  /// -1..1 wing position.
  final double flap;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final wing = h * (.1 + .45 * (1 - (flap + 1) / 2 * 1.35));
    final path = Path()
      ..moveTo(w * .05, h * .6)
      ..quadraticBezierTo(w * .27, wing, w * .5, h * .55)
      ..quadraticBezierTo(w * .73, wing, w * .95, h * .6);
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF5A4636)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.4, w * .075)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_BirdPainter old) => old.flap != flap;
}
