import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../../core/analytics/analytics_events.dart';
import '../../../../../core/config/content_locale.dart';
import '../../../../../core/constants/app_constants.dart';
import '../../../../../core/feedback/app_haptics.dart';
import '../../../../../core/providers/app_providers.dart';
import '../../../../../core/router/app_router.dart';
import '../../../../../core/theme/app_fonts.dart';
import '../../../../../domain/entities/entities.dart';
import '../../../../referral/presentation/referral_reward_sheet.dart';
import '../../../../subscription/subscription_access.dart';
import '../../../data/foundation_path_providers.dart';
import 'path_tutorial.dart';

class PathTutorialHost extends ConsumerStatefulWidget {
  const PathTutorialHost({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  ConsumerState<PathTutorialHost> createState() => _PathTutorialHostState();
}

class _PathTutorialHostState extends ConsumerState<PathTutorialHost> {
  var _markingDone = false;
  late final StateController<bool> _shouldShow;
  late final StateController<PathTutorialStepId?> _step;

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  void initState() {
    super.initState();
    _shouldShow = ref.read(pathTutorialShouldShowProvider.notifier);
    _step = ref.read(pathTutorialStepProvider.notifier);
  }

  @override
  void dispose() {
    // `ref` throws inside dispose, and provider writes are not allowed while
    // the tree is being finalized.
    final shouldShow = _shouldShow;
    final step = _step;
    Future.microtask(() {
      shouldShow.state = false;
      step.state = null;
    });
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(referralRewardPresentingProvider, (_, __) => _scheduleSync());
    ref.listen(userProfileProvider, (_, __) => _scheduleSync());
    ref.listen(foundationV2PathProvider, (_, __) => _scheduleSync());
    ref.listen(adventureA2PathProvider, (_, __) => _scheduleSync());
    ref.listen<int>(pathTutorialReplayTickProvider, (_, __) {
      _setShow(false);
      _scheduleSync();
    });
    _scheduleSync();
    return widget.child;
  }

  var _syncScheduled = false;

  void _scheduleSync() {
    if (_syncScheduled) return;
    _syncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncScheduled = false;
      _sync();
    });
  }

  void _setShow(bool value) {
    if (!mounted) return;
    if (ref.read(pathTutorialShouldShowProvider) == value) {
      if (!value) {
        ref.read(pathTutorialStepProvider.notifier).state = null;
      }
      return;
    }
    ref.read(pathTutorialShouldShowProvider.notifier).state = value;
    if (!value) {
      ref.read(pathTutorialStepProvider.notifier).state = null;
    }
  }

  void _sync() {
    if (!mounted) return;
    switch (_decision()) {
      case PathTutorialGateDecision.hide:
        _setShow(false);
        return;
      case PathTutorialGateDecision.wait:
        return;
      case PathTutorialGateDecision.markDoneAndHide:
        unawaited(_markDone());
        _setShow(false);
        return;
      case PathTutorialGateDecision.show:
        final map = ref.read(pathTutorialMapApiProvider);
        if (map == null || !map.hasPathSpotlight) {
          _setShow(false);
          _scheduleSync();
          return;
        }
        _setShow(true);
        return;
    }
  }

  PathTutorialGateDecision _decision() {
    final prefs = _prefs;
    final foundation = ref.read(foundationV2PathProvider);
    final adventure = ref.read(adventureA2PathProvider);
    final known = foundation.hasValue ||
        foundation.hasError ||
        adventure.hasValue ||
        adventure.hasError;
    final profile = ref.read(userProfileProvider);
    final tierKnown = ref.read(subscriptionDebugOverrideProvider) != null ||
        profile.hasValue ||
        profile.hasError;
    if (!tierKnown) return PathTutorialGateDecision.wait;
    final hasCompleted =
        (foundation.valueOrNull?.progress.doneNodeIds.isNotEmpty ?? false) ||
            (adventure.valueOrNull?.progress.doneNodeIds.isNotEmpty ?? false);
    return decidePathTutorialGate(
      onboardingCompleted: isOnboardingCompleted(prefs),
      tutorialDone: prefs.getBool(AppConstants.pathTutorialDoneKey) == true,
      referralPresenting: ref.read(referralRewardPresentingProvider),
      pathProgressKnown: known,
      hasCompletedPathNode: hasCompleted,
      debugReplay:
          prefs.getBool(AppConstants.pathTutorialDebugReplayKey) == true,
    );
  }

  Future<void> _markDone() async {
    if (_markingDone) return;
    if (_prefs.getBool(AppConstants.pathTutorialDoneKey) == true) return;
    _markingDone = true;
    await persistPathTutorialFinished(_prefs);
  }
}

