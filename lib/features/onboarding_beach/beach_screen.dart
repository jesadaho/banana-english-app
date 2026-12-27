import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/analytics/analytics_events.dart';
import '../../core/constants/app_constants.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/mic_session_flow.dart';
import '../../core/services/mini_game_mic.dart';
import '../chat_room/domain/chat_character_state.dart';
import '../chat_room/domain/intro_script.dart';
import '../chat_room/presentation/widgets/savior_buttons.dart';
import '../chat_room/providers/chat_room_provider.dart';
import '../conversation_films/film_chat.dart';
import '../conversation_opening/conversation_opening.dart';
import '../onboarding_v2/data/onboarding_v2_actions.dart';
import '../onboarding_v2/domain/onboarding_v2_state.dart';
import '../onboarding_v2/domain/onboarding_version.dart';
import '../onboarding_v2/presentation/ov2_flow_screens.dart';
import '../onboarding_v2/presentation/widgets/ov2_widgets.dart';
import 'beach_sound.dart';
import 'beach_coconut.dart';
import 'beach_stage.dart';
import 'beach_widgets.dart';
import 'hello_check.dart';

/// Where the screen begins: on the sand, or back on the deck after the test.
enum BeachStart {
  beach,

  /// Only a hello and a high-five, then the test.
  five,

  /// The same hello, then the first words without a test.
  hello,

  /// The test is over: its result.
  result,

  /// The test was left with too little answered.
  basics,
}

/// The beach and the level test's room show the same picture, so nothing
/// moves between them.
Page<void> beachPage(GoRouterState state, Widget child) =>
    NoTransitionPage<void>(key: state.pageKey, child: child);

/// From the questions to the beach: the yellow the scene opens out of spreads
/// from the button just pressed, so the page is not swapped at a stroke.
Page<void> beachEntrancePage(GoRouterState state, Widget child) =>
    CustomTransitionPage<void>(
      key: state.pageKey,
      transitionDuration: const Duration(milliseconds: 420),
      child: child,
      transitionsBuilder: (context, animation, _, child) =>
          MediaQuery.disableAnimationsOf(context)
              ? FadeTransition(opacity: animation, child: child)
              : AnimatedBuilder(
                  animation: animation,
                  builder: (_, child) => ClipPath(
                    clipper: _Spread(
                        Curves.easeInOutCubic.transform(animation.value)),
                    child: child,
                  ),
                  child: child,
                ),
    );

class _Spread extends CustomClipper<Path> {
  const _Spread(this.open);
  final double open;

  @override
  Path getClip(Size size) {
    if (open >= 1) return Path()..addRect(Offset.zero & size);
    final from = Offset(size.width / 2, size.height * .88);
    return Path()
      ..addOval(Rect.fromCircle(
          center: from, radius: open * (from.distance + size.width * .1)));
  }

  @override
  bool shouldReclip(_Spread old) => old.open != open;
}

/// The onboarding after its questions (v3): Teacher Bee waits on the beach,
/// offers a level test on the deck, and the boat sails to the first lesson.
/// The approved demo is the art repo's scenes/beach.
class BeachScreen extends ConsumerStatefulWidget {
  const BeachScreen({super.key, this.start = BeachStart.beach});

  final BeachStart start;

  static const room =
      '/chat/scenario/${OnboardingV2Routes.placementScenarioId}';

  @override
  ConsumerState<BeachScreen> createState() => _BeachScreenState();
}

/// Thrown by a wait whose scene was skipped or left.
class _Gone implements Exception {
  const _Gone();
}

enum _Panel { none, go, ask, five, coco, mic, level, notify, time, ready }

