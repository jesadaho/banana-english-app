import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/speaking_tree_stage.dart';
import '../../domain/streak_day_copy.dart';
import '../../domain/streak_week_model.dart';
import 'streak_week_tracker.dart';
import 'streak_share.dart';

/// Shared crop for scene + tree so the dirt mound stays on the stone base.
const _frameAlignment = Alignment(0, 0.12);

/// Scale the tree from the pedestal, not the center, so it doesn't lift off.
const _treeGroundAlignment = Alignment(0, 0.42);

class SpeakingTreeView extends StatefulWidget {
  const SpeakingTreeView({
    super.key,
    required this.streakDays,
    required this.locale,
    required this.onHome,
    required this.onContinue,
  });

  final int streakDays;
  final ContentLocale locale;
  final VoidCallback onHome;
  final VoidCallback onContinue;

  @override
  State<SpeakingTreeView> createState() => _SpeakingTreeViewState();
}

class _SpeakingTreeViewState extends State<SpeakingTreeView>
    with TickerProviderStateMixin {
  late final AnimationController _breathe;
  late final AnimationController _fx;
  var _sharing = false;

  static const _fxLoop = Duration(seconds: 12);

  @override
  void initState() {
    super.initState();
    _breathe = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat(reverse: true);
    _fx = AnimationController(
      vsync: this,
      duration: _fxLoop,
    )..repeat();
  }

  @override
  void dispose() {
    _breathe.dispose();
    _fx.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stage = speakingTreeStageFor(widget.streakDays);
    final milestone = isSpeakingTreeMilestone(widget.streakDays);
    final isEn = ContentLocaleResolver.isEnglish(widget.locale);
    final weekSlots = buildStreakWeekSlots(
      streakDays: widget.streakDays,
      english: isEn,
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        _Scene(asset: stage.sceneAsset(widget.streakDays)),
        AnimatedBuilder(
          animation: _breathe,
          builder: (context, child) {
            final breathe = 1 + (_breathe.value * .006);
            final lift =
                MediaQuery.sizeOf(context).height * stage.treeLiftFactor;
            return Transform.translate(
              offset: Offset(0, -lift),
              child: Transform.scale(
                scale: breathe,
                alignment: _treeGroundAlignment,
                child: child,
              ),
            );
          },
          child: Image.asset(
            stage.treeAsset,
            fit: BoxFit.cover,
            alignment: _frameAlignment,
          ),
        ),
        _MagicEffects(
          animation: _fx,
          loop: _fxLoop,
          streakDays: widget.streakDays,
        ),
        if (stage.characterAsset != null)
          _StageCharacter(
            asset: stage.characterAsset!,
            stageDay: stage.milestoneDay,
            liftFactor: stage.treeLiftFactor,
            animation: _breathe,
          ),
        SafeArea(
          minimum: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            children: [
              Align(
                alignment: Alignment.topRight,
                child: milestone
                    ? Builder(
                        builder: (buttonContext) {
                          return _RoundButton(
                            icon: streakShareIcon(),
                            semanticLabel:
                                ContentLocaleResolver.streakShareStatsLabel(
                              widget.locale,
                            ),
                            onPressed:
                                _sharing ? null : () => _onShare(buttonContext),
                          );
                        },
                      )
                    : const SizedBox(height: 48),
              ),
              _StreakNumber(
                days: widget.streakDays,
                locale: widget.locale,
              ),
              if (!milestone) ...[
                const SizedBox(height: 16),
                _StageCard(
                  copy: streakDayCopyFor(widget.streakDays),
                  locale: widget.locale,
                ),
              ],
              const Spacer(),
              if (!milestone) ...[
                StreakWeekTracker(slots: weekSlots, english: isEn),
                const SizedBox(height: 12),
              ],
              _BottomActions(
                locale: widget.locale,
                onHome: widget.onHome,
                onContinue: widget.onContinue,
              ),
            ],
          ),
        ),
      ],
    );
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
}

class _Scene extends StatelessWidget {
  const _Scene({required this.asset});

  final String asset;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(asset, fit: BoxFit.cover, alignment: _frameAlignment),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x08000000), Color(0x00000000), Color(0x220E1A22)],
              stops: [0, .58, 1],
            ),
          ),
        ),
      ],
    );
  }
}

