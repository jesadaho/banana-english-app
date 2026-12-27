import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/analytics/analytics_events.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/theme/app_fonts.dart';
import '../../english_level_survey/domain/english_level_landing.dart';
import '../../journey/presentation/widgets/placement_rank_chip.dart';
import '../../landing/presentation/widgets/ai_policy_dialog.dart';
import '../../landing/presentation/widgets/welcome_sign_in.dart';
import '../../chat_room/domain/intro_script.dart';
import '../../chat_room/providers/chat_room_provider.dart';
import '../../conversation_opening/conversation_opening.dart';
import '../../onboarding_beach/beach_stage.dart';
import '../data/onboarding_v2_actions.dart';
import '../domain/onboarding_v2_state.dart';
import '../domain/onboarding_version.dart';
import '../../learn/domain/selected_learn_course_tab.dart';
import '../../learn/learn_navigation.dart';
import 'debug_placement_preview.dart';
import 'widgets/ov2_motion.dart';
import 'widgets/ov2_widgets.dart';

const _pathActionGap = 14.0;

Widget _buildPolicyAcceptButton(String label, VoidCallback onPressed) {
  return Ov2PrimaryButton(label: label, onPressed: onPressed);
}

void _back(BuildContext context, String fallback) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(fallback);
  }
}

// ─── 01 · Landing ───────────────────────────────────────────────────────────

class Ov2LandingScreen extends ConsumerStatefulWidget {
  const Ov2LandingScreen({
    super.key,
    this.preview = false,
    this.beach = false,
  });

  /// Opened from Settings → Debug: nothing is saved to the account.
  final bool preview;

  /// [OnboardingVersion.v3].
  final bool beach;

  @override
  ConsumerState<Ov2LandingScreen> createState() => _Ov2LandingScreenState();
}

class _Ov2LandingScreenState extends ConsumerState<Ov2LandingScreen> {
  String get _version =>
      (widget.beach ? OnboardingVersion.v3 : OnboardingVersion.v2).key;

