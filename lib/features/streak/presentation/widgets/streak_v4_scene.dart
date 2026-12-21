import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../domain/speaking_tree_stage.dart';

/// v4 Streak look per tree stage: sky colours, tree art and size.
class StreakV4Look {
  const StreakV4Look({
    required this.stageDay,
    required this.skyTop,
    required this.skyMiddle,
    required this.skySun,
    required this.treeWidth,
  });

  final int stageDay;
  final Color skyTop;
  final Color skyMiddle;
  final Color skySun;

  /// Tree width as a fraction of the screen width.
  final double treeWidth;

  String get treeAsset => '$streakV4AssetRoot/tree-day$stageDay.webp';
  bool get night => stageDay >= 60;

  /// Birds arrive once the branches are strong, until the night stages.
  bool get birds => stageDay >= 14 && stageDay < 60;
  bool get capybara => stageDay == 30;
}

const streakV4AssetRoot = 'assets/images/streak/v4';
const streakV4CapyAsset =
    'assets/images/streak/speaking_tree/capybara-day30.webp';

/// Days where a new tree appears (day 1 included).
const streakV4StageDays = <int>[1, 3, 7, 14, 30, 60, 100];

/// Stage days that get the big celebration (confetti + fanfare).
const streakV4CelebrationDays = <int>{7, 30, 100};

const _looks = <int, StreakV4Look>{
  1: StreakV4Look(
    stageDay: 1,
    skyTop: Color(0xFF8CC7FA),
    skyMiddle: Color(0xFFC2DAFA),
    skySun: Color(0xFFFFE0AF),
    treeWidth: .24,
  ),
  3: StreakV4Look(
    stageDay: 3,
    skyTop: Color(0xFF84CAFA),
    skyMiddle: Color(0xFFC6ECFF),
    skySun: Color(0xFFFFEFBC),
    treeWidth: .32,
  ),
  7: StreakV4Look(
    stageDay: 7,
    skyTop: Color(0xFF75CAFA),
    skyMiddle: Color(0xFFBBECFF),
    skySun: Color(0xFFFFF5BB),
    treeWidth: .41,
  ),
  14: StreakV4Look(
    stageDay: 14,
    skyTop: Color(0xFF7FCFF4),
    skyMiddle: Color(0xFFC3F3EC),
    skySun: Color(0xFFFFEFBB),
    treeWidth: .50,
  ),
  30: StreakV4Look(
    stageDay: 30,
    skyTop: Color(0xFFF2A1A6),
    skyMiddle: Color(0xFFFFCCC0),
    skySun: Color(0xFFFFE391),
    treeWidth: .56,
  ),
  60: StreakV4Look(
    stageDay: 60,
    skyTop: Color(0xFF494084),
    skyMiddle: Color(0xFFB689CC),
    skySun: Color(0xFFFFC998),
    treeWidth: .62,
  ),
  100: StreakV4Look(
    stageDay: 100,
    skyTop: Color(0xFF101E4D),
    skyMiddle: Color(0xFF24487A),
    skySun: Color(0xFF5785AC),
    treeWidth: .68,
  ),
};

StreakV4Look streakV4LookFor(int streakDays) =>
    _looks[speakingTreeStageFor(streakDays).milestoneDay]!;

/// The next stage after [streakDays], or null past day 100.
int? streakV4NextStageDay(int streakDays) {
  for (final d in streakV4StageDays) {
    if (d > streakDays) return d;
  }
  return null;
}

/// Layout anchors, as fractions of the scene height (from the bottom).
abstract final class StreakV4Layout {
  static const landHeight = .74;
  static const baseBottom = .205;
  static const treeBottom = .35;
  static const capyBottom = .26;
}

/// Sky, clouds, meadow and stone base. The tree is drawn by the caller so
/// it can animate on its own.
class StreakV4Backdrop extends StatelessWidget {
  const StreakV4Backdrop({
    super.key,
    required this.look,
    this.clouds,
  });

  final StreakV4Look look;