class _StreakNumber extends StatelessWidget {
  const _StreakNumber({
    required this.days,
    required this.locale,
  });

  final int days;
  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    final isEn = ContentLocaleResolver.isEnglish(locale);
    final label = ContentLocaleResolver.streakDaysLabel(locale);
    final labelStyle = isEn ? AppTheme.latin : AppTheme.thai;
    return Semantics(
      header: true,
      label: '$days $label',
      child: Column(
        children: [
          Text(
            '$days',
            style: AppTheme.latin(
              fontSize: 92,
              height: .9,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ).copyWith(shadows: const [
              Shadow(blurRadius: 18, color: Color(0x55000000))
            ]),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: labelStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ).copyWith(shadows: const [
              Shadow(blurRadius: 12, color: Color(0x66000000))
            ]),
          ),
        ],
      ),
    );
  }
}

class _StageCard extends StatelessWidget {
  const _StageCard({
    required this.copy,
    required this.locale,
  });

  final StreakDayCopy copy;
  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    final isEn = ContentLocaleResolver.isEnglish(locale);
    final textStyle = isEn ? AppTheme.latin : AppTheme.thai;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 18,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              copy.titleFor(english: isEn),
              textAlign: TextAlign.center,
              style: textStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.charcoal,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              copy.messageFor(english: isEn),
              textAlign: TextAlign.center,
              style: textStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.mutedGray,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomActions extends StatelessWidget {
  const _BottomActions({
    required this.locale,
    required this.onHome,
    required this.onContinue,
  });

  final ContentLocale locale;
  final VoidCallback onHome;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final isEn = ContentLocaleResolver.isEnglish(locale);
    final labelStyle = isEn ? AppTheme.latin : AppTheme.thai;
    return Row(
      children: [
        _RoundButton(
          icon: Icons.home_rounded,
          semanticLabel: ContentLocaleResolver.streakHomeLabel(locale),
          onPressed: onHome,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SizedBox(
            height: 58,
            child: FilledButton(
              onPressed: onContinue,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(58),
                maximumSize: const Size(double.infinity, 58),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                backgroundColor: const Color(0xFFFFC21C),
                foregroundColor: AppColors.charcoal,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22)),
              ),
              child: Text(
                ContentLocaleResolver.streakContinueLabel(locale),
                style: labelStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.charcoal,
                  height: 1.0,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.semanticLabel,
    this.onPressed,
  });
  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: Colors.white.withValues(alpha: .92),
        borderRadius: BorderRadius.circular(20),
        child: IconButton(
            onPressed: onPressed,
            icon: Icon(icon),
            iconSize: 27,
            constraints: const BoxConstraints.tightFor(width: 58, height: 58)),
      ),
    );
  }
}

class _StageCharacter extends StatelessWidget {
  const _StageCharacter({
    required this.asset,
    required this.stageDay,
    required this.liftFactor,
    required this.animation,
  });
  final String asset;
  final int stageDay;
  final double liftFactor;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final baseBottom = stageDay == 14 ? .38 : .25;
    return Positioned(
      left: stageDay == 14 ? size.width * .58 : size.width * .61,
      bottom: size.height * (baseBottom + liftFactor),
      width: stageDay == 14 ? size.width * .18 : size.width * .28,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, child) => Transform.scale(
          scale: 1 + animation.value * .008,
          alignment: Alignment.bottomCenter,
          child: child,
        ),
        child: Image.asset(asset, fit: BoxFit.contain),
      ),
    );
  }
}

class _MagicEffects extends StatelessWidget {
  const _MagicEffects({
    required this.animation,
    required this.loop,
    required this.streakDays,
  });

  final Animation<double> animation;
  final Duration loop;
  final int streakDays;

  static const _gold = Color(0xFFFFF0A4);
  static const _sparkGlow = Color(0xFFFFC72C);
  static const _energy = Color(0xD1FFE97D);