  @override
  void initState() {
    super.initState();
    Ov2Stepper.reset();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(analyticsServiceProvider).log(
        AnalyticsEvents.onboardingStarted,
        {AnalyticsParams.source: _version},
      );
      OnboardingV2Actions.logStep(ref, 'landing');
    });
  }

  Future<void> _onStart() async {
    ref.read(analyticsServiceProvider).log(
      AnalyticsEvents.onboardingStartClicked,
      {AnalyticsParams.source: _version},
    );

    // Always show the shared dialog on this CTA so the legal
    // step is not skipped when the device already accepted in a past run.
    final prefs = ref.read(sharedPreferencesProvider);
    final accepted = await ensureAiPolicyAccepted(
      context,
      prefs: prefs,
      force: true,
      acceptButtonBuilder: _buildPolicyAcceptButton,
    );
    if (!mounted || !accepted) return;
    final notifier = ref.read(onboardingV2Provider.notifier);
    widget.preview
        ? notifier.startPreview(beach: widget.beach)
        : notifier.reset(beach: widget.beach);
    context.push(OnboardingV2Routes.name);
  }

  Future<void> _onSignIn() async {
    ref.read(analyticsServiceProvider).log(
      AnalyticsEvents.onboardingSignInClicked,
      {AnalyticsParams.source: _version},
    );
    final profile = await showWelcomeSignInSheet(context);
    if (!mounted || profile == null) return;
    if (profile.onboardingCompleted) {
      context.go(postOnboardingHomeRoute(ref.read(sharedPreferencesProvider)));
      return;
    }
    await _onStart();
  }

  @override
  Widget build(BuildContext context) {
    return Ov2Scaffold(
      showTopBar: false,
      scrollBody: false,
      body: Builder(
        builder: (context) {
          final m = Ov2Scale.of(context);
          final titleStyle = m.text(Ov2Text.title);
          return Column(
            children: [
              SizedBox(height: m(14)),
              Ov2Enter(
                delay: Duration.zero,
                duration: Ov2Motion.welcomeLogo,
                translateY: 0,
                child: Row(
                  children: [
                    Image.asset(
                      Ov2Assets.logo,
                      width: 20,
                      height: 20,
                    ),
                    SizedBox(width: m(5)),
                    Text(
                      'Banana English',
                      style: TextStyle(
                        fontFamily: AppFonts.latin,
                        fontSize: m(13),
                        fontWeight: FontWeight.w800,
                        color: Ov2Colors.ink,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(flex: 2),
              Ov2Enter(
                delay: Ov2Motion.welcomeHeroDelay,
                duration: Ov2Motion.welcomeHero,
                translateY: Ov2Motion.welcomeHeroDy,
                child: Image.asset(
                  Ov2Assets.landingHeroes,
                  width: double.infinity,
                  height: m(178),
                  fit: BoxFit.contain,
                  alignment: Alignment.bottomCenter,
                  filterQuality: FilterQuality.medium,
                  semanticLabel: 'ครูบี โบกี้ และเมย์พร้อมออกเดินทาง',
                ),
              ),
              SizedBox(height: m(18)),
              Ov2Enter(
                delay: Ov2Motion.welcomeHeadlineDelay,
                duration: Ov2Motion.headline,
                translateY: Ov2Motion.headlineDy,
                child: Text.rich(
                  TextSpan(
                    style: titleStyle,
                    children: [
                      const TextSpan(text: 'ออกเดินทางสู่การพูด\nภาษาอังกฤษ'),
                      TextSpan(
                        text: 'อย่างมั่นใจ',
                        style: titleStyle.copyWith(color: Ov2Colors.gold),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              SizedBox(height: m(9)),
              Ov2Enter(
                delay: Ov2Motion.welcomeSubtitleDelay,
                duration: Ov2Motion.headline,
                translateY: Ov2Motion.subtitleDy,
                child: Text(
                  'เลิกท่องจำ แล้วเริ่มพูดจริง',
                  textAlign: TextAlign.center,
                  style: m.text(Ov2Text.body),
                ),
              ),
              const Spacer(flex: 3),
            ],
          );
        },
      ),
      bottom: Builder(
        builder: (context) {
          final m = Ov2Scale.of(context);
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Ov2PrimaryButton(label: 'เริ่มกันเลย', onPressed: _onStart),
              SizedBox(height: m(10)),
              WelcomeSignInLink(onPressed: () => unawaited(_onSignIn())),
            ],
          );
        },
      ),
    );
  }
}

// ─── 05 · Mic permission ────────────────────────────────────────────────────

/// Where the mic step leads: it sits right before the first chat with
/// Teacher Bee on both paths (placement interview or basics "say hello").
///
/// v3 asks right after the questions, before the beach.
enum Ov2MicNext { placement, basics, beach }

/// Opens the first chat for [next]. Shared by the path screen (mic already
/// granted → no mic step) and the mic screen.
void _openFirstChat(BuildContext context, WidgetRef ref, Ov2MicNext next,
    {bool replace = false}) {
  if (next == Ov2MicNext.beach) {
    context.go(OnboardingV2Routes.beach);
    return;
  }
  if (next == Ov2MicNext.placement) {
    if (ref.read(onboardingV2Provider).beach) {
      context.go('${OnboardingV2Routes.beach}?at=five');
      return;
    }
    replace
        ? context.pushReplacement(OnboardingV2Routes.placement)
        : context.push(OnboardingV2Routes.placement);
    return;
  }
  if (ref.read(onboardingV2Provider).beach) {
    context.go('${OnboardingV2Routes.beach}?at=hello');
    return;
  }
  // First speaking before the first lesson: the v1 "say hello" chat with
  // Teacher Bee (basics learners skip placement). It then goes to the
  // notification ask (or Ready), like placement.
  ref.read(pendingIntroReportProvider.notifier).state = null;
  ref.invalidate(chatRoomProvider(IntroScript.topicId));
  context.go(
    '/chat/intro?from=ov2&t=${DateTime.now().millisecondsSinceEpoch}',
  );
}

/// Mic step only when access is not granted yet; otherwise straight to chat.
Future<void> _toMicOrChat(
  BuildContext context,
  WidgetRef ref,
  Ov2MicNext next,
) async {
  var granted = false;
  try {
    granted = await ref.read(audioRecordingServiceProvider).hasPermission();
  } catch (_) {}
  if (!context.mounted) return;
  if (granted) {
    _openFirstChat(context, ref, next);
  } else {
    context.push('${OnboardingV2Routes.mic}?next=${next.name}');
  }
}

/// After the last question page.
Future<void> ov2AfterSurvey(BuildContext context, WidgetRef ref) async {
  unawaited(context.push(OnboardingV2Routes.path));
}

class Ov2MicScreen extends ConsumerStatefulWidget {
  const Ov2MicScreen({super.key, this.next = Ov2MicNext.basics});

  final Ov2MicNext next;

  @override
  ConsumerState<Ov2MicScreen> createState() => _Ov2MicScreenState();
}

class _Ov2MicScreenState extends ConsumerState<Ov2MicScreen> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    OnboardingV2Actions.logStep(ref, 'mic');
  }

  Future<void> _onContinue() async {
    if (_busy) return;
    setState(() => _busy = true);
    var granted = false;
    try {
      granted =
          await ref.read(audioRecordingServiceProvider).requestPermission();
    } catch (e) {
      debugPrint('onboarding v2 mic request failed: $e');
    }
    OnboardingV2Actions.logStep(ref, granted ? 'mic_granted' : 'mic_denied');
    if (!mounted) return;
    setState(() => _busy = false);
    // Denied is fine: the chat shows the existing mic gate.
    _openFirstChat(context, ref, widget.next, replace: true);
  }

  @override
  Widget build(BuildContext context) {
    return Ov2Scaffold(
      onBack: () => _back(
        context,
        widget.next == Ov2MicNext.beach
            ? OnboardingV2Routes.source
            : OnboardingV2Routes.path,
      ),
      scrollBody: false,
      body: Builder(
        builder: (context) {
          final m = Ov2Scale.of(context);
          return Padding(
            // Align the title with the path screen, which has a second action.
            padding: EdgeInsets.only(
              bottom: m(Ov2PrimaryButton.baseHeight) + _pathActionGap,
            ),
            child: const Ov2Focus(
              alignHero: true,
              children: [
                Ov2Hero(Ov2Assets.mic),
                Ov2Title(
                  'เปิดไมค์\nแล้วมาลองคุยกัน',
                  subtitle:
                      'เราใช้ไมค์ฟังเสียงพูดของคุณ\nแล้วช่วยดูการออกเสียงให้',
                  headlineDelay: Ov2Motion.flowHeadlineDelay,
                  subtitleDelay: Ov2Motion.flowDescDelay,
                  subtitleSpacing: 16,
                  center: true,
                ),
              ],
            ),
          );
        },
      ),
      bottom: Ov2PrimaryButton(
        label: 'ไปต่อเลย',
        loading: _busy,
        onPressed: _onContinue,
      ),
    );
  }
}

// ─── 06 · Choose path ───────────────────────────────────────────────────────

class Ov2PathScreen extends ConsumerStatefulWidget {
  const Ov2PathScreen({super.key});

  @override
  ConsumerState<Ov2PathScreen> createState() => _Ov2PathScreenState();
}

class _Ov2PathScreenState extends ConsumerState<Ov2PathScreen> {
  @override
  void initState() {
    super.initState();
    OnboardingV2Actions.logStep(ref, 'path');
    // Both branches (placement or basics) pass here: assign the
    // notification-ask arm before either can ask.
    if (!ref.read(onboardingV2Provider).preview) {
      unawaited(Ov2NotifyScreen.loadArm(ref));
    }
  }

  /// The first question gets ready while the page changes.
  void _prepareTest() {
    final state = ref.read(onboardingV2Provider);
    if (!state.beach) return;
    ref
        .read(conversationPrefetchProvider)
        .start(
          OnboardingV2Routes.placementScenarioId,
          () => ref.read(sessionRepositoryProvider).startInteractiveScenario(
                OnboardingV2Routes.placementScenarioId,
                entrySource: OnboardingV2Routes.placementEntrySource(
                  fromDebug: state.preview,
                  fromGrowth: false,
                  fromOnboarding: true,
                ),
                learnerName: state.displayName,
              ),
        )
        .then<void>((_) {}, onError: (Object _) {});
  }

  @override
  Widget build(BuildContext context) {
    return BeachWarmUp(
      enabled: ref.read(onboardingV2Provider).beach,
      child: Ov2Scaffold(
        onBack: () => _back(context, OnboardingV2Routes.source),
        scrollBody: false,
        body: const Ov2Focus(
          alignHero: true,
          children: [
            Ov2Hero(Ov2Assets.placement, artScale: .91),
            Ov2Title(
              'ให้เราช่วยวัดระดับ\nภาษาอังกฤษของคุณไหม?',
              subtitle:
                  'คุยกับครูพี่บีสั้น ๆ\nแล้วเริ่มจากบทที่เหมาะกับคุณ',
              headlineDelay: Ov2Motion.flowHeadlineDelay,
              subtitleDelay: Ov2Motion.flowDescDelay,
              subtitleSpacing: 16,
              center: true,
            ),
          ],
        ),
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Ov2PrimaryButton(
              label: 'วัดระดับของฉัน',
              onPressed: () async {
                final accepted = await ensureAiPolicyAccepted(
                  context,
                  prefs: ref.read(sharedPreferencesProvider),
                  acceptButtonBuilder: _buildPolicyAcceptButton,
                );
                if (!context.mounted || !accepted) return;
                OnboardingV2Actions.logStep(ref, 'path_placement');
                _prepareTest();
                await _toMicOrChat(context, ref, Ov2MicNext.placement);
              },
            ),
            const SizedBox(height: _pathActionGap),
            Ov2PrimaryButton(
              ghost: true,
              label: 'เริ่มจากพื้นฐานเลย',
              onPressed: () {
                OnboardingV2Actions.logStep(ref, 'path_basics');
                unawaited(_toMicOrChat(context, ref, Ov2MicNext.basics));
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ─── 07 · Placement result ──────────────────────────────────────────────────

class Ov2PlacementResultScreen extends ConsumerStatefulWidget {
  const Ov2PlacementResultScreen({
    super.key,
    this.fromGrowth = false,
    this.fromDebug = false,
  });

  final bool fromGrowth;
  final bool fromDebug;

  /// What the learner can do at each band, in plain words.
  static const levelMeans = <String, String>{
    'Seed': 'เริ่มจากคำง่าย ๆ ไปด้วยกัน',
    'Seed+': 'พูดคำและประโยคสั้น ๆ ได้แล้ว',
    'Seed++': 'ถามตอบประโยคง่าย ๆ ได้แล้ว',
    'A1': 'แนะนำตัวและคุยเรื่องง่าย ๆ ได้แล้ว',
    'A1+': 'คุยเรื่องในชีวิตประจำวันได้แล้ว',
    'A2': 'คุยเรื่องใกล้ตัวได้แล้ว',
    'A2+': 'เล่าเรื่องใกล้ตัวได้ยาวขึ้นแล้ว',
    'B1': 'เล่าเรื่องและบอกความคิดเห็นได้แล้ว',
  };

  /// Without a band the learner starts at the first lesson.
  static Future<void> syncStart(
    WidgetRef ref,
    Map<String, dynamic>? payload,
  ) async {
    if ('${payload?['publicResult'] ?? ''}'.trim().isNotEmpty) return;
    try {
      await ref.read(userRepositoryProvider).syncProfile(
            placementEntryPathId: 'foundation_v7',
            placementEntryNodeId: 'v7_u01n01',
          );
    } catch (_) {}
  }

  @override
  ConsumerState<Ov2PlacementResultScreen> createState() =>
      _Ov2PlacementResultScreenState();
}

class _Ov2PlacementResultScreenState
    extends ConsumerState<Ov2PlacementResultScreen> {
  @override
  void initState() {
    super.initState();
    OnboardingV2Actions.logStep(ref, 'placement_result');
  }

  void _finishPlacement(BuildContext context) {
    ref.invalidate(userProfileProvider);
    if (widget.fromDebug) {
      final payload = ref.read(onboardingV2Provider).placementPayload;
      if (payload?['debugPreview'] == true) {
        unawaited(openDebugPlacementLanding(context, ref, payload!));
        return;
      }
      // Onboarding v3 preview: keep walking into the notify step.
      if (ref.read(onboardingV2Provider).preview) {
        context.go('${OnboardingV2Routes.notify}?from=placement');
        return;
      }
      context.go('/settings');
      return;
    }
    if (widget.fromGrowth) {
      context.go('/journey');
      return;
    }
    // Right after the Teacher Bee chat: ask for notifications (v3), unless
    // this learner's A/B arm waits for the first lesson.
    if (Ov2NotifyScreen.askAfterPlacement(ref)) {
      context.go('${OnboardingV2Routes.notify}?from=placement');
    } else {
      context.go(OnboardingV2Routes.ready);
    }
  }

  Future<void> _continueFromResult(
    BuildContext context,
    Map<String, dynamic>? payload,
  ) async {
    if (!widget.fromGrowth && !widget.fromDebug) {
      await Ov2PlacementResultScreen.syncStart(ref, payload);
      if (!context.mounted) return;
    }
    _finishPlacement(context);
  }

  List<_PlacementDebugRow> _debugRows(Map<String, dynamic>? payload) {
    final rows = payload?['questionResults'];
    if (rows is List && rows.isNotEmpty) {
      return [
        for (final row in rows)
          if (row is Map)
            () {
              final item = Map<String, dynamic>.from(row);
              final evidence = item['evidence'];
              final status = '${item['status'] ?? ''}';
              final parsedScore =
                  item['score'] is num ? (item['score'] as num).toInt() : null;
              return _PlacementDebugRow(
                id: '${item['questionId'] ?? ''}',
                score: parsedScore ??
                    (status == 'needs_review' || status == 'technical_retry'
                        ? -1
                        : null),
                reason: '${item['reason'] ?? item['reasonCode'] ?? ''}'.trim(),
                evidence: (evidence is List && evidence.isNotEmpty)
                    ? '${evidence.first}'
                    : '',
              );
            }(),
      ];
    }
    final scores = payload?['progressScores'];
    if (scores is! List) return const [];
    return [
      for (var i = 0; i < scores.length; i++)
        _PlacementDebugRow(
          id: 'Q${(i + 1).toString().padLeft(2, '0')}',
          score: scores[i] is num ? (scores[i] as num).toInt() : null,
          reason: '',
          evidence: '',
        ),
    ];
  }

  Color _scoreColor(int? score) {
    if (score == 2) return const Color(0xFF47A850);
    if (score == 1) return const Color(0xFFFFD93D);
    if (score == 0) return const Color(0xFF2E2E2E);
    if (score == -1) return const Color(0xFF7C3AED);
    return Ov2Colors.track;
  }

  String _startCopy(Map<String, dynamic>? payload) {
    final notice = payload?['fallbackNoticeTh'] as String?;
    if (notice != null && notice.trim().isNotEmpty) return notice;
    final type = payload?['recommendationType'] as String?;
    if (type == 'coming_soon') {
      final next = payload?['intendedNextLevel'] as String? ?? 'B1';
      return 'เส้นทาง $next กำลังจะมา ระหว่างนี้ไปฝึกพูดกับเกมต่างๆ กันก่อน';
    }
    return 'เริ่มฝึกจากบทเรียนที่เหมาะกับระดับของคุณ';
  }

  String _resultBand(Map<String, dynamic>? payload, String fallback) {
    final public = '${payload?['publicResult'] ?? ''}'.trim();
    if (public.isNotEmpty) return public;
    final label = fallback.trim();
    if (label.contains(' · ')) return label.split(' · ').first;
    if (label == 'เริ่มจากพื้นฐาน') return 'Seed';
    return label.isNotEmpty ? label : 'ยังประเมินไม่ได้';
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(onboardingV2Provider);
    final payload = state.placementPayload;
    final level = _resultBand(
      payload,
      state.placementLevel ??
          (payload?['resultLabel'] as String?) ??
          'ยังประเมินไม่ได้',
    );
    final debugRows = widget.fromDebug ? _debugRows(payload) : const [];
    final badge = Ov2Assets.levelBadge(level);
    final means = Ov2PlacementResultScreen.levelMeans[level];
    return PopScope(
      canPop: false,
      child: Ov2Scaffold(
        showTopBar: false,
        scrollBody: false,
        body: Builder(
          builder: (context) {
            final m = Ov2Scale.of(context);
            return Ov2Focus(
              children: [
                SizedBox(height: m(12)),
                Ov2Enter(
                  delay: Ov2Motion.resultHeadlineDelay,
                  duration: Ov2Motion.headline,
                  translateY: Ov2Motion.headlineDy,
                  child: Text(
                    'ระดับภาษาอังกฤษของคุณคือ',
                    textAlign: TextAlign.center,
                    style: m.text(Ov2Text.title).copyWith(fontSize: m(19)),
                  ),
                ),
                SizedBox(height: m(16)),
                Ov2Enter(
                  delay: Ov2Motion.resultCardDelay,
                  duration: Ov2Motion.resultCard,
                  translateY: Ov2Motion.resultCardDy,
                  scaleFrom: Ov2Motion.heroScale,
                  child: badge == null
                      ? Text(
                          level,
                          textAlign: TextAlign.center,
                          style: m.text(Ov2Text.title).copyWith(
                                fontSize: m(28),
                                height: 1.15,
                              ),
                        )
                      : Image.asset(
                          badge,
                          width: m(121),
                          semanticLabel: level,
                          filterQuality: FilterQuality.medium,
                        ),
                ),
                if (means != null) ...[
                  SizedBox(height: m(14)),
                  Ov2Enter(
                    delay: Ov2Motion.resultLevelDelay,
                    duration: Ov2Motion.subtitle,
                    translateY: 0,
                    child: Text(
                      means,
                      textAlign: TextAlign.center,
                      style: m.text(Ov2Text.heading),
                    ),
                  ),
                ],
                SizedBox(height: m(means == null ? 14 : 5)),
                Ov2Enter(
                  delay: Ov2Motion.resultDescDelay,
                  duration: Ov2Motion.subtitle,
                  translateY: 0,
                  child: Text(
                    _startCopy(payload),
                    textAlign: TextAlign.center,
                    style: m.text(Ov2Text.body),
                  ),
                ),
                _PlacementRankLine(band: level),
                if (debugRows.isNotEmpty) ...[
                  SizedBox(height: m(12)),
                  Text(
                    'debug คะแนน',
                    style: m.text(Ov2Text.body).copyWith(
                          fontWeight: FontWeight.w700,
                          color: Ov2Colors.ink,
                        ),
                  ),
                  SizedBox(height: m(8)),
                  Row(
                    children: [
                      for (var i = 0; i < debugRows.length; i++) ...[
                        if (i > 0) const SizedBox(width: 3),
                        Expanded(
                          child: Container(
                            height: 8,
                            decoration: BoxDecoration(
                              color: _scoreColor(debugRows[i].score),
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  SizedBox(height: m(10)),
                  for (final row in debugRows)
                    if (row.score != null || row.reason.isNotEmpty)
                      Padding(
                        padding: EdgeInsets.only(bottom: m(6)),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            [
                              row.id,
                              row.score == -1
                                  ? 'ประเมินไม่ได้'
                                  : (row.score?.toString() ?? '-'),
                              row.reason,
                              if (row.evidence.isNotEmpty) '“${row.evidence}”',
                            ].where((part) => part.isNotEmpty).join(' · '),
                            style: m.text(Ov2Text.body).copyWith(
                                  fontSize: m(10),
                                  height: 1.35,
                                  color: Ov2Colors.ink,
                                ),
                          ),
                        ),
                      ),
                ],
                SizedBox(height: m(12)),
              ],
            );
          },
        ),
        bottom: Ov2PrimaryButton(
          label: widget.fromDebug ? 'กลับไปตั้งค่า' : 'ไปต่อ',
          onPressed: () => _continueFromResult(context, payload),
        ),
      ),
    );
  }
}

class _PlacementDebugRow {
  const _PlacementDebugRow({
    required this.id,
    required this.score,
    required this.reason,
    required this.evidence,
  });

  final String id;
  final int? score;
  final String reason;
  final String evidence;
}

// ─── Notifications (v3, skippable) ──────────────────────────────────────────
//
// v3 (Nov 2026): asked after placement (or when skipping it) before Ready,
// like v1 asked after the first "hello", with the v1 copy and one button
// straight to the system prompt; the reminder time comes only after Allow.
// v2 (time pick first, two skip buttons) dropped opt-in from ~67% to ~42%.
// Learners who tap "later" are asked again on the path after a finished
// lesson (PresaleOfferHost).

/// Also persisted to the API as `reminderSlot` when notifications are granted.
class Ov2NotifyScreen extends ConsumerStatefulWidget {
  const Ov2NotifyScreen({super.key, this.source = 'lesson'});

  /// Why it opened (analytics): `placement` = onboarding, right after the
  /// Teacher Bee chat; `lesson` / `lesson_again` = on the path.
  final String source;

  /// Shared with PresaleOfferHost: how many times we asked, and the last day.
  static const askCountKey = 'notify_ask_count';
  static const askDayKey = 'notify_ask_last_day';

  /// Notification-ask A/B arm from the API (`A` after placement, `B` after
  /// the first lesson). Missing = A (the default flow).
  static const askArmKey = 'notify_ask_arm';

  /// `GET /onboarding/notify-ask` → stores the arm; errors keep A.
  static Future<void> loadArm(WidgetRef ref) async {
    try {
      final res = await ref
          .read(dioProvider)
          .get<Map<String, dynamic>>('/onboarding/notify-ask')
          .timeout(const Duration(seconds: 4));
      final arm = res.data?['arm'];
      if (arm is String) {
        await ref.read(sharedPreferencesProvider).setString(askArmKey, arm);
      }
    } catch (_) {}
  }

  /// Arm B: the first ask waits for the first finished Lesson node.
  static bool askAfterPlacement(WidgetRef ref) =>
      ref.read(sharedPreferencesProvider).getString(askArmKey) != 'B';

  /// Counts this ask, so the path does not ask again too soon.
  static void markAsked(WidgetRef ref) {
    final prefs = ref.read(sharedPreferencesProvider);
    final now = DateTime.now();
    unawaited(prefs.setInt(askCountKey, (prefs.getInt(askCountKey) ?? 0) + 1));
    unawaited(prefs.setString(
      askDayKey,
      '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
    ));
  }

  /// The system prompt.
  static Future<NotificationPermissionResult> request(WidgetRef ref) async {
    final service = ref.read(notificationServiceProvider);
    NotificationPermissionResult result;
    try {
      result = await service
          .requestPermission()
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      debugPrint('onboarding v3 notification request failed: $e');
      result = const NotificationPermissionResult(
        outcome: NotificationPermissionOutcome.error,
      );
    }
    if (!result.isGranted &&
        result.outcome == NotificationPermissionOutcome.error) {
      // Timeout can land after the user already tapped Allow.
      try {
        result = await service.checkPermission();
      } catch (_) {}
    }
    return result;
  }

  static Future<void> sync(
    WidgetRef ref,
    String? token, {
    required String? slot,
  }) async {
    if (token == null) return;
    try {
      await ref
          .read(userRepositoryProvider)
          .syncProfile(
            fcmToken: token,
            platform: defaultTargetPlatform.name,
            reminderSlot: slot,
          )
          .timeout(const Duration(seconds: 10));
    } catch (e) {
      debugPrint('onboarding v3 FCM sync failed: $e');
    }
  }

  @override
  ConsumerState<Ov2NotifyScreen> createState() => _Ov2NotifyScreenState();
}

class _Ov2NotifyScreenState extends ConsumerState<Ov2NotifyScreen> {
  static const _slots = [
    ('morning', '🌅', 'ช่วงเช้า', '08:00'),
    ('noon', '☀️', 'ช่วงเที่ยง', '12:00'),
    ('evening', '🌙', 'ช่วงค่ำ', '20:00'),
  ];

  String _slot = 'evening';
  bool _busy = false;

  /// Allowed: show the reminder-time step.
  bool _granted = false;
  String? _token;

  @override
  void initState() {
    super.initState();
    OnboardingV2Actions.logStep(ref, 'notify3_${widget.source}');
    Ov2NotifyScreen.markAsked(ref);
    unawaited(_checkAlreadyGranted());
  }

  /// Reinstall / granted before: go straight to the time step.
  /// Debug preview always shows the Allow screen so QA can re-test the prompt
  /// even when this device already allowed notifications.
  Future<void> _checkAlreadyGranted() async {
    if (ref.read(onboardingV2Provider).preview) return;
    try {
      final r = await ref.read(notificationServiceProvider).checkPermission();
      if (!mounted || !r.isGranted) return;
      setState(() {
        _granted = true;
        _token = r.fcmToken;
      });
    } catch (_) {}
  }

  void _next() {
    if (widget.source == 'placement' || widget.source == 'intro') {
      context.go(OnboardingV2Routes.ready);
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/train');
    }
  }

  void _later() {
    OnboardingV2Actions.logStep(ref, 'notify3_later');
    _next();
  }

  Future<void> _allow() async {
    if (_busy) return;
    setState(() => _busy = true);
    final result = await Ov2NotifyScreen.request(ref);
    if (!mounted) return;
    OnboardingV2Actions.logStep(
      ref,
      result.isGranted ? 'notify3_granted' : 'notify3_denied',
    );
    if (!result.isGranted) {
      // Denied: the flow continues (this step is optional).
      _next();
      return;
    }
    // Token now, so pushes work even if they skip the time step.
    await Ov2NotifyScreen.sync(ref, result.fcmToken, slot: null);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _granted = true;
      _token = result.fcmToken;
    });
  }

  Future<void> _saveTime() async {
    if (_busy) return;
    setState(() => _busy = true);
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(AppConstants.reminderSlotKey, _slot);
    if (!mounted) return;
    await Ov2NotifyScreen.sync(ref, _token, slot: _slot);
    if (!mounted) return;
    OnboardingV2Actions.logStep(ref, 'notify3_time_$_slot');
    _next();
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    return PopScope(
      canPop: false,
      child: Ov2Scaffold(
        scrollBody: false,
        body: Builder(
          builder: (context) {
            final m = Ov2Scale.of(context);
            return Ov2Focus(
              children: [
                const Ov2Hero(Ov2Assets.bell),
                if (!_granted)
                  Ov2Title(
                    ContentLocaleResolver.notificationIntroTitleV3(locale),
                    subtitle:
                        ContentLocaleResolver.notificationIntroBody(locale),
                    showAccentBar: true,
                    headlineDelay: Ov2Motion.flowHeadlineDelay,
                    subtitleDelay: Ov2Motion.flowDescDelay,
                    subtitleSpacing: 16,
                    center: true,
                  )
                else ...[
                  const Ov2Title(
                    'ให้ครูพี่บีเตือนช่วงไหนดี?',
                    subtitle: 'เปลี่ยนได้ทุกเมื่อในตั้งค่า',
                    showAccentBar: true,
                    headlineDelay: Ov2Motion.flowHeadlineDelay,
                    subtitleDelay: Ov2Motion.flowDescDelay,
                    subtitleSpacing: 16,
                    center: true,
                  ),
                  SizedBox(height: m(14)),
                  Row(
                    children: [
                      for (var i = 0; i < _slots.length; i++) ...[
                        if (i > 0) SizedBox(width: m(7)),
                        Expanded(
                          child: Ov2TimePill(
                            emoji: _slots[i].$2,
                            label: _slots[i].$3,
                            time: _slots[i].$4,
                            selected: _slot == _slots[i].$1,
                            enterDelay: Ov2Motion.timeCardDelay +
                                Ov2Motion.timeCardStagger * i,
                            onTap: () =>
                                setState(() => _slot = _slots[i].$1),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            );
          },
        ),
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Ov2PrimaryButton(
              label: _granted
                  ? 'ตกลง'
                  : ContentLocaleResolver.notificationIntroAllowCta(locale),
              loading: _busy,
              onPressed: _granted ? _saveTime : _allow,
            ),
            if (!_granted) ...[
              const SizedBox(height: 10),
              Center(
                child: TextButton(
                  onPressed: _busy ? null : _later,
                  child: Text(
                    ContentLocaleResolver.notificationIntroLaterCta(locale),
                    style: Ov2Text.button.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Ov2Colors.muted,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── 09 · Ready ─────────────────────────────────────────────────────────────

class Ov2ReadyScreen extends ConsumerStatefulWidget {
  const Ov2ReadyScreen({super.key});

  /// Saves the answers and ends the onboarding; returns what opens the next
  /// screen. Null when the page was left meanwhile.
  static Future<ValueChanged<BuildContext>?> finish(
    WidgetRef ref,
    bool Function() stillHere,
  ) async {
    final s = ref.read(onboardingV2Provider);
    final publicResult = s.placementPayload?['publicResult'] as String?;
    final surveyLevel = switch (publicResult) {
      'B1' => 'advanced',
      'A2' || 'A2+' => 'intermediate',
      'A1' || 'A1+' => 'elementary',
      _ => 'beginner',
    };
    String next;
    try {
      next = await OnboardingV2Actions.complete(
        ref,
        displayName: s.displayName,
        surveyLevel: surveyLevel,
      );
    } catch (e, st) {
      debugPrint('onboarding v2 complete failed: $e\n$st');
      next = '/train';
    }
    if (!stillHere()) return null;
    final pathId = s.placementPayload?['recommendedPathId'] as String?;
    final startRoute = s.placementPayload?['recommendedAppRoute'] as String?;
    ref.read(onboardingV2Provider.notifier).reset();
    if (pathId == 'adventure_a2') {
      await ref.read(selectedLearnCourseTabProvider.notifier).select(
            'everyday_english',
          );
    }
    if (!stillHere()) return null;
    if (startRoute == '/games') {
      // A2 / B1: show the "above our course" card once on Games.
      try {
        await ref
            .read(sharedPreferencesProvider)
            .setBool(AppConstants.gamesAboveCourseIntroPendingKey, true);
      } catch (_) {}
      if (!stillHere()) return null;
    }
    if (startRoute != null && startRoute.isNotEmpty && startRoute != '/train') {
      return (BuildContext context) => goLearnPathRoute(context, startRoute);
    }
    return (BuildContext context) => context.go(next);
  }

  @override
  ConsumerState<Ov2ReadyScreen> createState() => _Ov2ReadyScreenState();
}

class _Ov2ReadyScreenState extends ConsumerState<Ov2ReadyScreen> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    OnboardingV2Actions.logStep(ref, 'ready');
  }

  Future<void> _finish() async {
    if (_busy) return;
    setState(() => _busy = true);
    final open = await Ov2ReadyScreen.finish(ref, () => mounted);
    if (mounted) open?.call(context);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Ov2Scaffold(
        showTopBar: false,
        scrollBody: false,
        body: Builder(
          builder: (context) {
            final m = Ov2Scale.of(context);
            final body = m.text(Ov2Text.body).copyWith(
                  height: 1.55,
                  color: Ov2Colors.ink,
                );
            final title = m.text(Ov2Text.title);
            return Column(
              children: [
                const Spacer(flex: 2),
                Ov2Enter(
                  delay: Ov2Motion.heroDelay,
                  duration: Ov2Motion.readyHero,
                  translateY: 0,
                  scaleFrom: Ov2Motion.heroScale,
                  scaleAlignment: Alignment.bottomCenter,
                  child: Image.asset(
                    Ov2Assets.letsGo,
                    width: double.infinity,
                    height: m(141),
                    fit: BoxFit.contain,
                    alignment: Alignment.bottomCenter,
                    gaplessPlayback: true,
                    semanticLabel:
                        'ครูบี โบกี้ นีน่า และคาปี้ถือป้าย Let’s go!',
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
                SizedBox(height: m(16)),
                Ov2Enter(
                  delay: Ov2Motion.readyHeadlineDelay,
                  duration: Ov2Motion.headline,
                  translateY: Ov2Motion.headlineDy,
                  child: Text.rich(
                    TextSpan(
                      style: title,
                      children: [
                        const TextSpan(
                          text: 'อยากพูดภาษาอังกฤษได้\nต้องฝึก ',
                        ),
                        TextSpan(
                          text: '“พูด”',
                          style: title.copyWith(color: Ov2Colors.gold),
                        ),
                        const TextSpan(text: ' จริง'),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                SizedBox(height: m(10)),
                Ov2RuleDraw(
                  child: Container(
                    width: m(43),
                    height: m(3),
                    decoration: BoxDecoration(
                      color: Ov2Colors.yellow,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                SizedBox(height: m(14)),
                Ov2Enter(
                  delay: Ov2Motion.readyBodyDelay,
                  duration: Ov2Motion.subtitle,
                  translateY: Ov2Motion.subtitleDy,
                  child: Text.rich(
                    TextSpan(
                      style: body,
                      children: [
                        const TextSpan(
                          text: 'Banana English ออกแบบทุกบทเรียน\nให้คุณได้',
                        ),
                        TextSpan(
                          text: 'ฝึกพูดจริงตั้งแต่วันแรก',
                          style: body.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                SizedBox(height: m(14)),
                Ov2Enter(
                  delay: Ov2Motion.readyCloseDelay,
                  duration: Ov2Motion.subtitle,
                  translateY: Ov2Motion.subtitleDy,
                  child: Text(
                    'พร้อมออกเดินทางไปกับเราหรือยัง?',
                    style: body.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                const Spacer(flex: 3),
              ],
            );
          },
        ),
        bottom: Ov2PrimaryButton(
          label: 'ฉันพร้อมแล้ว  →',
          loading: _busy,
          onPressed: _finish,
        ),
      ),
    );
  }
}

/// "Top X%" under the result band; hidden for Seed and until the API has a rank.
class _PlacementRankLine extends ConsumerWidget {
  const _PlacementRankLine({required this.band});

  final String band;

  static const _brown = Color(0xFF4A3A2A);
  static const _trophy = Color(0xFFC8922A);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = Ov2Scale.of(context);
    final betterThan = showsPlacementRank(band)
        ? ref.watch(latestPlacementBetterThanPercentProvider).valueOrNull
        : null;
    return AnimatedSize(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      child: betterThan == null
          ? const SizedBox(width: double.infinity)
          : Ov2Enter(
              duration: Ov2Motion.subtitle,
              translateY: 0,
              child: Padding(
                padding: EdgeInsets.only(top: m(14)),
                child: Column(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: m(18),
                        vertical: m(8),
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.emoji_events_outlined,
                            size: m(20),
                            color: _trophy,
                          ),
                          SizedBox(width: m(8)),
                          Text(
                            'Top ${(100 - betterThan).clamp(1, 100)}%',
                            style: m.text(Ov2Text.title).copyWith(
                                  fontSize: m(20),
                                  color: _brown,
                                  letterSpacing: -0.3,
                                ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: m(8)),
                    Text(
                      'ของผู้เข้าสอบ Banana English',
                      textAlign: TextAlign.center,
                      style: m.text(Ov2Text.body).copyWith(fontSize: m(13)),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