class _BeachScreenState extends ConsumerState<BeachScreen>
    with WidgetsBindingObserver {
  static const _slots = [
    ('morning', 'ช่วงเช้า', '08:00'),
    ('noon', 'ช่วงเที่ยง', '12:00'),
    ('evening', 'ช่วงค่ำ', '20:00'),
  ];

  /// What the recorded lines say; the marks are [BeachBubble]'s.
  static const _lines = {
    'catch': '#Catch!#',
    'name': 'ผม*ครูพี่บี*ครับ\nจะพาคุณไปฝึกพูดภาษาอังกฤษ',
    'boat': 'เรือใกล้ออกแล้ว\nไปด้วยกันไหมครับ?',
    'go': "Let's go!",
    'ask': 'ก่อนออกเดินทาง\nให้ผมช่วย*วัดระดับ*\nภาษาอังกฤษให้ไหมครับ?',
    'ok': 'ได้เลยครับ!\nขอไฮไฟฟ์หน่อยครับ',
    'chat': 'เดี๋ยวลองมาคุยกัน\nสักเล็กน้อยนะครับ',
    'calm': 'ไม่ต้องกลัวพูดผิดนะครับ\nคุยกับผมสบาย ๆ\nเหมือนเพื่อนกัน',
    'hello': 'พูดตามผมนะ...\n#Hello!#',
    'great': 'เยี่ยมมากครับ!\nคำแรกสำเร็จแล้ว',
    'real':
        'อยากพูดภาษาอังกฤษได้\nต้องฝึก*พูดจริง*\nเหมือนที่เราเพิ่งคุยกัน\nเมื่อกี้เลยครับ',
    'note': 'ฝึกวันละนิดก็*เก่งขึ้นได้*ครับ\nให้ผมช่วยเตือนไหมครับ?',
    'when': 'ให้ผมเตือนช่วงไหนดีครับ?',
    'deal': 'ได้เลยครับ\nเดี๋ยวผมทักไปหานะครับ',
    'ready': 'พร้อมออกเดินทาง\nไปด้วยกันหรือยังครับ?',
    'sail': 'พร้อมแล้ว\nออกเดินทางกันเลย!',
  };

  final _stage = BeachStage.instance;
  final _coco = BeachCoco.instance;
  final _sound = BeachSound();

  /// Bumped when the scene moves on: what still waits then gives up.
  int _run = 0;
  Completer<Object>? _tapped;

  _Panel _panel = _Panel.none;
  String? _bubble;
  bool _skippable = false;
  String _slot = 'evening';
  Future<void>? _session;

  MicSessionFlow? _mic;
  ChatCharacterState _micState = ChatCharacterState.idle;
  String? _micTip;

  /// The chat's sheet, going down after the test.
  late bool _sheet =
      widget.start == BeachStart.result || widget.start == BeachStart.basics;

  bool get _preview => ref.read(onboardingV2Provider).preview;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.start == BeachStart.beach) {
      _stage.start();
    } else if (widget.start == BeachStart.five ||
        widget.start == BeachStart.hello) {
      _stage
        ..greetScene()
        ..covered = true;
      _coco.go(CocoPhase.none);
    } else if (widget.start == BeachStart.result) {
      // On the sand, where the test was.
      if (!_stage.chat || _stage.onDeck) _stage.chatScene();
    } else if (!_stage.onDeck) {
      _stage
        ..start()
        ..deck();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _stage.still = MediaQuery.disableAnimationsOf(context);
      for (final band in Ov2PlacementResultScreen.levelMeans.keys) {
        if (Ov2Assets.levelBadge(band) case final badge?) {
          unawaited(
              precacheImage(AssetImage(badge), context, onError: (_, __) {}));
        }
      }
      // The greeting brings its sound in once the page has changed.
      if (widget.start != BeachStart.five && widget.start != BeachStart.hello) {
        _sound.start();
      }
      switch (widget.start) {
        case BeachStart.beach:
          _go(_stage.still ? _deck : _beach);
        case BeachStart.five || BeachStart.hello:
          _go(_five);
        case BeachStart.result:
          _go(_afterTest(_result));
        case BeachStart.basics:
          _go(_afterTest(_basics));
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      _sound.setActive(state == AppLifecycleState.resumed);

  @override
  void dispose() {
    _run++;
    WidgetsBinding.instance.removeObserver(this);
    _sound.dispose();
    super.dispose();
  }

  // ─── Telling the story ────────────────────────────────────────────────

  void _step(String name) =>
      unawaited(OnboardingV2Actions.logStep(ref, 'beach_$name'));

  /// Starts [scene]; the one before it stops where it is.
  void _go(Future<void> Function(int run) scene) {
    final run = ++_run;
    unawaited(() async {
      try {
        await scene(run);
      } on _Gone {
        // Skipped or left.
      }
    }());
  }

  void _check(int run) {
    if (!mounted || run != _run) throw const _Gone();
  }

  Future<void> _wait(double seconds, int run) async {
    await Future<void>.delayed(
        Duration(milliseconds: (seconds * 1000).round()));
    _check(run);
  }

  Future<void> _say(String line, int run, {String? text}) async {
    _check(run);
    setState(() => _bubble = text ?? _lines[line]);
    await _wait(_sound.say(line) + .15, run);
  }

  /// Says it while the learner may already tap.
  void _saying(String line, int run, {String? text, String? thenPose}) {
    unawaited(() async {
      try {
        await _say(line, run, text: text);
        if (thenPose != null && _tapped?.isCompleted == false) {
          _stage.pose(thenPose);
        }
      } on _Gone {
        // It has moved on.
      }
    }());
  }

  /// Shows [panel] and waits for one of its buttons.
  Future<Object> _ask(_Panel panel, int run) async {
    _check(run);
    final tapped = _tapped = Completer<Object>();
    setState(() => _panel = panel);
    final answer = await tapped.future;
    _check(run);
    setState(() => _panel = _Panel.none);
    return answer;
  }

  void _answer(Object value) {
    if (_tapped?.isCompleted ?? true) return;
    if (_panel != _Panel.coco) _sound.fx('pop');
    _tapped!.complete(value);
  }

  void _quiet() {
    _sound.hush();
    setState(() => _bubble = null);
  }

  Future<void> _iris(double to, int run) async {
    _stage.iris(to);
    if (to > 0) _sound.fx('whoosh');
    await _wait(_stage.still ? .05 : .55, run);
  }

  /// Behind the closed wipe: the page has finished coming in, and the scene's
  /// first, heaviest drawings are done, so the wipe opens without a hitch.
  Future<void> _settle(int run) async {
    final frames = SchedulerBinding.instance;
    final coming = ModalRoute.of(context)?.animation;
    Duration? first, last;
    for (var smooth = 0; smooth < 5;) {
      await frames.endOfFrame;
      _check(run);
      if (coming != null && !coming.isCompleted) continue;
      final now = frames.currentSystemFrameTimeStamp;
      if (first == null) {
        first = now;
        _stage.covered = false;
        _sound.start();
      }
      if (now - first > const Duration(milliseconds: 1200)) return;
      final even =
          last != null && now - last < const Duration(milliseconds: 40);
      smooth = even ? smooth + 1 : 0;
      last = now;
    }
  }

  void _hop(int times, double height) {
    _stage.hop(times, height);
    _sound.fx('hop');
  }

  void _horn() {
    _stage.toot();
    _sound.fx('horn');
  }

  // ─── 1. The beach ─────────────────────────────────────────────────────

  Future<void> _beach(int run) async {
    _step('intro');
    setState(() => _skippable = true);
    final name = ref
        .read(onboardingV2Provider)
        .displayName
        .replaceAll(RegExp('[*#]'), '');
    // Thai runs on; other letters need the space.
    final gap = name.startsWith(RegExp('[ก-๙]')) ? '' : ' ';
    await _wait(.75, run);
    _stage.pose('shock');
    _hop(1, 70);
    _stage.gullOff();
    _sound.fx('gull');
    await _say('here', run,
        text: 'อ้าว! มาแล้วเหรอครับ!'
            '${name.isEmpty ? '' : '\n*คุณ$gap$name*'}');
    _stage.pose('yay');
    await _wait(.45, run);
    _stage
      ..pose('both')
      ..stepUp();
    _hop(2, 90);
    await _wait(.9, run);
    _sound.fx('land');
    _stage.pose('wave');
    await _say('name', run);
    setState(() => _bubble = null);
    // The sea in his glasses.
    _stage
      ..lookCool()
      ..pose('cool');
    _sound
      ..fx('whoosh')
      ..duck(true);
    await _wait(.42, run);
    _sound.fx('ting');
    await _wait(1.45, run);
    _stage.lookCoolEnd();
    _sound.duck(false);
    _horn();
    _stage.pose('shock');
    _hop(1, 40);
    await _wait(.55, run);
    _stage.pose('look', '');
    await _wait(.6, run);
    _stage.pose('boat', '');
    _saying('boat', run, thenPose: 'ask');
    await _ask(_Panel.go, run);
    _stage.pose('yay');
    _hop(2, 110);
    await _say('go', run);
    _go(_deck);
  }

  void _skip() {
    _step('intro_skipped');
    _sound.fx('pop');
    _go(_deck);
  }

  // ─── 2. On deck, still at the pier: which way? ────────────────────────

  Future<void> _deck(int run) async {
    _sound
      ..hush()
      ..duck(false);
    setState(() {
      _bubble = null;
      _panel = _Panel.none;
      _skippable = false;
    });
    await _iris(1, run);
    _stage
      ..deck()
      ..pose('wave');
    await _iris(0, run);
    await _wait(.15, run);
    _step('path');
    _stage.pose('talk');
    _saying('ask', run, thenPose: 'ask');
    final test = await _ask(_Panel.ask, run) == true;
    _step(test ? 'path_placement' : 'path_basics');
    if (test) _prepareTest();
    _stage.pose('thumb', '');
    await _say('ok', run);
    _stage
      ..pose('five', 'yay')
      ..offerFive(true);
    await _wait(.35, run);
    await _ask(_Panel.five, run);
    _stage
      ..offerFive(false)
      ..slap()
      ..pose('yay');
    _sound.fx('slap');
    _hop(2, 80);
    await _wait(1, run);
    setState(() => _bubble = null);
    _stage.pose('talk');
    await _say('chat', run);
    _stage.pose('both');
    await _say('calm', run);
    await _wait(.2, run);
    if (!test) return _basics(run);
    // The room opens on the first question, not on a loading page.
    await _session?.timeout(const Duration(seconds: 20), onTimeout: () {});
    _check(run);
    _openTest();
  }

  Future<void> _five(int run) async {
    final test = widget.start == BeachStart.five;
    _step(test ? 'five' : 'five_basics');
    if (test) {
      _prepareTest();
    } else {
      unawaited(ref.read(introTurn1AudioCacheProvider).loadAssetBytes());
    }
    final name = ref
        .read(onboardingV2Provider)
        .displayName
        .replaceAll(RegExp('[*#]'), '');
    final gap = name.startsWith(RegExp('[ก-๙]')) ? '' : ' ';
    await _settle(run);
    await _iris(0, run);
    _stage.pose('shock');
    _hop(1, 70);
    _stage.gullOff();
    _sound.fx('gull');
    _saying('here', run,
        text: 'อ้าว! มาแล้วเหรอครับ!'
            '${name.isEmpty ? '' : '\n*คุณ$gap$name*'}');
    await _wait(.8, run);
    _stage
      ..pose('yay')
      ..comeCloser();
    _hop(2, 90);
    await _wait(.95, run);
    // One drops from the palm into his hand...
    _stage.pose('both', 'yay');
    _coco.go(CocoPhase.drop);
    await _wait(BeachCoco.dropTime, run);
    _coco.go(CocoPhase.hold);
    _sound.fx('land');
    await _wait(.3, run);
    // ...and he throws it over.
    _stage.pose('five', 'yay');
    await _wait(.1, run);
    _coco.go(CocoPhase.fly);
    _sound.fx('throw');
    _saying('catch', run);
    await _wait(BeachCoco.flyTime, run);
    _coco.go(CocoPhase.wait);
    _stage.pose('yay');
    await _ask(_Panel.coco, run);
    _coco.go(CocoPhase.burst);
    _sound.fx('crack');
    _quiet();
    await _wait(.5, run);
    if (!test) return _openHello();
    await _session?.timeout(const Duration(seconds: 20), onTimeout: () {});
    _check(run);
    _openTest();
  }

  /// The test's first question gets ready while Teacher Bee talks.
  void _prepareTest() {
    final name = ref.read(onboardingV2Provider).displayName;
    _session = ref
        .read(conversationPrefetchProvider)
        .start(
          OnboardingV2Routes.placementScenarioId,
          () => ref.read(sessionRepositoryProvider).startInteractiveScenario(
                OnboardingV2Routes.placementScenarioId,
                entrySource: OnboardingV2Routes.placementEntrySource(
                  fromDebug: _preview,
                  fromGrowth: false,
                  fromOnboarding: true,
                ),
                learnerName: name,
              ),
        )
        // The room asks again itself, and says what went wrong.
        .then<void>((_) {}, onError: (Object _) {});
  }

  void _openTest() {
    _quiet();
    _stage.setChat(true);
    if (_coco.phase != CocoPhase.burst) _sound.fx('whoosh');
    unawaited(ref.read(analyticsServiceProvider).log(
      AnalyticsEvents.placementTestStarted,
      {AnalyticsParams.source: _preview ? 'debug' : OnboardingVersion.v3.key},
    ));
    final t = DateTime.now().millisecondsSinceEpoch;
    context.go('${BeachScreen.room}'
        '?from=${_preview ? 'debug' : 'onboarding-v2'}&room=beach&t=$t');
  }

  /// The first words: Hello, and a name.
  void _openHello() {
    _stage.setChat(true);
    ref.read(pendingIntroReportProvider.notifier).state = null;
    ref.invalidate(chatRoomProvider(IntroScript.topicId));
    context.go(OnboardingV2Routes.helloNow());
  }

  // ─── 3a. After the test ───────────────────────────────────────────────

  Future<void> Function(int) _afterTest(Future<void> Function(int) then) =>
      (run) async {
        _stage
          ..setChat(false)
          ..aside(false)
          ..pose('idle');
        await _wait(.05, run);
        setState(() => _sheet = false);
        await _wait(.6, run);
        await then(run);
      };

  Future<void> _result(int run) async {
    _step('result');
    final payload = ref.read(onboardingV2Provider).placementPayload;
    final band = '${payload?['publicResult'] ?? ''}'.trim();
    if (!_preview) {
      ref.invalidate(userProfileProvider);
      unawaited(Ov2PlacementResultScreen.syncStart(ref, payload));
    }
    _stage.pose('both', 'yay');
    if (band.isEmpty) {
      setState(() =>
          _bubble = 'รอบนี้ยังสรุประดับไม่ได้ครับ\nเริ่มจากพื้นฐานไปด้วยกันนะ');
    } else {
      _sound.fx('win');
      _saying('result', run, text: 'ได้แล้วครับ!\nนี่คือ*ระดับของคุณ*ครับ');
    }
    await _ask(_Panel.level, run);
    _quiet();
    _sound.stopLoops();
    if (!mounted) return;
    // The reminder's page, as after any first talk with Teacher Bee.
    context.go(_preview || Ov2NotifyScreen.askAfterPlacement(ref)
        ? '${OnboardingV2Routes.notify}?from=placement'
        : OnboardingV2Routes.ready);
  }

  // ─── 3b. The very first word ──────────────────────────────────────────

  Future<void> _basics(int run) async {
    _step('hello');
    if (!_preview) {
      unawaited(Ov2PlacementResultScreen.syncStart(ref, null));
    }
    warmUpMiniGameMic(ref);
    _stage.pose('talk');
    await _say('hello', run);
    _stage.pose('wait');
    setState(() {
      _micState = ChatCharacterState.idle;
      _micTip = null;
    });
    final spoke = await _ask(_Panel.mic, run) == true;
    _sound.start();
    _step(spoke ? 'hello_said' : 'hello_missed');
    if (spoke) {
      _sound.fx('ok');
      _stage.pose('yay');
      _hop(2, 90);
      await _say('great', run);
    }
    await _leave(run);
  }

  int _misses = 0;

  bool get _hearing => _panel == _Panel.mic && !(_tapped?.isCompleted ?? true);

  Future<void> _micDown() async {
    if (!_hearing || _micState != ChatCharacterState.idle) return;
    _sound
      ..hush()
      ..stopLoops();
    setState(() {
      _micState = ChatCharacterState.preparingMic;
      _micTip = null;
    });
    final flow = _mic ??= miniGameMicFlow(ref);
    try {
      final ok = await flow.begin(onPhaseChanged: (phase) {
        if (!mounted) return;
        final on = phase == MicSessionPhase.listening;
        if (on) _stage.pose('listen');
        setState(() => _micState = switch (phase) {
              MicSessionPhase.listening => ChatCharacterState.listening,
              MicSessionPhase.preparing => ChatCharacterState.preparingMic,
              MicSessionPhase.idle => ChatCharacterState.idle,
            });
      });
      if (!mounted) return;
      if (!ok) return _missed('เปิดสิทธิ์ไมโครโฟนก่อนนะครับ');
      if (flow.consumeReleasePending()) await _micUp();
    } catch (_) {
      _missed('ไมค์ยังไม่พร้อม ลองอีกครั้งนะครับ');
    }
  }

  Future<void> _micUp() async {
    if (_micState == ChatCharacterState.preparingMic) {
      _mic?.noteReleaseWhilePreparing();
      return;
    }
    if (_micState != ChatCharacterState.listening) return;
    _stage.pose('wait');
    setState(() => _micState = ChatCharacterState.thinking);
    var heard = '';
    try {
      heard = await ref.read(groqSttServiceProvider).stopAndTranscribe(
            expectedWords: const ['Hello'],
            likelyPhrase: 'Hello!',
          );
    } catch (_) {
      // The same as hearing nothing.
    }
    if (!mounted || !_hearing) return;
    if (saidHello(heard)) {
      _tapped!.complete(true);
    } else {
      _missed(heard.trim().isEmpty
          ? 'ไม่ได้ยินเสียงเลยครับ ลองอีกครั้งนะ'
          : 'เกือบแล้วครับ ลองพูดว่า Hello! อีกครั้ง');
    }
  }

  /// Nobody gets stuck on the first word.
  void _missed(String tip) {
    if (!mounted || !_hearing) return;
    _stage.pose('wait');
    if (++_misses >= 2) {
      _tapped!.complete(false);
      return;
    }
    setState(() {
      _micState = ChatCharacterState.idle;
      _micTip = tip;
    });
  }

  // ─── 4. May I remind you? Then off we go ──────────────────────────────

  Future<void> _leave(int run) async {
    setState(() => _bubble = null);
    _stage.pose('cool');
    await _wait(.3, run);
    _sound.fx('ting');
    await _say('real', run);
    await _notify(run);
    _step('ready');
    _stage.pose('ask');
    _saying('ready', run);
    await _ask(_Panel.ready, run);
    _quiet();
    // Saving takes as long as the boat needs to get away.
    final saved = Ov2ReadyScreen.finish(ref, () => mounted);
    if (!_stage.still) await _sail(run);
    await _iris(1, run);
    final open = await saved;
    _check(run);
    _sound
      ..stopLoops()
      ..fx('win');
    open?.call(context);
  }

  Future<void> _notify(int run) async {
    String? token;
    var granted = false;
    if (!_preview) {
      try {
        final now = await ref
            .read(notificationServiceProvider)
            .checkPermission()
            .timeout(const Duration(seconds: 3));
        granted = now.isGranted;
        token = now.fcmToken;
      } catch (_) {}
      _check(run);
    }
    if (!granted) {
      _step('notify');
      Ov2NotifyScreen.markAsked(ref);
      _stage.pose('both');
      _sound.fx('ting');
      _saying('note', run, thenPose: 'ask');
      final yes = await _ask(_Panel.notify, run) == true;
      _quiet();
      if (!yes) {
        _step('notify_later');
        return;
      }
      final result = await Ov2NotifyScreen.request(ref);
      _check(run);
      _step(result.isGranted ? 'notify_granted' : 'notify_denied');
      if (!result.isGranted) return;
      token = result.fcmToken;
      // The token now, in case the app is closed before the time is picked.
      unawaited(Ov2NotifyScreen.sync(ref, token, slot: null));
    }
    _stage.pose('talk');
    _saying('when', run);
    await _ask(_Panel.time, run);
    await ref
        .read(sharedPreferencesProvider)
        .setString(AppConstants.reminderSlotKey, _slot);
    _check(run);
    unawaited(Ov2NotifyScreen.sync(ref, token, slot: _slot));
    _step('notify_time_$_slot');
    _stage.pose('thumb');
    await _say('deal', run);
  }

  Future<void> _sail(int run) async {
    _stage
      ..pose('up', '')
      ..dropHat();
    _sound.fx('gull');
    await _wait(1.25, run);
    _sound.fx('land');
    _stage
      ..pose('shock')
      ..catchHat();
    await _wait(.55, run);
    _horn();
    _stage.pose('sail', 'yay');
    _hop(1, 70);
    _stage.sail();
    await _say('sail', run);
    await _wait(1, run);
    setState(() => _bubble = null);
    await _iris(1, run);
    _stage.atSea();
    await _iris(0, run);
    _horn();
    await _wait(2.4, run);
  }

  // ─── On the screen ────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFF8AD2F8),
        body: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark,
          child: BeachFrame(builder: _scene),
        ),
      ),
    );
  }

  Widget _scene(BuildContext context) {
    final media = MediaQuery.of(context);
    final size = media.size;
    // On a tablet the words do not grow with the picture.
    final unit = (size.width / 100).clamp(3.2, 5.4);
    final top = media.viewPadding.top + 8;
    final fit = BeachFit(size, 0);
    return Stack(
      fit: StackFit.expand,
      children: [
        BeachView(onFrame: (dt) {
          _sound.step(dt);
          _stage.mouth = _sound.mouth;
        }),
        if (widget.start != BeachStart.beach)
          AnimatedPositioned(
            duration: _stage.still
                ? Duration.zero
                : const Duration(milliseconds: 480),
            curve: Curves.easeInCubic,
            top: _sheet ? FilmChat.sheetTop(media) : size.height + 30,
            left: 0,
            right: 0,
            height: size.height,
            child: const DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0xFFFFFBF5),
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
            ),
          ),
        if (_panel == _Panel.coco)
          Positioned.fromRect(
            rect: fit.toScreen(Rect.fromCircle(
                center: BeachCoco.spot, radius: BeachCoco.radius * 1.15)),
            child: BeachFiveTarget(
              label: 'แตะรับเลย!',
              onTap: () {
                HapticFeedback.mediumImpact();
                _answer(true);
              },
            ),
          ),
        if (_panel == _Panel.five)
          Positioned.fromRect(
            rect: fit.toScreen(const Rect.fromLTWH(529, 767, 490, 497)),
            child: BeachFiveTarget(onTap: () {
              HapticFeedback.mediumImpact();
              _answer(true);
            }),
          ),
        if (_bubble case final text?)
          Positioned(
            top: top + (_skippable ? 48 : 14),
            left: 12,
            right: 12,
            child: IgnorePointer(
              child: Center(child: BeachBubble(text: text, unit: unit)),
            ),
          ),
        if (_skippable)
          Positioned(
            top: top,
            right: 14,
            child: BeachPill(label: 'ข้าม', onPressed: _skip),
          ),
        if (_panel != _Panel.none && _panel != _Panel.five)
          Positioned(
            left: 20,
            right: 20,
            bottom: media.viewPadding.bottom + 18,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: BeachPanel(key: ValueKey(_panel), child: _panelBody()),
              ),
            ),
          ),
      ],
    );
  }

  Widget _panelBody() => switch (_panel) {
        _Panel.go =>
          BeachButton(label: 'ไปด้วยกัน!', onPressed: () => _answer(true)),
        _Panel.ask => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BeachButton(
                  label: 'วัดระดับของฉัน', onPressed: () => _answer(true)),
              const SizedBox(height: 10),
              BeachButton(
                  label: 'เริ่มจากพื้นฐานเลย',
                  white: true,
                  onPressed: () => _answer(false)),
            ],
          ),
        _Panel.mic => _micPanel(),
        _Panel.level => _levelPanel(),
        _Panel.notify => _notifyPanel(),
        _Panel.time => _timePanel(),
        _Panel.ready =>
          BeachButton(label: 'ฉันพร้อมแล้ว →', onPressed: () => _answer(true)),
        _Panel.five || _Panel.coco || _Panel.none => const SizedBox.shrink(),
      };

  Widget _micPanel() {
    final tip = switch (_micState) {
      ChatCharacterState.listening ||
      ChatCharacterState.preparingMic =>
        'ปล่อยเมื่อพูดจบ',
      ChatCharacterState.thinking => 'กำลังฟังคำตอบ...',
      _ => _micTip ?? 'กดค้างไว้ แล้วพูด Hello!',
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          decoration: const ShapeDecoration(
              color: Colors.white, shape: StadiumBorder()),
          child: Text(tip,
              textAlign: TextAlign.center, style: beachText(15, height: 1.3)),
        ),
        const SizedBox(height: 14),
        MicButton(
          state: _micState,
          size: 84,
          color: Ov2Colors.yellow,
          iconColor: beachInk,
          onLongPressStart: () => unawaited(_micDown()),
          onLongPressEnd: () => unawaited(_micUp()),
        ),
        const SizedBox(height: 10),
      ],
    );
  }

  Widget _levelPanel() {
    final payload = ref.watch(onboardingV2Provider).placementPayload;
    final band = '${payload?['publicResult'] ?? ''}'.trim();
    final early = payload?['answeredEarly'];
    final badge = Ov2Assets.levelBadge(band);
    final notice = '${payload?['fallbackNoticeTh'] ?? ''}'.trim();
    return BeachCard(children: [
      if (badge != null) ...[
        Image.asset(badge, height: 88, semanticLabel: band),
        const SizedBox(height: 8),
      ],
      if (early != null && band.isNotEmpty)
        Center(
          child: Container(
            margin: const EdgeInsets.only(bottom: 4),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: const ShapeDecoration(
                color: Ov2Colors.pickedFill, shape: StadiumBorder()),
            child: Text('ระดับเบื้องต้น', style: beachText(13)),
          ),
        ),
      if (band.isNotEmpty)
        Text(band,
            textAlign: TextAlign.center,
            style: beachText(26, weight: FontWeight.w600, height: 1.25)),
      Text(
        band.isEmpty
            ? 'ไว้ค่อยกลับมาวัดกันใหม่ได้ครับ'
            : early != null
                ? 'สรุปจาก $early ข้อที่ตอบ\nวัดใหม่ให้แม่นขึ้นภายหลังได้'
                : notice.isNotEmpty
                    ? notice
                    : Ov2PlacementResultScreen.levelMeans[band] ?? '',
        textAlign: TextAlign.center,
        style: beachText(15, color: const Color(0xFF5D5D5D), height: 1.45),
      ),
      const SizedBox(height: 16),
      BeachButton(label: 'ไปต่อ', onPressed: () => _answer(true)),
    ]);
  }

  Widget _notifyPanel() => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xF2FFFFFF),
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 18,
                      offset: Offset(0, 6)),
                ],
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(11),
                    child: Image.asset('assets/images/app_icon.png',
                        width: 46, height: 46),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Expanded(
                            child: Text('ครูพี่บี',
                                style: beachText(15,
                                    weight: FontWeight.w600, height: 1.3)),
                          ),
                          Text('ตอนนี้',
                              style: beachText(12,
                                  color: const Color(0xFF6B6B6B), height: 1.3)),
                        ]),
                        Text('เรือเทียบท่าแล้วครับ\nมาฝึกพูดกันสัก 5 นาทีไหม?',
                            style: beachText(14, height: 1.4)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          BeachButton(
              label: 'ให้ครูพี่บีเตือน', onPressed: () => _answer(true)),
          const SizedBox(height: 8),
          Center(
            child:
                BeachPill(label: 'ไว้ทีหลัง', onPressed: () => _answer(false)),
          ),
        ],
      );

  Widget _timePanel() => BeachCard(children: [
        Row(children: [
          for (final (i, slot) in _slots.indexed) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: Semantics(
                button: true,
                selected: _slot == slot.$1,
                child: GestureDetector(
                  onTap: () {
                    _sound.fx('pop');
                    setState(() => _slot = slot.$1);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: _slot == slot.$1
                          ? Ov2Colors.pickedFill
                          : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        width: 2,
                        color: _slot == slot.$1
                            ? const Color(0xFFE5B800)
                            : const Color(0xFFE4E1DA),
                      ),
                    ),
                    child: Column(children: [
                      Text(slot.$2, style: beachText(15, height: 1.3)),
                      Text(slot.$3,
                          style: beachText(13,
                              color: const Color(0xFF5D5D5D), height: 1.3)),
                    ]),
                  ),
                ),
              ),
            ),
          ],
        ]),
        const SizedBox(height: 12),
        Text('เปลี่ยนได้ทุกเมื่อในตั้งค่า',
            textAlign: TextAlign.center,
            style: beachText(14, color: const Color(0xFF5D5D5D))),
        const SizedBox(height: 12),
        BeachButton(label: 'ตกลง', onPressed: () => _answer(true)),
      ]);
}