  double _cycle(double periodSec, [double delaySec = 0]) {
    final elapsed = animation.value * loop.inMilliseconds / 1000;
    var t = (elapsed - delaySec) / periodSec;
    t -= t.floorToDouble();
    if (t < 0) t += 1;
    return t;
  }

  double _wave(double t) => math.sin(t * math.pi).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          final size = MediaQuery.sizeOf(context);
          final w = size.width;
          final h = size.height;
          final glowT = _wave(_cycle(2.8));
          final energyT = _cycle(2.8);
          final glowWidth = streakDays >= 30
              ? w * 0.39
              : streakDays <= 1
                  ? w * 0.23
                  : w * 0.32;
          final energyTop = streakDays <= 1 ? 0.60 : 0.56;
          final energyHeight = streakDays <= 1 ? 0.07 : 0.12;

          return Stack(
            children: [
              if (streakDays >= 100) _day100Ring(w, h),
              Positioned(
                left: w * 0.50 - glowWidth / 2,
                top: h * 0.67 - glowWidth / 2,
                width: glowWidth,
                height: glowWidth,
                child: Opacity(
                  opacity: 0.42 + 0.50 * glowT,
                  child: Transform.scale(
                    scale: 0.88 + 0.20 * glowT,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            Color(0xB8FFEB80),
                            Color(0x38FFC420),
                            Color(0x00FFC420),
                          ],
                          stops: [0, 0.42, 0.70],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              _energyVein(
                left: w * 0.49,
                top: h * energyTop,
                height: h * energyHeight,
                t: energyT,
              ),
              for (final spark in _sparks) _sparkDot(w, h, spark),
              if (streakDays >= 60 && streakDays < 100) _fruitEnergy(w, h),
            ],
          );
        },
      ),
    );
  }

  static const _sparks = <(double x, double y, double size, double delay)>[
    (0.41, 0.61, 6, -0.7),
    (0.58, 0.58, 4, -1.8),
    (0.46, 0.53, 5, -2.6),
    (0.62, 0.64, 6, -1.1),
  ];

  static const _fruitParticles =
      <(double x, double y, double dx, double dy, double size, double delay)>[
    (0.12, 0.72, -7, -24, 4, -0.4),
    (0.34, 0.30, 5, -17, 3, -2.1),
    (0.54, 0.82, -3, -25, 4, -1.3),
    (0.76, 0.44, 7, -20, 3, -2.7),
    (0.91, 0.70, 4, -27, 4, -0.9),
    (0.61, 0.18, -5, -16, 2, -1.8),
  ];

  Widget _energyVein({
    required double left,
    required double top,
    required double height,
    required double t,
  }) {
    final opacity =
        (t < 0.45 ? 0.9 * (t / 0.45) : 0.9 * (1 - (t - 0.45) / 0.55))
            .clamp(0.0, 1.0);
    final ty = 18.0 + (-12.0 - 18.0) * t;
    final rot = (-5.0 + 9.0 * t) * math.pi / 180;
    final sy = 0.65 + 0.43 * t;
    return Positioned(
      left: left,
      top: top,
      width: 3,
      height: height,
      child: Opacity(
        opacity: opacity,
        child: Transform.translate(
          offset: Offset(0, ty),
          child: Transform.rotate(
            angle: rot,
            child: Transform.scale(
              scaleY: sy,
              alignment: Alignment.bottomCenter,
              child: const SizedBox.expand(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.all(Radius.circular(99)),
                    color: _energy,
                    boxShadow: [
                      BoxShadow(color: Color(0xFFFFD85B), blurRadius: 6),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sparkDot(
    double w,
    double h,
    (double x, double y, double size, double delay) spark,
  ) {
    final t = _wave(_cycle(3.6, spark.$4));
    final size = spark.$3;
    return Positioned(
      left: w * spark.$1,
      top: h * spark.$2 + (8 - 18 * t),
      width: size,
      height: size,
      child: Opacity(
        opacity: 0.22 + 0.78 * t,
        child: Transform.scale(
          scale: 0.70 + 0.35 * t,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: _gold,
              shape: BoxShape.circle,
              boxShadow: const [
                BoxShadow(color: _sparkGlow, blurRadius: 5),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _fruitEnergy(double w, double h) {
    final boxLeft = w * 0.58;
    final boxTop = h * 0.34;
    final boxW = w * 0.30;
    final boxH = h * 0.19;
    return Positioned(
      left: boxLeft,
      top: boxTop,
      width: boxW,
      height: boxH,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final p in _fruitParticles) _fruitParticle(boxW, boxH, p),
          _rubyGlint(boxW, boxH),
        ],
      ),
    );
  }

  Widget _fruitParticle(
    double boxW,
    double boxH,
    (double x, double y, double dx, double dy, double size, double delay) p,
  ) {
    final t = _cycle(3.2, p.$6);
    double opacity;
    if (t < 0.25) {
      opacity = 0.9 * (t / 0.25);
    } else if (t < 0.72) {
      opacity = 0.9 + (0.55 - 0.9) * ((t - 0.25) / 0.47);
    } else {
      opacity = 0.55 * (1 - (t - 0.72) / 0.28);
    }
    final dx = p.$3 * t;
    final dy = 8 + (p.$4 - 8) * t;
    final scale = 0.55 + 0.60 * t;
    return Positioned(
      left: boxW * p.$1,
      top: boxH * p.$2,
      width: p.$5,
      height: p.$5,
      child: Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(dx, dy),
          child: Transform.scale(
            scale: scale,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3A7),
                shape: BoxShape.circle,
                boxShadow: const [
                  BoxShadow(color: Color(0xFFFFD339), blurRadius: 5),
                  BoxShadow(color: Color(0xB3FFB318), blurRadius: 11),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _rubyGlint(double boxW, double boxH) {
    final t = _cycle(3.8);
    double opacity = 0;
    double scale = 0.25;
    if (t >= 0.72 && t < 0.79) {
      final u = (t - 0.72) / 0.07;
      opacity = u;
      scale = 0.25 + 0.90 * u;
    } else if (t >= 0.79 && t < 0.86) {
      final u = (t - 0.79) / 0.07;
      opacity = 1 - u;
      scale = 1.15 - 0.60 * u;
    }
    final size = 7.0;
    return Positioned(
      left: boxW * 0.70,
      top: boxH * 0.69,
      width: size,
      height: size,
      child: Opacity(
        opacity: opacity,
        child: Transform.rotate(
          angle: math.pi / 4,
          child: Transform.scale(
            scale: scale,
            child: const DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0xF2FFF6CE),
                boxShadow: [
                  BoxShadow(color: Color(0xFFFFF1A2), blurRadius: 6),
                  BoxShadow(color: Color(0xFFE43A38), blurRadius: 13),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _day100Ring(double w, double h) {
    final t = _wave(_cycle(6.5));
    final ring = w * 0.78;
    return Positioned(
      left: w * 0.50 - ring / 2,
      top: h * 0.37 - ring / 2,
      width: ring,
      height: ring,
      child: Opacity(
        opacity: 0.26 + 0.22 * t,
        child: Transform.rotate(
          angle: (-2 + 4 * t) * math.pi / 180,
          child: Transform.scale(
            scale: 0.96 + 0.065 * t,
            child: Stack(
              clipBehavior: Clip.none,
              fit: StackFit.expand,
              children: [
                const DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.fromBorderSide(
                      BorderSide(color: Color(0x5CFFE16F), width: 2),
                    ),
                    gradient: RadialGradient(
                      colors: [
                        Color(0x00FFFFFF),
                        Color(0x17FFEE98),
                        Color(0x0AFFC936),
                        Color(0x00FFFFFF),
                      ],
                      stops: [0.53, 0.59, 0.67, 0.73],
                    ),
                    boxShadow: [
                      BoxShadow(color: Color(0x3DFFDC5C), blurRadius: 15),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(ring * 0.07),
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.fromBorderSide(
                        BorderSide(color: Color(0x1CFFF4BC)),
                      ),
                    ),
                  ),
                ),
                OverflowBox(
                  maxWidth: ring * 1.10,
                  maxHeight: ring * 1.10,
                  child: SizedBox(
                    width: ring * 1.10,
                    height: ring * 1.10,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.fromBorderSide(
                          BorderSide(color: Color(0x14FFD146)),
                        ),
                      ),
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