  /// 0..1 drift value; null for a still image (share card).
  final Animation<double>? clouds;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final h = c.maxHeight;
        return Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [look.skyTop, look.skyMiddle, look.skySun],
                  stops: const [0, .38, .60],
                ),
              ),
            ),
            Opacity(
              opacity: look.night ? .24 : 1,
              child: _Clouds(width: w, height: h, drift: clouds),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: h * StreakV4Layout.landHeight,
              child: ColorFiltered(
                colorFilter: _landShade(look.stageDay),
                child: Image.asset(
                  '$streakV4AssetRoot/land.webp',
                  fit: BoxFit.fill,
                ),
              ),
            ),
            Positioned(
              left: w * .04,
              width: w * .92,
              bottom: h * StreakV4Layout.baseBottom,
              child: Image.asset('$streakV4AssetRoot/base.webp'),
            ),
          ],
        );
      },
    );
  }
}

/// Day 60 dims the meadow; day 100 turns it to a blue-green night.
ColorFilter _landShade(int stageDay) {
  if (stageDay == 100) return _matrix(brightness: .56, hueDeg: 93);
  if (stageDay == 60) return _matrix(brightness: .82);
  return const ColorFilter.mode(Colors.transparent, BlendMode.dst);
}

ColorFilter _matrix({double brightness = 1, double hueDeg = 0}) {
  final a = hueDeg * math.pi / 180;
  final cosA = math.cos(a), sinA = math.sin(a);
  // Standard hue-rotate matrix (same as CSS hue-rotate), then brightness.
  final m = <double>[
    .213 + cosA * .787 - sinA * .213,
    .715 - cosA * .715 - sinA * .715,
    .072 - cosA * .072 + sinA * .928,
    .213 - cosA * .213 + sinA * .143,
    .715 + cosA * .285 + sinA * .140,
    .072 - cosA * .072 - sinA * .283,
    .213 - cosA * .213 - sinA * .787,
    .715 - cosA * .715 + sinA * .715,
    .072 + cosA * .928 + sinA * .072,
  ];
  return ColorFilter.matrix(<double>[
    m[0] * brightness, m[1] * brightness, m[2] * brightness, 0, 0, //
    m[3] * brightness, m[4] * brightness, m[5] * brightness, 0, 0,
    m[6] * brightness, m[7] * brightness, m[8] * brightness, 0, 0,
    0, 0, 0, 1, 0,
  ]);
}

class _Clouds extends StatelessWidget {
  const _Clouds({required this.width, required this.height, this.drift});

  final double width;
  final double height;
  final Animation<double>? drift;

  static const _clouds = <(double left, double top, double w, double phase)>[
    (-.12, .44, .33, 0),
    (.78, .39, .33, .5),
    (.84, .54, .22, .25),
  ];

  @override
  Widget build(BuildContext context) {
    Widget build(double t) => Stack(
          children: [
            for (final c in _clouds)
              Positioned(
                left: width * c.$1 +
                    width * c.$3 * .33 * _ease((t + c.$4) % 1.0),
                top: height * c.$2,
                width: width * c.$3,
                height: width * c.$3 * .42,
                child: const _Cloud(),
              ),
          ],
        );
    final d = drift;
    if (d == null) return IgnorePointer(child: build(0));
    return IgnorePointer(
      child: AnimatedBuilder(animation: d, builder: (_, __) => build(d.value)),
    );
  }

  /// Back-and-forth drift.
  static double _ease(double t) => (1 - math.cos(t * 2 * math.pi)) / 2;
}

class _Cloud extends StatelessWidget {
  const _Cloud();

  @override
  Widget build(BuildContext context) {
    const color = Color(0x9EFFF9EF);
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final h = c.maxHeight;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: h * .45,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(99),
                    bottom: Radius.circular(20),
                  ),
                ),
              ),
            ),
            Positioned(
              left: w * .18,
              bottom: 0,
              width: w * .42,
              height: w * .42,
              child: const DecoratedBox(
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
            ),
            Positioned(
              left: w * .51,
              bottom: 0,
              width: w * .30,
              height: w * .30,
              child: const DecoratedBox(
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
            ),
          ],
        );
      },
    );
  }
}