class PathTutorialOverlay extends ConsumerStatefulWidget {
  const PathTutorialOverlay({
    super.key,
    required this.onFinished,
  });

  final void Function({required bool completed}) onFinished;

  @override
  ConsumerState<PathTutorialOverlay> createState() =>
      _PathTutorialOverlayState();
}

class _PathTutorialOverlayState extends ConsumerState<PathTutorialOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _pulse;
  late final AnimationController _holeMove;
  var _index = 0;
  Rect? _fromHole;
  Rect? _hole;
  var _holeRadius = 24.0;
  var _loggedIndex = -1;
  List<PathTutorialStep>? _frozenSteps;

  List<PathTutorialStep> get _steps {
    if (_frozenSteps != null) return _frozenSteps!;
    final english = ContentLocaleResolver.isEnglish(
      ref.read(contentLocaleProvider),
    );
    final tier = ref.read(effectiveSubscriptionProvider).tier;
    final rules = ref.read(userProfileProvider).valueOrNull?.bananaTicket ??
        BananaTicketRules.defaults;
    final hasSkip =
        ref.read(pathTutorialMapApiProvider)?.hasTutorialSkipChapterTarget ??
            true;
    _frozenSteps = pathTutorialSteps(
      english: english,
      includeBanana: tier != SubscriptionTier.proMax,
      includeSkipChapter: hasSkip,
      bananaRules: rules,
    );
    return _frozenSteps!;
  }

  PathTutorialStep get _step => _steps[_index.clamp(0, _steps.length - 1)];

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _holeMove = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    )..addListener(() {
        if (mounted) setState(() {});
      });
    WidgetsBinding.instance.addPostFrameCallback((_) => _onStepShown());
  }

  @override
  void dispose() {
    _pulse.dispose();
    _holeMove.dispose();
    super.dispose();
  }

  Future<void> _onStepShown() async {
    if (!mounted) return;
    final steps = _steps;
    if (steps.isEmpty) return;
    _index = _index.clamp(0, steps.length - 1);
    final step = steps[_index];
    ref.read(pathTutorialStepProvider.notifier).state = step.id;
    await ref.read(pathTutorialMapApiProvider)?.revealTutorialTarget(step.id);
    if (!mounted) return;
    _measureHole(animate: _loggedIndex >= 0);
    if (_loggedIndex != _index) {
      _loggedIndex = _index;
      unawaited(_logViewed());
    }
  }

  void _measureHole({required bool animate}) {
    final next = _holeFor(_step.id);
    if (next == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _measureHole(animate: animate);
      });
      return;
    }
    if (animate && _hole != null) {
      _fromHole = _displayHole();
      _hole = next.rect;
      _holeRadius = next.radius;
      _holeMove
        ..value = 0
        ..forward();
    } else {
      _fromHole = next.rect;
      _hole = next.rect;
      _holeRadius = next.radius;
      _holeMove.value = 1;
      if (mounted) setState(() {});
    }
  }

  Rect? _overlayRect(Rect? global) {
    if (global == null) return null;
    final box = context.findRenderObject();
    if (box is RenderBox && box.hasSize && box.attached) {
      final origin = box.localToGlobal(Offset.zero);
      return global.shift(-origin);
    }
    return global;
  }

  Rect? _visible(Rect? rect) {
    final local = _overlayRect(rect);
    if (local == null) return null;
    final screen = Offset.zero & MediaQuery.sizeOf(context);
    final clipped = local.intersect(screen);
    if (clipped.isEmpty) return null;
    return clipped;
  }

  _SpotlightHole? _holeFor(PathTutorialStepId id) {
    switch (id) {
      case PathTutorialStepId.path:
        var rect = _visible(
          ref.read(pathTutorialMapApiProvider)?.spotlightGlobalRect(id),
        );
        if (rect == null) return null;
        rect = rect.inflate(8);
        final reserved = MediaQuery.paddingOf(context).bottom + 250;
        final maxBottom = MediaQuery.sizeOf(context).height - reserved;
        if (rect.bottom > maxBottom && rect.top + 80 < maxBottom) {
          rect = Rect.fromLTRB(rect.left, rect.top, rect.right, maxBottom);
        }
        return _SpotlightHole(
          rect: rect,
          radius: 24,
        );
      case PathTutorialStepId.banana:
        final rect = _overlayRect(
          ref.read(pathTutorialBananaApiProvider)?.globalRect,
        );
        if (rect == null) return null;
        final padded = rect.inflate(8);
        return _SpotlightHole(
          rect: padded,
          radius: padded.height / 2,
        );
      case PathTutorialStepId.skipChapter:
        final rect = _visible(
          ref.read(pathTutorialMapApiProvider)?.spotlightGlobalRect(id),
        );
        if (rect == null) return null;
        return _SpotlightHole(rect: rect.inflate(8), radius: 24);
      case PathTutorialStepId.firstLesson:
        final rect = _overlayRect(
          ref.read(pathTutorialMapApiProvider)?.spotlightGlobalRect(id),
        );
        if (rect == null) return null;
        return _SpotlightHole(
          rect: Rect.fromLTWH(
            rect.left - 8,
            rect.top - 8,
            rect.width + 16,
            rect.height + 56,
          ),
          radius: 24,
        );
    }
  }

  Rect? _displayHole() {
    final to = _hole;
    if (to == null) return null;
    final from = _fromHole ?? to;
    return Rect.lerp(from, to, Curves.easeOutCubic.transform(_holeMove.value));
  }

  Map<String, Object?> _baseParams() {
    final steps = _steps;
    return {
      AnalyticsParams.plan: pathTutorialPlanName(
        ref.read(effectiveSubscriptionProvider).tier,
      ),
      AnalyticsParams.step: pathTutorialAnalyticsStep(_step.id),
      AnalyticsParams.index: _index + 1,
      AnalyticsParams.total: steps.length,
    };
  }

  Future<void> _logViewed() {
    return ref.read(analyticsServiceProvider).log(
          AnalyticsEvents.pathTutorialStepViewed,
          _baseParams(),
        );
  }

  Future<void> _finish({required bool completed}) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await persistPathTutorialFinished(prefs);
    final analytics = ref.read(analyticsServiceProvider);
    if (completed) {
      await analytics.log(
        AnalyticsEvents.pathTutorialCompleted,
        {
          AnalyticsParams.plan: pathTutorialPlanName(
            ref.read(effectiveSubscriptionProvider).tier,
          ),
          AnalyticsParams.total: _steps.length,
        },
      );
    } else {
      await analytics.log(
        AnalyticsEvents.pathTutorialSkipped,
        _baseParams(),
      );
    }
    if (!mounted) return;
    ref.read(pathTutorialStepProvider.notifier).state = null;
    widget.onFinished(completed: completed);
  }

  void _next() {
    AppHaptics.light();
    if (_index >= _steps.length - 1) return;
    setState(() => _index++);
    unawaited(_onStepShown());
  }

  void _skip() {
    AppHaptics.light();
    unawaited(_finish(completed: false));
  }

  @override
  Widget build(BuildContext context) {
    final steps = _steps;
    final step = _step;
    final hole = _displayHole();
    final size = MediaQuery.sizeOf(context);
    final english = ContentLocaleResolver.isEnglish(
      ref.watch(contentLocaleProvider),
    );

    return Material(
      type: MaterialType.transparency,
      child: IgnorePointer(
        ignoring: hole == null,
        child: BackButtonListener(
        onBackButtonPressed: () async {
          _skip();
          return true;
        },
        child: SizedBox(
          width: size.width,
          height: size.height,
          child: Stack(
            children: [
              if (hole != null) ...[
                Positioned.fill(
                  child: CustomPaint(
                    painter: _SpotlightPainter(
                      hole: hole,
                      radius: _holeRadius,
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (_) {},
                  ),
                ),
              ],
              if (hole != null && !step.showNext)
                Positioned.fromRect(
                  rect: hole,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      AppHaptics.light();
                      unawaited(_finish(completed: true));
                    },
                  ),
                ),
              if (hole != null &&
                  (step.id == PathTutorialStepId.banana || !step.showNext))
                Positioned.fromRect(
                  rect: hole.inflate(8),
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _pulse,
                      builder: (context, _) {
                        final t = Curves.easeInOut.transform(_pulse.value);
                        return Transform.scale(
                          scale: 1.0 + 0.08 * t,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(_holeRadius),
                              border: Border.all(
                                color: const Color(0xFFFFD93D),
                                width: 3,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              if (hole != null)
                _CoachCard(
                  step: step,
                  index: _index,
                  total: steps.length,
                  english: english,
                  hole: hole,
                  screenSize: size,
                  onNext: step.showNext ? _next : null,
                  onSkip: _skip,
                ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}

class _SpotlightHole {
  const _SpotlightHole({required this.rect, required this.radius});

  final Rect rect;
  final double radius;
}

class _SpotlightPainter extends CustomPainter {
  _SpotlightPainter({required this.hole, required this.radius});

  final Rect? hole;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final dim = Paint()..color = const Color.fromRGBO(30, 22, 14, 0.62);
    final rect = hole;
    if (rect == null) {
      canvas.drawRect(bounds, dim);
      return;
    }
    canvas.saveLayer(bounds, Paint());
    canvas.drawRect(bounds, dim);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(radius)),
      Paint()..blendMode = BlendMode.clear,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) {
    return oldDelegate.hole != hole || oldDelegate.radius != radius;
  }
}

class _CoachCard extends StatelessWidget {
  const _CoachCard({
    required this.step,
    required this.index,
    required this.total,
    required this.english,
    required this.hole,
    required this.screenSize,
    required this.onSkip,
    this.onNext,
  });

  final PathTutorialStep step;
  final int index;
  final int total;
  final bool english;
  final Rect hole;
  final Size screenSize;
  final VoidCallback onSkip;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    const margin = 20.0;
    const tailW = 22.0;
    const gap = 18.0;
    const tailH = 16.0;
    const cardBodyEstimate = 204.0;
    final width = screenSize.width - margin * 2;
    final below = step.cardBelow;
    final topSafe = MediaQuery.paddingOf(context).top + 8;
    final cardTop = (below
            ? hole.bottom + gap
            : (hole.top - gap - tailH - cardBodyEstimate).clamp(
                topSafe,
                math.max(topSafe, hole.top - gap - tailH),
              ))
        .toDouble();
    final holeCenterX = hole.center.dx - margin;
    final tailLeft = (holeCenterX - tailW / 2).clamp(12.0, width - tailW - 12);

    return AnimatedPositioned(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      left: margin,
      top: cardTop,
      width: width,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 150),
        child: Column(
          key: ValueKey(step.id),
          mainAxisSize: MainAxisSize.min,
          children: [
            if (below)
              Padding(
                padding: EdgeInsets.only(left: tailLeft),
                child: const Align(
                  alignment: Alignment.centerLeft,
                  child: _Tail(up: true),
                ),
              ),
            Material(
              color: Colors.white,
              elevation: 0,
              borderRadius: BorderRadius.circular(20),
              shadowColor: const Color.fromRGBO(0, 0, 0, 0.18),
              child: Container(
                width: width,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(
                      color: Color.fromRGBO(0, 0, 0, 0.18),
                      blurRadius: 30,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipOval(
                          child: Image.asset(
                            PathTutorialAssets.teacherAvatar,
                            width: 52,
                            height: 52,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                step.title,
                                style: TextStyle(
                                  fontFamily: AppFonts.thai,
                                  fontSize: 17,
                                  height: 1.25,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF2E2E2E),
                                ),
                              ),
                              if (step.body != null) ...[
                                const SizedBox(height: 6),
                                Text(
                                  step.body!,
                                  style: TextStyle(
                                    fontFamily: AppFonts.thai,
                                    fontSize: 14,
                                    height: 1.4,
                                    fontWeight: FontWeight.w400,
                                    color: const Color(0xFF4A4A4A),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _Dots(index: index, total: total),
                        const SizedBox(width: 8),
                        Text(
                          '${index + 1}/$total',
                          style: TextStyle(
                            fontFamily: AppFonts.thai,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF8A8A8A),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        GestureDetector(
                          onTap: onSkip,
                          child: Text(
                            english ? 'Skip' : 'ข้าม',
                            style: TextStyle(
                              fontFamily: AppFonts.thai,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF8A8A8A),
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (onNext != null)
                          SizedBox(
                            height: 40,
                            child: FilledButton(
                              onPressed: onNext,
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFFFFD93D),
                                foregroundColor: const Color(0xFF1A1A1A),
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 22,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                textStyle: TextStyle(
                                  fontFamily: AppFonts.thai,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              child: Text(english ? 'Next' : 'ต่อไป'),
                            ),
                          )
                        else
                          Text(
                            step.hint,
                            style: TextStyle(
                              fontFamily: AppFonts.thai,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF5D4037),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (!below)
              Padding(
                padding: EdgeInsets.only(left: tailLeft),
                child: const Align(
                  alignment: Alignment.centerLeft,
                  child: _Tail(up: false),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Tail extends StatelessWidget {
  const _Tail({required this.up});

  final bool up;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(22, 16),
      painter: _TailPainter(up: up),
    );
  }
}

class _TailPainter extends CustomPainter {
  _TailPainter({required this.up});

  final bool up;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    if (up) {
      path
        ..moveTo(0, size.height)
        ..lineTo(size.width / 2, 0)
        ..lineTo(size.width, size.height);
    } else {
      path
        ..moveTo(0, 0)
        ..lineTo(size.width / 2, size.height)
        ..lineTo(size.width, 0);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _TailPainter oldDelegate) =>
      oldDelegate.up != up;
}

class _Dots extends StatelessWidget {
  const _Dots({required this.index, required this.total});

  final int index;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < total; i++) ...[
          if (i > 0) const SizedBox(width: 5),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: i == index ? 18 : 6,
            height: 6,
            decoration: BoxDecoration(
              color: i == index
                  ? const Color(0xFFFFD93D)
                  : const Color(0xFFE9E9E7),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ],
      ],
    );
  }
}
