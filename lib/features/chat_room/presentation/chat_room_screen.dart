import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/analytics/analytics_events.dart';
import '../../../core/analytics/app_error_reporter.dart';
import '../../../core/config/api_config.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/session_routing.dart';
import '../../../core/debug/onboarding_debug.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/mic_permission_dialog.dart';
import '../../../core/theme/app_breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/banana_bounce_loading.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/simulation_display.dart';
import '../../learn/domain/around_town_progress.dart';
import '../../learn/domain/foundation_path.dart'
    show isFoundationPathContentId, markLearnPathNodeCompleted;
import '../../learn/domain/learn_chapters.dart';
import '../../learn/domain/lesson_briefings.dart';
import '../../learn/domain/lesson_teaching_language.dart';

import '../../learn/data/foundation_path_providers.dart';
import '../../learn/learn_navigation.dart';
import '../../conversation_films/conversation_film.dart';
import '../../conversation_films/conversation_film_room.dart';
import '../../conversation_films/conversation_film_screen.dart';
import '../../conversation_films/film_chat.dart';
import '../../conversation_films/film_chat_hint.dart';
import '../../conversation_films/film_chat_room.dart';
import '../../conversation_films/film_stage.dart';
import '../domain/conversation_hints.dart';
import '../../ui_v2/domain/ui_v2_lesson_stats.dart';
import '../../ui_v2/domain/ui_version.dart';
import '../../ui_v2/presentation/ui_v2_teacher_room.dart';
import '../../learn/presentation/lesson_leave_sheet.dart';
import '../../settings/domain/rate_app.dart';
import '../domain/chat_character_state.dart';
import '../domain/intro_script.dart';
import '../domain/lesson_talking_teacher.dart';
import '../../intro_result/presentation/intro_result_screen.dart';
import '../../mission_result/presentation/mission_result_screen.dart';
import '../../onboarding_v2/domain/onboarding_v2_state.dart';
import '../../onboarding_beach/beach_screen.dart';
import '../../onboarding_beach/beach_stage.dart';
import '../../onboarding_beach/beach_test_room.dart';
import '../../onboarding_v2/data/onboarding_v2_actions.dart';
import '../../onboarding_v2/domain/onboarding_version.dart';
import '../providers/chat_room_provider.dart';
import 'widgets/mouth_sync_debug_overlay.dart';
import 'widgets/teacher_banana_avatar.dart';
import 'widgets/chat_scene_header.dart';
import 'widgets/chat_scene_section.dart';
import 'widgets/chat_history_sheet.dart';
import 'widgets/chat_transcript_panel.dart';
import 'widgets/hint_bottom_sheet.dart';
import 'widgets/mission_bottom_sheet.dart';
import 'widgets/placement_question_progress_bar.dart';
import 'widgets/scenario_goal_chips_row.dart';
import 'widgets/roleplay_intro_scaffold.dart';
import 'widgets/savior_buttons.dart';
import '../../tap_mode/lesson_tap_panel.dart';
import '../../tap_mode/tap_mode.dart';
import '../../onboarding_v2/presentation/ov2_flow_screens.dart'
    show Ov2NotifyScreen;

class ChatRoomScreen extends ConsumerStatefulWidget {
  const ChatRoomScreen({
    super.key,
    required this.topicId,
    this.launchKey = 'default',
    this.fromOnboarding = false,
    this.fromGrowth = false,
    this.fromDebug = false,
    this.introForOnboardingV2 = false,
    this.onBeach = false,
  });

  /// The level test on the onboarding's boat: Teacher Bee is drawn live there.
  final bool onBeach;

  /// Intro chat opened from onboarding v2 (basics path): no intro result
  /// page and no onboarding completion here — the v2 flow finishes it.
  final bool introForOnboardingV2;

  final String topicId;
  final String launchKey;
  final bool fromOnboarding;
  final bool fromGrowth;
  final bool fromDebug;

  @override
  ConsumerState<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends ConsumerState<ChatRoomScreen> {
  bool _navigatedToReport = false;

  /// Max (1.5), Teacher Minnie (8.8) and Teacher John (16.13) are drawn live,
  /// carried over from the scene before the chat.
  late final _film =
      ConversationFilm.forSimulation(simulationIdFromChatKey(widget.topicId)) ??
          ConversationFilm.forScenario(scenarioIdFromChatKey(widget.topicId));

  /// Debug preview of onboarding (basics → hello chat): the server renames
  /// the user from the spoken name when the intro ends; put this one back.
  String? _previewOriginalName;

  /// Tap Mode for this lesson only (every node starts spoken).
  bool _lessonTapOn = false;
  String? _lastShownError;
  String? _lastShownTtsError;
  ScaffoldMessengerState? _scaffoldMessenger;

  bool get _usesChatBgm =>
      widget.topicId == AppConstants.freeTalkTopicId ||
      IntroScript.isIntroTopic(widget.topicId) ||
      isLessonChatKey(widget.topicId) ||
      isScenarioChatKey(widget.topicId);

  /// Read once while mounted: dispose() and late listener callbacks used
  /// `ref.read` after the widget was gone ("Cannot use ref after the widget
  /// was disposed" — the top app_error in GA). The provider is kept alive.
  late final _bgm = ref.read(freeTalkBgmServiceProvider);
  late final _lessonSpeechScope = ref.read(lessonSpeechScopeProvider.notifier);
  bool _lessonSpeechScoped = false;

  Future<void> _stopChatBgm() => _bgm.stop();

  @override
  void initState() {
    super.initState();
    _bgm; // ignore: unnecessary_statements
    if (_film != null) ConversationFilm.retain();
    if (isLessonChatKey(widget.topicId)) {
      _lessonSpeechScoped = true;
      _lessonSpeechScope.state = _lessonSpeechScope.state + 1;
    }
    if (widget.introForOnboardingV2 && ref.read(onboardingV2Provider).preview) {
      _previewOriginalName =
          ref.read(userProfileProvider).valueOrNull?.displayName;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(chatRoomProvider(widget.topicId).notifier).startSession(
            widget.launchKey,
            placementEntrySource: OnboardingV2Routes.placementEntrySource(
              fromDebug: widget.fromDebug,
              fromGrowth: widget.fromGrowth,
              fromOnboarding: widget.fromOnboarding,
            ),
          );
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Cache before dispose — looking up InheritedWidgets in dispose() asserts
    // `_elements.contains(element)` once this route is deactivated.
    _scaffoldMessenger = ScaffoldMessenger.maybeOf(context);
  }

  @override
  void dispose() {
    if (_film != null) ConversationFilm.release();
    if (_usesChatBgm) {
      unawaited(_stopChatBgm());
    }
    if (_lessonSpeechScoped) {
      final next = _lessonSpeechScope.state - 1;
      _lessonSpeechScope.state = next < 0 ? 0 : next;
    }
    _scaffoldMessenger?.hideCurrentSnackBar();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(chatRoomProvider(widget.topicId));
    final isFreeTalk = widget.topicId == AppConstants.freeTalkTopicId;
    final isIntro = IntroScript.isIntroTopic(widget.topicId);
    if (_usesChatBgm) {
      ref.listen(
        chatRoomProvider(widget.topicId).select((s) => s.characterState),
        (previous, next) {
          _bgm.updateForCharacterState(next);
        },
      );
      ref.listen(
        chatRoomProvider(widget.topicId).select(
          (s) =>
              s.isEndingSession ||
              s.isFetchingReport ||
              s.simulationSessionComplete,
        ),
        (previous, ending) {
          if (ending) unawaited(_stopChatBgm());
        },
      );
      ref.listen<bool>(lessonBgmEnabledProvider, (previous, enabled) {
        if (!enabled) {
          unawaited(_stopChatBgm());
          return;
        }
        final chat = ref.read(chatRoomProvider(widget.topicId));
        if (chat.isEndingSession ||
            chat.isFetchingReport ||
            chat.simulationSessionComplete) {
          return;
        }
        unawaited(() async {
          final bgm = _bgm;
          await bgm.start();
          if (!mounted) return;
          bgm.updateForCharacterState(
            ref.read(chatRoomProvider(widget.topicId)).characterState,
          );
        }());
      });
    }
    final notifier = ref.read(chatRoomProvider(widget.topicId).notifier);
    final sttConfigured = ref.watch(groqSttServiceProvider).isConfigured;
    final useMock = ref.watch(useMockProvider);
    final showDebugLogs = ref.watch(chatDebugLogsProvider);
    final ttsMode = ref.watch(ttsModeProvider);
    final profile = ref.watch(homeProfileProvider);
    final isSimulation = isSimulationChatKey(widget.topicId);
    final isScenario = isScenarioChatKey(widget.topicId);
    final isLesson = isLessonChatKey(widget.topicId);
    final lessonIdForUi = lessonIdFromChatKey(widget.topicId);
    // The onboarding hello with Teacher B uses the same v2 room as lessons.
    final uiV2Lesson = isIntro
        ? ref.watch(uiVersionProvider) == UiVersion.v2
        : isLesson &&
            lessonIdForUi != null &&
            uiV2LessonApplies(
              version: ref.watch(uiVersionProvider),
              lessonId: lessonIdForUi,
              path: uiV2OwningPath(
                lessonIdForUi,
                foundation: ref.watch(foundationV2PathProvider).valueOrNull,
                adventure: ref.watch(adventureA2PathProvider).valueOrNull,
              ),
            );
    final isPlacement = isScenario &&
        scenarioIdFromChatKey(widget.topicId) ==
            OnboardingV2Routes.placementScenarioId;
    final useIPadLayout = (isPlacement || isSimulation || isLesson) &&
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.iOS &&
        AppBreakpoints.isTablet(context) &&
        MediaQuery.orientationOf(context) == Orientation.portrait;
    final showTeacherAvatar = isFreeTalk || isIntro || isLesson || isScenario;
    final teacherHeroBackgroundAsset = _teacherHeroBackgroundAsset(
      isFreeTalk: isFreeTalk,
      isIntro: isIntro,
      isLesson: isLesson,
      isScenario: isScenario,
    );
    final lessonIdForTeacher = lessonIdFromChatKey(widget.topicId) ?? '';
    // Foundation A1 stays Teacher B (scripted + TTS bank), even in English teaching.
    final isEnglishTeaching = isLesson &&
        !isFoundationPathContentId(lessonIdForTeacher) &&
        ref.watch(lessonTeachingLanguageProvider) ==
            LessonTeachingLanguage.english;
    final englishTeacher = ref.watch(englishTalkingTeacherProvider);
    final scenarioTeacher =
        chatState.scenarioConfig?.teacher.trim().toLowerCase();
    final talkingTeacher = isScenario
        ? switch (scenarioTeacher) {
            'john' => LessonTalkingTeacher.john,
            'minnie' => LessonTalkingTeacher.minnie,
            'nina' => LessonTalkingTeacher.nina,
            'banana' => LessonTalkingTeacher.banana,
            _ => LessonTalkingTeacher.john,
          }
        : isEnglishTeaching
            ? englishTeacher
            : LessonTalkingTeacher.banana;
    final lessonSubtitlesLocked = isLesson && !isEnglishTeaching;
    final isPronunciationLesson = LessonBriefings.isPronunciationLessonId(
      lessonIdFromChatKey(widget.topicId) ?? '',
    );
    // Tap Mode ("ไม่สะดวกพูด"): lesson speak turns with one known answer.
    // Pronunciation lessons, Emoji Speak cards and roleplay stay spoken.
    final tapLessonId = lessonIdFromChatKey(widget.topicId) ?? '';
    // Same source as "คิดคำไม่ออก": the expected sentence, else the guided
    // board's sentence (older Ch 1 lessons only send the board).
    final tapGuided = chatState.guidedSpeaking;
    final tapAnswer = [
      chatState.expectedSpeech?.trim() ?? '',
      tapGuided?.speak.trim() ?? '',
      if (tapGuided != null && tapGuided.options.isNotEmpty)
        tapGuided.options.first.speak.trim(),
    ].firstWhere((s) => s.isNotEmpty, orElse: () => '');
    final lessonTapEligible = isLesson &&
        !isPronunciationLesson &&
        tapLessonId.isNotEmpty &&
        ref.watch(tapModeAvailableProvider) &&
        chatState.expectsUserSpeech &&
        tapAnswer.isNotEmpty &&
        chatState.emojiSpeak == null &&
        chatState.emojiChoice == null &&
        chatState.roleplayIntro == null &&
        chatState.roleplayNpc == null &&
        !chatState.isClosingTurn &&
        !chatState.simulationSessionComplete;
    final lessonTapOn = lessonTapEligible && _lessonTapOn;
    final hasSceneDialogue =
        chatState.currentTurn?.scene?.lines.isNotEmpty == true;
    final englishPrimaryWithThaiSubFlag = englishPrimaryWithThaiSub(
      chatState.currentTurn,
    );
    // Thai teaching mode normally locks EN→TH subtitles (tutor text is already Thai),
    // but Watch & Listen Scene lines and English AI Conversation turns allow the toggle.
    final allowThaiSubtitleToggle =
        hasSceneDialogue || englishPrimaryWithThaiSubFlag;
    final showTranslationEffective =
        (lessonSubtitlesLocked && !allowThaiSubtitleToggle)
            ? false
            : chatState.showTranslation;
    final subtitleToggleEnabled =
        !lessonSubtitlesLocked || allowThaiSubtitleToggle;

    ref.listen(chatRoomProvider(widget.topicId), (previous, next) {
      if (!context.mounted) return;

      if (next.error != null && next.error != _lastShownError) {
        _lastShownError = next.error;
        final message = next.error!;
        final isDebugError = message.contains('\n');
        final showMicDialog =
            !kIsWeb && !isDebugError && isMicAccessError(message);
        AppErrorReporter.shown(
          showMicDialog
              ? 'mic'
              : next.sessionId == null
                  ? 'chat_start'
                  : 'chat_room',
          message: message,
        );
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (!context.mounted) return;
          if (showMicDialog) {
            await showMicBlockedDialog(
              context: context,
              locale: ref.read(contentLocaleProvider),
            );
            if (!context.mounted) return;
            _lastShownError = null;
            notifier.clearError();
            return;
          }
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(message),
              backgroundColor: AppColors.listeningRed,
              duration: Duration(seconds: isDebugError ? 20 : 8),
              behavior: SnackBarBehavior.floating,
              action: SnackBarAction(
                label: 'ปิด',
                textColor: AppColors.white,
                onPressed: () {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  _lastShownError = null;
                  notifier.clearError();
                },
              ),
            ),
          );
        });
      }

      if (next.ttsDebugMessage != null &&
          next.ttsDebugMessage != _lastShownTtsError) {
        _lastShownTtsError = next.ttsDebugMessage;
        final message = next.ttsDebugMessage!;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(message),
              backgroundColor: AppColors.landingBrown,
              duration: const Duration(seconds: 12),
              behavior: SnackBarBehavior.floating,
              action: SnackBarAction(
                label: 'ปิด',
                textColor: AppColors.white,
                onPressed: () {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  _lastShownTtsError = null;
                  notifier.clearTtsDebugMessage();
                },
              ),
            ),
          );
        });
      }

      if (_navigatedToReport) return;

      final isIntro = IntroScript.isIntroTopic(widget.topicId);
      final isSimulation = isSimulationChatKey(widget.topicId);
      final isScenario = isScenarioChatKey(widget.topicId);
      final isLesson = isLessonChatKey(widget.topicId);
      final isFreeTalk = widget.topicId == AppConstants.freeTalkTopicId;

      // Free Talk: explicit report signal after server session end (stable 2nd+ runs).
      if (isFreeTalk && next.reportNavigationSessionId != null) {
        _navigatedToReport = true;
        final sessionId = next.reportNavigationSessionId!;
        notifier.logFreeTalkCompleted();
        ref.invalidate(userProfileProvider);
        unawaited(_openMissionReport(sessionId));
        return;
      }

      if (next.sessionId == null) {
        // Without a session there is nothing to end: carry on.
        if (isIntro && widget.onBeach && next.introSessionComplete) {
          _finishBeachHello(notifier);
        }
        return;
      }
      final shouldEndIntro =
          isIntro && (next.introSessionComplete || next.isSessionExpired);
      final shouldEndSimulation =
          isSimulation && next.simulationSessionComplete;
      final shouldEndScenario = isScenario && next.simulationSessionComplete;
      final shouldEndLesson = isLesson && next.simulationSessionComplete;
      final shouldEndDaily = !isIntro &&
          !isSimulation &&
          !isScenario &&
          !isLesson &&
          !isFreeTalk &&
          next.isSessionExpired;

      if (!shouldEndIntro &&
          !shouldEndDaily &&
          !shouldEndSimulation &&
          !shouldEndScenario &&
          !shouldEndLesson) {
        return;
      }

      _navigatedToReport = true;
      final sessionId = next.sessionId!;

      if (shouldEndSimulation) {
        notifier.logMissionCompleted();
      }

      if (shouldEndScenario) {
        notifier.logScenarioCompleted();
      }

      if (shouldEndLesson) {
        final lessonId = lessonIdFromChatKey(widget.topicId);
        if (lessonId != null) {
          final lessonElapsed =
              ref.read(lessonSessionTrackerProvider).elapsedSec;
          ref.read(uiV2LessonStatsProvider.notifier).state =
              captureUiV2LessonStats(
            lessonId: lessonId,
            history: next.conversationHistory,
            elapsedSec:
                lessonElapsed > 0 ? lessonElapsed : notifier.lessonElapsedSec,
            spokenFallback: notifier.lessonSpokenTurnCount,
            assessmentTiers: notifier.lessonAssessmentTiers,
          );
        }
        notifier.logLessonCompleted();
      }

      if (shouldEndDaily || shouldEndSimulation || shouldEndScenario) {
        ref.invalidate(userProfileProvider);
      }

      if (isIntro) {
        unawaited(_endAndPrefetchIntroReport(notifier, sessionId));
        return;
      }

      if (shouldEndScenario) {
        unawaited(_stopChatBgm());
        if (isPlacement) {
          unawaited(_endOnboardingPlacement(notifier));
        } else {
          unawaited(_endAndPrefetchReport(notifier, sessionId));
        }
        return;
      }

      if (shouldEndLesson) {
        unawaited(_stopChatBgm());
        ref.read(pendingLessonSessionIdProvider.notifier).state = sessionId;
        final lessonId = lessonIdFromChatKey(widget.topicId);
        if (!context.mounted) return;
        if (lessonId != null) {
          // Pronunciation: drill first, then rating (once) right before result.
          if (LessonBriefings.isPronunciationLessonId(lessonId)) {
            context.go('/learn/lesson/$lessonId/vocab-drill');
            return;
          }
          final prefs = ref.read(sharedPreferencesProvider);
          context.go(
            lessonRatingOrResultLocation(
              prefs: prefs,
              lessonId: lessonId,
              sessionId: sessionId,
            ),
          );
        } else {
          goLearnBasics(context);
        }
        return;
      }

      unawaited(_endAndPrefetchReport(notifier, sessionId));
    });

    final film = _film;
    if (chatState.isLoading && film != null) {
      return ConversationFilmLoading(film: film);
    }
    // The hello talk starts without waiting for its session.
    if (widget.onBeach &&
        (isIntro ? chatState.isLoading : chatState.sessionId == null)) {
      return PopScope(
        canPop: false,
        child: Scaffold(
          body: BeachFrame(
            // The water stays until the room is behind it.
            drain: chatState.error != null,
            builder: (context) => Stack(
              fit: StackFit.expand,
              children: [
                BeachTeacher(screen: MediaQuery.sizeOf(context)),
                if (chatState.error == null)
                  const ConversationLoadingPill()
                else
                  BeachTestError(
                    onRetry: _startBeachTest,
                    onBasics: () => _leaveBeach(BeachStart.basics),
                  ),
              ],
            ),
          ),
        ),
      );
    }
    if (chatState.isLoading) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const BananaBounceLoading(size: 120),
                      const SizedBox(height: AppSpacing.lg),
                      const Text('กำลังเตรียมห้องสนทนา...'),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'อาจใช้เวลาสักครู่',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              if (kDebugMode)
                _ChatRoomInitDebugPanel(
                  topicId: widget.topicId,
                  state: chatState,
                ),
            ],
          ),
        ),
      );
    }

    if (chatState.error != null && chatState.sessionId == null) {
      return Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'เริ่มภารกิจไม่สำเร็จ',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  chatState.error!,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton(
                  onPressed: () {
                    final retryKey =
                        DateTime.now().millisecondsSinceEpoch.toString();
                    ref
                        .read(chatRoomProvider(widget.topicId).notifier)
                        .startSession(
                          retryKey,
                          placementEntrySource:
                              OnboardingV2Routes.placementEntrySource(
                            fromDebug: widget.fromDebug,
                            fromGrowth: widget.fromGrowth,
                            fromOnboarding: widget.fromOnboarding,
                          ),
                        );
                  },
                  child: const Text('ลองอีกครั้ง'),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  onPressed: () => context.go('/missions'),
                  child: const Text('กลับหน้าภารกิจ'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final roleplayStart = isRoleplayStartContinueTurn(
      roleplayIntro: chatState.roleplayIntro,
      expectsUserSpeech: chatState.expectsUserSpeech,
      aiText: chatState.currentTurn?.textEn,
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || chatState.isEndingSession || chatState.isFetchingReport)
          return;
        if ((widget.onBeach && !isIntro) || _shortTest) {
          unawaited(_confirmBeachLeave(notifier));
          return;
        }
        if (_film != null && chatState.sessionId != null) {
          unawaited(_confirmFilmLeave(notifier));
          return;
        }
        _leaveChatRoom(isIntro);
      },
      child: Scaffold(
        backgroundColor:
            uiV2Lesson ? const Color(0xFFFFFBF3) : AppColors.chatPageBackground,
        body: Stack(
          children: [
            if (widget.onBeach)
              Positioned.fill(
                child: BeachFrame(
                  builder: (context) => Stack(
                    fit: StackFit.expand,
                    children: isIntro
                        ? _beachHello(context, chatState, notifier)
                        : _beachRoom(context, chatState, notifier),
                  ),
                ),
              )
            else if (film != null)
              Positioned.fill(
                child: FilmPhoneFrame(
                  builder: (context) => Stack(
                    fit: StackFit.expand,
                    children: _filmRoom(context, film, chatState, notifier),
                  ),
                ),
              )
            else
            SafeArea(
              child: Column(
                children: [
                  ChatSceneHeader(
                    v2: uiV2Lesson,
                    speedLabel: isLesson
                        ? ref.watch(voiceSpeedProvider).chipLabel
                        : null,
                    onSpeedTap: isLesson
                        ? () {
                            final next = ref
                                .read(voiceSpeedProvider)
                                .nextLessonChipSpeed;
                            unawaited(
                              ref
                                  .read(voiceSpeedProvider.notifier)
                                  .setSpeed(next),
                            );
                          }
                        : null,
                    missionTitle: uiV2Lesson && !isIntro
                        ? _uiV2LessonTitle(lessonIdForUi)
                        : _missionTitle(
                            isIntro: isIntro,
                            isSimulation: isSimulation,
                            isScenario: isScenario,
                            isLesson: isLesson,
                            chatState: chatState,
                          ),
                    remainingTime:
                        (isIntro || isSimulation || isLesson || isScenario)
                            ? null
                            : chatState.remainingTime,
                    turnLabel: showDebugLogs &&
                            isSimulation &&
                            chatState.maxTurns > 0
                        ? 'รอบ ${chatState.simulationCurrentTurn}/${chatState.maxTurns}'
                        : null,
                    checkpointLabel: showDebugLogs &&
                            isSimulation &&
                            chatState.checkpointStates.isNotEmpty
                        ? '${chatState.completedCheckpointCount}/${chatState.checkpointStates.length}'
                        : null,
                    isEndingSession: chatState.isEndingSession,
                    endSessionLabel: isLesson || uiV2Lesson
                        ? (uiV2Lesson
                            ? ContentLocaleResolver.uiV2Leave(
                                ref.read(contentLocaleProvider),
                              )
                            : ContentLocaleResolver.lessonEndButton(
                                ref.read(contentLocaleProvider),
                              ))
                        : 'จบการสนทนา',
                    onHistoryTap: uiV2Lesson || chatState.isEndingSession
                        ? null
                        : () => _showChatHistorySheet(context, chatState),
                    onEndSession: isLesson
                        ? () => unawaited(_confirmLessonLeave(notifier))
                        : _shortTest
                            ? () => unawaited(_confirmBeachLeave(notifier))
                            : notifier.requestEndSession,
                    onMissionTap: isSimulation &&
                            chatState.simulationConfig != null &&
                            !chatState.isEndingSession
                        ? () => _showMissionSheet(context, chatState)
                        : null,
                  ),
                  if (showDebugLogs)
                    ValueListenableBuilder<String?>(
                      valueListenable: ref
                          .watch(audioPlaybackServiceProvider)
                          .debugAudioSource,
                      builder: (context, source, _) {
                        if (source == null || source.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        return Container(
                          width: double.infinity,
                          margin: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.xs,
                            AppSpacing.md,
                            0,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color:
                                AppColors.bananaYellow.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'เสียง: $source',
                            style: const TextStyle(
                              fontSize: 12,
                              fontFamily: 'monospace',
                            ),
                          ),
                        );
                      },
                    ),
                  if (isPlacement)
                    PlacementQuestionProgressBar(
                      step: _lessonTeachingProgressStep(
                            isLesson: false,
                            isScenario: true,
                            chatState: chatState,
                          ) ??
                          (chatState.isClosingTurn ||
                                  chatState.simulationSessionComplete
                              ? _lessonTeachingProgressMax(chatState)
                              : 1),
                      stepMax: _lessonTeachingProgressMax(chatState),
                      scores: chatState.progressScores,
                      debug: (widget.fromDebug || showDebugLogs)
                          ? chatState.placementDebug
                          : null,
                    )
                  else if (isScenario && chatState.scenarioConfig != null)
                    ScenarioGoalChipsRow(
                      scenario: chatState.scenarioConfig!,
                      checkpointStates: chatState.checkpointStates,
                      locale: ref.watch(contentLocaleProvider),
                      introAnswered: chatState.simulationCurrentTurn > 0,
                    ),
                  if (showDebugLogs &&
                      isSimulation &&
                      chatState.grammarTip != null)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: AppColors.bananaYellow.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Text(
                        chatState.grammarTip!,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  if (showDebugLogs &&
                      isFreeTalk &&
                      chatState.currentTurn?.suggestionDebug != null)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.xs,
                        AppSpacing.md,
                        0,
                      ),
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: AppColors.bananaYellow.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Text(
                        chatState.currentTurn!.suggestionDebug!.displayText,
                        style: const TextStyle(
                          fontSize: 11,
                          fontFamily: 'monospace',
                          height: 1.35,
                        ),
                      ),
                    ),
                  if (!sttConfigured && !useMock)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      color: AppColors.bananaYellow.withValues(alpha: 0.3),
                      child: const Text(
                        'รอโหลด Groq API key จาก backend — ตรวจสอบ GROQ_API_KEY ใน .env',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        const minTranscriptHeight = 270.0;
                        const minSceneHeight = 74.0;
                        const tabletSceneHeight = 300.0;
                        const tabletPlacementPictureHeight = 380.0;
                        const tabletContentWidth = 720.0;

                        final hasPlacementPicture = isPlacement &&
                            (chatState.turnVisual?.imageUrl
                                    ?.trim()
                                    .isNotEmpty ??
                                false);
                        final inset = useIPadLayout
                            ? ((constraints.maxWidth - tabletContentWidth) / 2)
                                .clamp(AppSpacing.sm, double.infinity)
                            : 0.0;
                        // Studio classroom canvas is 1084×680, inset 16px each side.
                        final v2SceneHeight = ((constraints.maxWidth -
                                    inset * 2 -
                                    AppSpacing.md * 2) *
                                680 /
                                1084)
                            .clamp(minSceneHeight, 420.0);
                        final phoneSceneHeight =
                            uiV2Lesson ? v2SceneHeight : 222.0;
                        final maxSceneHeight = uiV2Lesson
                            ? phoneSceneHeight
                            : switch ((useIPadLayout, hasPlacementPicture)) {
                                (true, true) => tabletPlacementPictureHeight,
                                (true, false) => tabletSceneHeight,
                                _ => phoneSceneHeight,
                              };
                        final leftover =
                            (constraints.maxHeight - minTranscriptHeight)
                                .clamp(minSceneHeight, double.infinity);
                        final sceneHeight =
                            leftover.clamp(minSceneHeight, maxSceneHeight);
                        final sceneTop = isPlacement && !useIPadLayout
                            ? (leftover - sceneHeight) / 2
                            : 0.0;

                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned(
                              top: sceneTop,
                              left: inset,
                              right: inset,
                              height: sceneHeight,
                              child: ChatSceneSection(
                                v2: uiV2Lesson,
                                placementTeacherMaxHeight:
                                    useIPadLayout && isPlacement
                                        ? tabletSceneHeight
                                        : null,
                                bannerAsset: _sceneBannerAsset(
                                  isIntro: isIntro,
                                  isSimulation: isSimulation,
                                  isScenario: isScenario,
                                  isLesson: isLesson,
                                  chatState: chatState,
                                ),
                                coverSimulationId: isSimulation
                                    ? simulationIdFromChatKey(widget.topicId)
                                    : null,
                                visual: chatState.turnVisual,
                                onReturnToTeacher: isScenario
                                    ? notifier.returnToTeacherVisual
                                    : null,
                                fallbackEmoji: _sceneFallbackEmoji(
                                  isSimulation: isSimulation,
                                  isLesson: isLesson,
                                  chatState: chatState,
                                ),
                                isSpeaking: chatState.characterState ==
                                    ChatCharacterState.speaking,
                                isPreparingTts: chatState.characterState ==
                                    ChatCharacterState.preparingSpeech,
                                roleplayIntro: chatState.roleplayIntro,
                                roleplayNpc: chatState.simulationSessionComplete
                                    ? null
                                    : chatState.roleplayNpc,
                                lessonProgressStep: isPlacement
                                    ? null
                                    : isIntro
                                        ? _introTeachingProgressStep(chatState)
                                        : _lessonTeachingProgressStep(
                                            isLesson: isLesson,
                                            isScenario: isScenario,
                                            chatState: chatState,
                                          ),
                                lessonProgressMax: isIntro
                                    ? 3
                                    : _lessonTeachingProgressMax(chatState),
                                progressScores: isPlacement
                                    ? null
                                    : chatState.progressScores,
                                placementDebug: isPlacement
                                    ? null
                                    : chatState.placementDebug,
                                heroBackgroundAsset: showTeacherAvatar &&
                                        AppConstants.freeTalkUseHeroBgImage
                                    ? teacherHeroBackgroundAsset
                                    : null,
                                animatedTeacher: uiV2Lesson
                                        ? Consumer(
                                            builder: (context, ref, _) {
                                              final sync = ref.watch(
                                                mouthSyncControllerProvider(
                                                  widget.topicId,
                                                ),
                                              );
                                              ChatTurn? teacherTurn;
                                              for (final turn in chatState
                                                  .conversationHistory
                                                  .reversed) {
                                                if (turn.speaker ==
                                                    ChatSpeaker.ai) {
                                                  teacherTurn = turn;
                                                  break;
                                                }
                                              }
                                              return UiV2TeacherRoom(
                                                characterState:
                                                    chatState.characterState,
                                                mouth: sync.snapshot.mouth,
                                                teacherTextEn:
                                                    teacherTurn?.textEn ?? '',
                                                teacherTextTh:
                                                    teacherTurn?.textTh,
                                                expectsUserSpeech:
                                                    chatState.expectsUserSpeech,
                                                assessmentTiers: isIntro
                                                    ? _introAnswerTiers(
                                                        chatState)
                                                    : ref
                                                        .read(
                                                          chatRoomProvider(
                                                            widget.topicId,
                                                          ).notifier,
                                                        )
                                                        .lessonAssessmentTiers,
                                              );
                                            },
                                          )
                                        : showTeacherAvatar
                                            ? Consumer(
                                                builder: (context, ref, _) {
                                                  final sync = ref.watch(
                                                    mouthSyncControllerProvider(
                                                      widget.topicId,
                                                    ),
                                                  );
                                                  return TeacherBananaAvatar(
                                                    controller: sync,
                                                    teacher: talkingTeacher,
                                                  );
                                                },
                                              )
                                            : null,
                                mouthSyncDebug: showTeacherAvatar &&
                                        showDebugLogs
                                    ? Consumer(
                                        builder: (context, ref, _) {
                                          final sync = ref.watch(
                                            mouthSyncControllerProvider(
                                              widget.topicId,
                                            ),
                                          );
                                          return MouthSyncDebugOverlay(
                                            snapshot: sync.snapshot,
                                            characterState:
                                                chatState.characterState.name,
                                            ttsMode: ttsMode.name,
                                            aiDebug:
                                                chatState.currentTurn?.aiDebug,
                                          );
                                        },
                                      )
                                    : null,
                              ),
                            ),
                            Positioned(
                              left: inset + AppSpacing.md,
                              right: inset + AppSpacing.md,
                              bottom: 0,
                              top: sceneTop + sceneHeight - AppSpacing.sm,
                              child: ChatTranscriptPanel(
                                turn: chatState.currentTurn,
                                showTranslation: showTranslationEffective,
                                timedCaptions:
                                    isIntro && chatState.currentTurn != null
                                        ? _introTimedCaptions(chatState)
                                        : null,
                                onReplay: notifier.replayCurrentTurn,
                                isSpeaking: chatState.characterState ==
                                    ChatCharacterState.speaking,
                                isPreparingTts: chatState.characterState ==
                                    ChatCharacterState.preparingSpeech,
                                isThinking: chatState.characterState ==
                                    ChatCharacterState.thinking,
                                isListening: chatState.characterState ==
                                        ChatCharacterState.listening ||
                                    chatState.characterState ==
                                        ChatCharacterState.preparingMic,
                                isProcessingSpeech: chatState.characterState ==
                                        ChatCharacterState.thinking &&
                                    chatState.lastTranscript == null &&
                                    chatState.expectsUserSpeech,
                                userTranscript: chatState.lastTranscript,
                                showTutorCategoryDebug:
                                    showDebugLogs && isLesson,
                                apiTurnNumber: chatState.simulationCurrentTurn,
                                isLessonComplete:
                                    chatState.simulationSessionComplete,
                                expectsUserSpeech: chatState.expectsUserSpeech,
                                speakerName: _speakerName(
                                  isSimulation: isSimulation,
                                  isScenario: isScenario,
                                  talkingTeacher: talkingTeacher,
                                ),
                                emojiSpeak: chatState.emojiSpeak,
                                emojiSpeakRevealed:
                                    chatState.emojiSpeakRevealed,
                                emojiSpeakNeedsRetry:
                                    chatState.emojiSpeakNeedsRetry,
                                emojiSpeakFailCount:
                                    chatState.emojiSpeakFailCount,
                                onRevealEmojiSpeak: chatState.isEndingSession
                                    ? null
                                    : notifier.revealEmojiSpeakAnswer,
                                emojiChoice: chatState.emojiChoice,
                                selectedEmojiChoiceIndex:
                                    chatState.selectedEmojiChoiceIndex,
                                onSelectEmojiChoice: chatState.isEndingSession
                                    ? null
                                    : notifier.selectEmojiChoice,
                                guidedSpeaking: chatState.guidedSpeaking,
                                revealedLessonAnswer:
                                    chatState.lessonAnswerRevealed
                                        ? chatState.revealableLessonAnswer
                                        : null,
                                roleplayIntro: chatState.roleplayIntro,
                                roleplayNpc: chatState.roleplayNpc,
                                cueText: isSimulation
                                    ? notifier.nextGoalCueTh
                                    : null,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  if (lessonTapOn)
                    LessonTapPanel(
                      key: ValueKey(
                        'lesson-tap-$tapLessonId-${chatState.simulationCurrentTurn}-$tapAnswer',
                      ),
                      lessonId: tapLessonId,
                      answer: tapAnswer,
                      options: [
                        for (final o
                            in chatState.guidedSpeaking?.options ?? const [])
                          o.speak,
                      ],
                      enabled: !chatState.isEndingSession &&
                          chatState.characterState !=
                              ChatCharacterState.thinking,
                      onSubmit: (text) {
                        unawaited(notifier.submitTappedAnswer(text));
                      },
                      onBackToSpeaking: () {
                        setState(() => _lessonTapOn = false);
                        unawaited(ref.read(analyticsServiceProvider).log(
                          'tap_mode_toggle',
                          {'screen': 'lesson', 'on': 'false'},
                        ));
                      },
                      onSkip:
                          chatState.canSkipTurn && !chatState.isEndingSession
                              ? () => unawaited(notifier.skipRepeatTurn())
                              : null,
                    )
                  else
                    SaviorButtonsRow(
                      onTapMode: lessonTapEligible && !chatState.isEndingSession
                          ? () {
                              setState(() => _lessonTapOn = true);
                              unawaited(ref.read(analyticsServiceProvider).log(
                                'tap_mode_toggle',
                                {'screen': 'lesson', 'on': 'true'},
                              ));
                            }
                          : null,
                      onHintsTap: chatState.isEndingSession
                          ? () {}
                          : () => _showHintsSheet(context, chatState, notifier),
                      showHintsButton: !isPronunciationLesson &&
                          (!isLesson ||
                              (chatState.roleplayNpc != null &&
                                  chatState.expectsUserSpeech &&
                                  chatState.revealableLessonAnswer == null)),
                      // Pronunciation is listen-and-repeat — no "คิดคำไม่ออก".
                      showRevealAnswerButton: !isPronunciationLesson &&
                          isLesson &&
                          chatState.expectsUserSpeech &&
                          chatState.revealableLessonAnswer != null,
                      onRevealAnswer:
                          isPronunciationLesson || chatState.isEndingSession
                              ? null
                              : notifier.revealLessonAnswer,
                      revealedAnswerLabel: (chatState.lessonAnswerRevealed ||
                              chatState.emojiSpeakRevealed)
                          ? chatState.revealableLessonAnswer
                          : null,
                      showTranslation: showTranslationEffective,
                      onSubtitleToggle: notifier.toggleTranslation,
                      subtitleToggleEnabled: subtitleToggleEnabled,
                      micState: chatState.characterState,
                      onMicStart: chatState.isEndingSession
                          ? () {}
                          : notifier.startListening,
                      onMicEnd: chatState.isEndingSession
                          ? () {}
                          : notifier.stopListening,
                      selectedHintLabel: chatState.selectedHint?.label,
                      expectsUserSpeech: chatState.expectsUserSpeech,
                      onContinue: chatState.isEndingSession
                          ? null
                          : notifier.continueWithoutSpeaking,
                      onSkip:
                          chatState.canSkipTurn && !chatState.isEndingSession
                              ? () => unawaited(notifier.skipRepeatTurn())
                              : null,
                      continueLabel: roleplayStart ? '🎭 เริ่ม Roleplay' : null,
                      continueColor:
                          roleplayStart ? RoleplayColors.purple : null,
                      continueHelperText: roleplayStart
                          ? 'พร้อมแล้วแตะเพื่อเริ่ม Roleplay'
                          : null,
                      isClosingTurn: chatState.isClosingTurn,
                      onEndLesson: chatState.isEndingSession
                          ? null
                          : notifier.endLessonNow,
                      closingLabel: isPlacement
                          ? 'ไปต่อ'
                          : isPronunciationLesson
                              ? 'ไปฝึกออกเสียง'
                              : (isSimulation ? 'ไปดูผลภารกิจ' : null),
                      closingHelperText: isPlacement
                          ? 'สอบครบแล้ว — แตะเพื่อดูผล'
                          : isPronunciationLesson
                              ? 'จบบทแล้ว — แตะเพื่อไปฝึกออกเสียงต่อ'
                              : (isSimulation
                                  ? 'ภารกิจจบแล้ว — แตะเพื่อดูผล'
                                  : null),
                      micNotice: chatState.micNotice,
                      v2: uiV2Lesson,
                    ),
                ],
              ),
            ),
            if (!widget.onBeach &&
                (chatState.isEndingSession || chatState.isFetchingReport))
              _SessionOverlay(
                message: chatState.isFetchingReport
                    ? (isIntro ? 'กำลังวิเคราะห์ผล...' : 'กำลังสรุป feedback')
                    : 'กำลังจบการสนทนา...',
              ),
            if (isIntro && !widget.onBeach)
              DebugSkipOnboardButton(
                beforeNavigate: () async {
                  await ref
                      .read(chatRoomProvider(widget.topicId).notifier)
                      .abandonSession();
                  ref.invalidate(chatRoomProvider(widget.topicId));
                },
              ),
          ],
        ),
      ),
    );
  }

  /// The film's character on the whole screen, with its own chat over it. A
  /// question's picture card moves the character aside.
  List<Widget> _filmRoom(
    BuildContext context,
    ConversationFilm film,
    ChatRoomState chatState,
    ChatRoomNotifier notifier,
  ) {
    final media = MediaQuery.of(context);
    return [
      FilmChatPicture(
        child: ChatSceneSection(
          fullBleed: true,
          v2: true,
          visual: chatState.turnVisual,
          onReturnToTeacher: notifier.returnToTeacherVisual,
          isSpeaking:
              chatState.characterState == ChatCharacterState.speaking,
          isPreparingTts:
              chatState.characterState == ChatCharacterState.preparingSpeech,
          animatedTeacher: Consumer(
            builder: (context, ref, _) => ConversationFilmRoom(
              film: film,
              screen: media.size,
              characterState: chatState.characterState,
              mouth: ref
                  .watch(mouthSyncControllerProvider(widget.topicId))
                  .snapshot
                  .mouth,
              replyText: chatState.currentTurn?.textEn ?? '',
              finished: chatState.simulationSessionComplete,
            ),
          ),
        ),
      ),
      Positioned.fill(
        child: FilmChatRoom(
          chat: chatState,
          goals: _filmGoals(chatState),
          cueTh: _filmCueTh(chatState, notifier),
          closingLabel: isSimulationChatKey(widget.topicId)
              ? 'ไปดูผลภารกิจ'
              : 'ดูผลสรุป',
          onLeave: () => unawaited(_confirmFilmLeave(notifier)),
          onReplay: notifier.replayCurrentTurn,
          hint: _filmHintAt == chatState.conversationHistory.length
              ? _filmHint
              : null,
          onHints: () => unawaited(_nextFilmHint(notifier)),
          onSubtitles: notifier.toggleTranslation,
          onMicStart: notifier.startListening,
          onMicEnd: notifier.stopListening,
          onContinue: notifier.continueWithoutSpeaking,
          onClose: notifier.endLessonNow,
          onSelectChoice: notifier.selectEmojiChoice,
          onGoals: chatState.simulationConfig == null ||
                  chatState.isEndingSession
              ? null
              : () => _showMissionSheet(context, chatState),
        ),
      ),
    ];
  }

  // ─── The level test on the boat ───────────────────────────────────────

  List<Widget> _beachRoom(
    BuildContext context,
    ChatRoomState chatState,
    ChatRoomNotifier notifier,
  ) {
    final size = MediaQuery.sizeOf(context);
    final max = _lessonTeachingProgressMax(chatState);
    final over = chatState.isClosingTurn || chatState.simulationSessionComplete;
    final step = over ? max : (chatState.progressTurn ?? 1) - 1;
    return [
      FilmChatPicture(
        child: ChatSceneSection(
          fullBleed: true,
          v2: true,
          visual: chatState.turnVisual,
          onReturnToTeacher: notifier.returnToTeacherVisual,
          isSpeaking: chatState.characterState == ChatCharacterState.speaking,
          isPreparingTts:
              chatState.characterState == ChatCharacterState.preparingSpeech,
          animatedTeacher: Consumer(
            builder: (context, ref, _) => BeachTeacher(
              screen: size,
              characterState: chatState.characterState,
              finished: over,
              aside: (chatState.turnVisual?.imageUrl ?? '').trim().isNotEmpty,
              scores: chatState.progressScores,
              opening: chatState.conversationHistory.length <= 1,
              mouth: ref
                  .watch(mouthSyncControllerProvider(widget.topicId))
                  .snapshot
                  .mouth,
            ),
          ),
        ),
      ),
      Positioned.fill(
        child: FilmChatRoom(
          chat: chatState,
          goals: const [],
          // The form asked for the name already: this one is for the voice.
          cueTh: chatState.conversationHistory.length == 1
              ? 'ลองบอกชื่อเป็นภาษาอังกฤษนะครับ'
              : null,
          test: FilmChatTest(
            progress: max <= 0 ? 0 : step / max,
            onSkip: chatState.canSkipTurn
                ? () => unawaited(notifier.skipRepeatTurn())
                : null,
          ),
          closingLabel: 'ดูผลเลย',
          onLeave: () => unawaited(_confirmBeachLeave(notifier)),
          onReplay: notifier.replayCurrentTurn,
          onHints: () {},
          onSubtitles: notifier.toggleTranslation,
          onMicStart: notifier.startListening,
          onMicEnd: notifier.stopListening,
          onContinue: notifier.continueWithoutSpeaking,
          onClose: notifier.endLessonNow,
          onSelectChoice: notifier.selectEmojiChoice,
        ),
      ),
    ];
  }

  /// The first words with Teacher Bee, on the same beach as the test.
  List<Widget> _beachHello(
    BuildContext context,
    ChatRoomState chatState,
    ChatRoomNotifier notifier,
  ) {
    final size = MediaQuery.sizeOf(context);
    final answers = beachAnswers(chatState);
    final turns = chatState.introUserTurnCount;
    return [
      FilmChatPicture(
        child: Consumer(
          builder: (context, ref, _) => BeachTeacher(
            screen: size,
            characterState: chatState.characterState,
            finished: chatState.introSessionComplete,
            // Whatever was said is a good start.
            scores: List.filled(answers, 2),
            opening: chatState.conversationHistory.length <= 1,
            mouth: ref
                .watch(mouthSyncControllerProvider(widget.topicId))
                .snapshot
                .mouth,
          ),
        ),
      ),
      Positioned.fill(
        child: BeachHelloWords(
          chat: chatState,
          builder: (context, chat) => FilmChatRoom(
            chat: chat,
            goals: const [],
            cueTh: switch (turns) {
              0 => 'พูดว่า Hello! ได้เลยครับ',
              1 => 'ลองบอกชื่อเป็นภาษาอังกฤษนะครับ',
              _ => null,
            },
            test: FilmChatTest.hello(
              progress: chatState.introSessionComplete
                  ? 1
                  : (turns / 2).clamp(0.0, 1.0),
            ),
            closingLabel: 'ไปกันเลย!',
            onLeave: () => _leaveChatRoom(true),
            onReplay: notifier.replayCurrentTurn,
            onHints: () {},
            onSubtitles: () {},
            onMicStart: notifier.startListening,
            onMicEnd: notifier.stopListening,
            onContinue: () {},
            onClose: () => _finishBeachHello(notifier),
            onSelectChoice: (_) {},
          ),
        ),
      ),
    ];
  }

  void _finishBeachHello(ChatRoomNotifier notifier) {
    if (_navigatedToReport) return;
    _navigatedToReport = true;
    unawaited(_stopChatBgm());
    final id = ref.read(chatRoomProvider(widget.topicId)).sessionId;
    if (id != null) {
      unawaited(_endAndPrefetchIntroReport(notifier, id));
      return;
    }
    context.go(
      Ov2NotifyScreen.askAfterPlacement(ref)
          ? '${OnboardingV2Routes.notify}?from=intro'
          : OnboardingV2Routes.ready,
    );
  }

  void _startBeachTest() {
    unawaited(ref.read(chatRoomProvider(widget.topicId).notifier).startSession(
          DateTime.now().millisecondsSinceEpoch.toString(),
          placementEntrySource: OnboardingV2Routes.placementEntrySource(
            fromDebug: widget.fromDebug,
            fromGrowth: false,
            fromOnboarding: true,
          ),
        ));
  }

  /// The level test inside the onboarding: leaving it gives the level so far.
  bool get _shortTest =>
      widget.fromOnboarding &&
      !widget.fromGrowth &&
      scenarioIdFromChatKey(widget.topicId) ==
          OnboardingV2Routes.placementScenarioId &&
      ref.read(onboardingV2Provider).beach;

  void _leaveBeach(BeachStart at) => context.go(at == BeachStart.result
      ? '${OnboardingV2Routes.beach}?at=result'
      : OnboardingV2Routes.helloNow());

  Future<void> _confirmBeachLeave(ChatRoomNotifier notifier) async {
    ChatRoomState chat() => ref.read(chatRoomProvider(widget.topicId));
    bool over() => chat().isClosingTurn || chat().simulationSessionComplete;
    if (chat().isEndingSession) return;
    if (over()) {
      notifier.endLessonNow();
      return;
    }
    if (!await confirmBeachLeave(context, beachAnswers(chat())) ||
        !mounted ||
        over()) {
      return;
    }
    _navigatedToReport = true;
    final answers = beachAnswers(chat());
    unawaited(OnboardingV2Actions.logStep(ref, 'beach_test_left_$answers'));
    final onboarding = ref.read(onboardingV2Provider.notifier);
    final result = await notifier.finishPlacementEarly();
    if (!mounted) return;
    unawaited(_stopChatBgm());
    final band = '${result?['publicResult'] ?? ''}'.trim();
    if (band.isNotEmpty) {
      onboarding.setPlacementResult(
        band,
        payload: {...result!, 'answeredEarly': answers},
      );
    } else {
      onboarding.clearPlacementResult();
    }
    // Someone who was promised a level hears when there is none after all.
    _leaveBeach(answers >= beachAnswersForLevel
        ? BeachStart.result
        : BeachStart.basics);
  }

  TurnVisualCue? _filmVisual;
  FilmChatHint? _filmHint;

  /// How long the talk was when the hint was asked for: the next line ends it.
  int _filmHintAt = -1;
  bool _filmHintLoading = false;

  /// First the words out of order, then the sentence.
  Future<void> _nextFilmHint(ChatRoomNotifier notifier) async {
    if (_filmHintLoading) return;
    final chat = ref.read(chatRoomProvider(widget.topicId));
    final at = chat.conversationHistory.length;
    if (_filmHintAt == at && _filmHint != null) {
      setState(() => _filmHint = _filmHint!.whole);
      return;
    }
    ref.read(analyticsServiceProvider).log(AnalyticsEvents.hintClicked);
    _filmHintLoading = true;
    final sentence = await _filmAnswer(chat, notifier);
    _filmHintLoading = false;
    if (!mounted ||
        ref.read(chatRoomProvider(widget.topicId)).conversationHistory.length !=
            at) {
      return;
    }
    if (sentence == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('โหลดคำใบ้ไม่ได้ ลองอีกครั้งนะ')),
      );
      return;
    }
    setState(() {
      _filmHint = FilmChatHint.first(sentence);
      _filmHintAt = at;
    });
  }

  /// A sentence that answers the question now asked.
  Future<String?> _filmAnswer(
    ChatRoomState chat,
    ChatRoomNotifier notifier,
  ) async {
    final sim = chat.simulationConfig;
    if (sim != null) {
      final lines = conversationExpectedHints(sim, chat.checkpointStates);
      return lines.isEmpty ? null : lines.last.sentenceEn;
    }
    final scenario = chat.scenarioConfig;
    if (scenario == null) return null;
    if (scenario.hasIntroBeat && chat.simulationCurrentTurn == 0) {
      return 'Yes, I am ready.';
    }
    // Only the server knows which question is open: a missed one is not asked
    // again. Its hint ids start with the goal's id.
    final hints = (await notifier.loadHints()).hints;
    for (final hint in hints) {
      final goal = scenario.successCriteria
          .indexWhere((id) => hint.id.startsWith('${id}_'));
      if (goal < 0 || goal >= scenario.goalHints.length) continue;
      final model = scenario.goalHints[goal].modelEn.trim();
      if (model.isNotEmpty) return model;
    }
    return null;
  }

  List<bool> _filmGoals(ChatRoomState chatState) {
    final scenario = chatState.scenarioConfig;
    final keys = scenario?.successCriteria ??
        chatState.simulationConfig?.successCriteria ??
        const <String>[];
    return [
      if (scenario?.hasIntroBeat ?? false) chatState.simulationCurrentTurn > 0,
      for (final key in keys) chatState.checkpointStates[key] == true,
    ];
  }

  /// Thai cue for what to say. The interviews are tests, where naming the
  /// answer would give it away: there only the first question gets one.
  String? _filmCueTh(ChatRoomState chatState, ChatRoomNotifier notifier) {
    final scenario = chatState.scenarioConfig;
    if (scenario != null) {
      if (chatState.simulationCurrentTurn > 0) return null;
      return scenario.hasIntroBeat
          ? 'ตอบว่าพร้อมแล้ว'
          : scenario.goalsTh.firstOrNull;
    }
    final sim = chatState.simulationConfig;
    if (sim == null) return null;
    final authored = notifier.nextGoalCueTh;
    if (authored != null) return authored;
    final next = sim.successCriteria
        .indexWhere((key) => chatState.checkpointStates[key] != true);
    return next < 0 || next >= sim.goalsTh.length ? null : sim.goalsTh[next];
  }

  Future<void> _confirmFilmLeave(ChatRoomNotifier notifier) async {
    // The talk is over already: on to its summary.
    bool over() {
      final chat = ref.read(chatRoomProvider(widget.topicId));
      return chat.isClosingTurn || chat.simulationSessionComplete;
    }

    if (over()) {
      notifier.endLessonNow();
      return;
    }
    if (!await confirmFilmChatLeave(context) || !mounted || over()) return;
    // No summary and nothing sent: the node stays open on the path.
    _leaveChatRoom(false);
  }

  Future<void> _endAndPrefetchIntroReport(
    ChatRoomNotifier notifier,
    String sessionId,
  ) async {
    notifier.setFetchingReport(true);
    try {
      final result = await notifier.endSession();
      final introReport = result.introReport;
      if (introReport != null) {
        ref.read(pendingIntroReportProvider.notifier).state = introReport;
      }

      // The beach goes on without a report page.
      if (!widget.onBeach) {
        try {
          await ref
              .read(introReportProvider(sessionId).future)
              .timeout(const Duration(seconds: 15));
        } catch (_) {
          // Result screen will retry if prefetch fails.
        }
      }

      if (!context.mounted) return;
      if (widget.introForOnboardingV2) {
        if (ref.read(onboardingV2Provider).preview) {
          final name = _previewOriginalName;
          if (name != null && name.trim().isNotEmpty) {
            try {
              await ref
                  .read(userRepositoryProvider)
                  .syncProfile(displayName: name);
            } catch (_) {}
          }
          if (!context.mounted) return;
        }
        // Spoke with Teacher Bee: same notification moment as after placement.
        ref.read(pendingIntroReportProvider.notifier).state = null;
        context.go(
          Ov2NotifyScreen.askAfterPlacement(ref)
              ? '${OnboardingV2Routes.notify}?from=intro'
              : OnboardingV2Routes.ready,
        );
        return;
      }
      await markOnboardingCompleted(ref.read(sharedPreferencesProvider));
      if (!context.mounted) return;
      context.go('/intro-result/$sessionId');
    } finally {
      notifier.setFetchingReport(false);
    }
  }

  Future<void> _openMissionReport(String sessionId) async {
    final notifier = ref.read(chatRoomProvider(widget.topicId).notifier);
    notifier.setFetchingReport(true);
    try {
      try {
        await ref
            .read(missionResultProvider(sessionId).future)
            .timeout(const Duration(seconds: 15));
      } catch (_) {
        // Result screen will retry if prefetch fails.
      }

      if (!context.mounted) return;
      notifier.clearReportNavigation();
      goFeedbackPromptOrResult(
        context,
        ref,
        prefs: ref.read(sharedPreferencesProvider),
        contentId: _feedbackContentId(),
        resultPath: '/mission-result/$sessionId',
        sessionId: sessionId,
      );
    } finally {
      if (context.mounted) {
        notifier.setFetchingReport(false);
      }
    }
  }

  Future<void> _endOnboardingPlacement(ChatRoomNotifier notifier) async {
    final existing = ref.read(onboardingV2Provider);
    final fromChat = ref.read(chatRoomProvider(widget.topicId)).placementResult;
    if (fromChat != null &&
        (existing.placementPayload == null ||
            existing.placementPayload!.isEmpty)) {
      ref.read(onboardingV2Provider.notifier).setPlacementResult(
            '${fromChat['publicResult'] ?? existing.placementLevel ?? fromChat['resultLabel'] ?? 'Seed'}',
            payload: fromChat,
          );
    } else if (existing.placementLevel == null ||
        existing.placementLevel!.isEmpty) {
      final payload = existing.placementPayload;
      ref.read(onboardingV2Provider.notifier).setPlacementResult(
            '${payload?['publicResult'] ?? payload?['resultLabel'] ?? 'Seed'}',
            payload: payload,
          );
    }
    try {
      await ref.read(analyticsServiceProvider).log(
        AnalyticsEvents.placementTestCompleted,
        {
          AnalyticsParams.level:
              ref.read(onboardingV2Provider).placementLevel ?? '',
          AnalyticsParams.source: ref.read(onboardingV2Provider).version.key,
        },
      );
    } catch (_) {}
    try {
      await notifier.endSession();
    } catch (e) {
      debugPrint('onboarding placement end failed: $e');
    }
    if (!mounted) return;
    if (widget.onBeach) {
      _leaveBeach(BeachStart.result);
      return;
    }
    context.go(
      widget.fromDebug
          ? '${OnboardingV2Routes.placementResult}?from=debug'
          : widget.fromGrowth
              ? '${OnboardingV2Routes.placementResult}?from=growth'
              : OnboardingV2Routes.placementResult,
    );
  }

  Future<void> _endAndPrefetchReport(
    ChatRoomNotifier notifier,
    String sessionId,
  ) async {
    notifier.setFetchingReport(true);
    // The closing scene plays while the report is being made.
    final film = _film;
    final ending = film != null && film.ending
        ? showConversationFilmEnding(context, film)
        : null;
    try {
      await notifier.endSession();

      // Pre-warm the Riverpod provider cache so the result screen has data ready.
      try {
        await ref
            .read(missionResultProvider(sessionId).future)
            .timeout(const Duration(seconds: 15));
      } catch (_) {
        // Result screen will retry if prefetch fails.
      }
      await ending;

      if (!context.mounted) return;
      goFeedbackPromptOrResult(
        context,
        ref,
        prefs: ref.read(sharedPreferencesProvider),
        contentId: _feedbackContentId(),
        resultPath: '/mission-result/$sessionId',
        sessionId: sessionId,
      );
    } finally {
      notifier.setFetchingReport(false);
    }
  }

  List<TimedCaption>? _introTimedCaptions(ChatRoomState chatState) {
    final turn = chatState.currentTurn!;
    return IntroScript.timedCaptionsForTurnText(turn.textEn);
  }

  int? _introTeachingProgressStep(ChatRoomState chatState) {
    if (chatState.introSessionComplete) return 3;
    return (chatState.introUserTurnCount + 1).clamp(1, 3);
  }

  /// Teaching-only beat for the hero progress bar.
  /// Lessons with [progressMax] use API Core Flow beats (retry/soft-teach skipped).
  /// Around Town never uses session maxTurns (that ceiling made coffee look 4/24).
  int _lessonTeachingProgressMax(ChatRoomState chatState) {
    final isPlacement = scenarioIdFromChatKey(widget.topicId) ==
        OnboardingV2Routes.placementScenarioId;
    final scores = chatState.progressScores;
    if (scores != null && scores.isNotEmpty) return scores.length;
    if (isPlacement) return chatState.progressMax ?? 20;
    final progressMax = chatState.progressMax;
    if (progressMax != null && progressMax > 0) return progressMax;
    final aroundTown = aroundTownProgressMaxFor(
      lessonIdFromChatKey(widget.topicId),
    );
    if (aroundTown != null) return aroundTown;
    final max = chatState.maxTurns;
    return max > 0 ? max : 8;
  }

  int? _lessonTeachingProgressStep({
    required bool isLesson,
    required bool isScenario,
    required ChatRoomState chatState,
  }) {
    final isPlacement = isScenario &&
        (scenarioIdFromChatKey(widget.topicId) ==
                OnboardingV2Routes.placementScenarioId ||
            chatState.progressScores != null);
    if ((!isLesson && !isPlacement) || chatState.simulationSessionComplete) {
      return null;
    }
    final progressMax = _lessonTeachingProgressMax(chatState);
    // Celebrate / lesson-complete beat — fill the bar (don't stay mid-roleplay).
    if (chatState.isClosingTurn) return progressMax;

    final apiProgressMax = chatState.progressMax ?? (isPlacement ? 20 : null);
    if (apiProgressMax != null && apiProgressMax > 0) {
      final scoredCount =
          chatState.progressScores?.where((score) => score != null).length ?? 0;
      final step = chatState.progressTurn ??
          (scoredCount < progressMax ? scoredCount + 1 : progressMax);
      return (step <= 0 ? 1 : step).clamp(1, progressMax);
    }

    final inActiveRoleplay =
        chatState.roleplayNpc != null && chatState.roleplayIntro == null;
    final aroundTownMax = aroundTownProgressMaxFor(
      lessonIdFromChatKey(widget.topicId),
    );
    if (aroundTownMax != null) {
      return aroundTownFallbackProgressStep(
        progressMax: aroundTownMax,
        currentTurn: chatState.simulationCurrentTurn,
        extraTurns: chatState.roleplayProgressExtraTurns,
        isClosingTurn: chatState.isClosingTurn,
        hasRoleplayIntro: chatState.roleplayIntro != null,
        inActiveRoleplay: inActiveRoleplay,
      );
    }

    if (inActiveRoleplay) return null;
    final raw = chatState.simulationCurrentTurn;
    final compressed = raw - chatState.roleplayProgressExtraTurns;
    return (compressed <= 0 ? 1 : compressed).clamp(1, progressMax);
  }

  /// The hello is never scored: every spoken answer gets a happy Teacher B.
  List<String> _introAnswerTiers(ChatRoomState chatState) => [
        for (final turn in chatState.conversationHistory)
          if (turn.speaker == ChatSpeaker.user && turn.textEn.trim().isNotEmpty)
            'correct',
      ];

  String _uiV2LessonTitle(String? lessonId) {
    final locale = ref.read(contentLocaleProvider);
    if (lessonId == null) return '👋';
    final title = LearnChapters.lessonTitleFor(lessonId, locale);
    final emoji = LessonBriefings.byId(lessonId)?.emoji ?? '👋';
    return '$emoji $title';
  }

  String _missionTitle({
    required bool isIntro,
    required bool isSimulation,
    required bool isScenario,
    required bool isLesson,
    required ChatRoomState chatState,
  }) {
    if (isIntro) return 'แนะนำตัว 👋';
    if (widget.topicId == AppConstants.freeTalkTopicId) {
      final locale = ref.read(contentLocaleProvider);
      return ContentLocaleResolver.freeTalkChatTitle(locale);
    }
    if (isSimulation) {
      final simulation = chatState.simulationConfig?.withBriefing;
      if (simulation != null) {
        return '${simulation.displayMissionTitle} ${simulation.bannerEmoji}';
      }
    }
    if (isScenario) {
      final scenario = chatState.scenarioConfig;
      if (scenario != null) {
        final locale = ref.read(contentLocaleProvider);
        final en = ContentLocaleResolver.isEnglish(locale);
        return '${en ? scenario.titleEn : scenario.titleTh} 🎓';
      }
    }
    if (isLesson) {
      final lessonId = lessonIdFromChatKey(widget.topicId);
      if (lessonId != null) {
        final briefing = LessonBriefings.byId(lessonId);
        if (briefing != null) {
          final locale = ref.read(contentLocaleProvider);
          final title = LearnChapters.lessonTitleFor(lessonId, locale);
          return '${briefing.emoji} $title';
        }
      }
    }
    return 'บทสนทนา 💬';
  }

  /// Header name for the AI speaker. Missions use their in-fiction character
  /// (e.g. Mia, Sam); English lessons use T. John / T. Minnie; Thai lessons /
  /// free talk stay as Teacher B (null → ครูพี่บี).
  String? _speakerName({
    required bool isSimulation,
    required bool isScenario,
    required LessonTalkingTeacher talkingTeacher,
  }) {
    if (isScenario || talkingTeacher.isEnglishNative) {
      return talkingTeacher.displayName;
    }
    if (!isSimulation) return null;
    final simulationId = simulationIdFromChatKey(widget.topicId);
    if (simulationId == null) return null;
    return SimulationBriefings.speakerNameFor(simulationId);
  }

  String _feedbackContentId() {
    if (widget.topicId == AppConstants.freeTalkTopicId) {
      return AppConstants.freeTalkTopicId;
    }
    return simulationIdFromChatKey(widget.topicId) ?? widget.topicId;
  }

  String _teacherHeroBackgroundAsset({
    required bool isFreeTalk,
    required bool isIntro,
    required bool isLesson,
    required bool isScenario,
  }) {
    if (isScenario) {
      final scenarioId = scenarioIdFromChatKey(widget.topicId);
      if (scenarioId == 'a2_c08n10') {
        return AppConstants.scenarioNinaBgAsset;
      }
      if (scenarioId == 'final_interview_minnie') {
        return AppConstants.scenarioMinnieBgAsset;
      }
      return AppConstants.scenarioRooftopBgAsset;
    }
    if (isIntro && ref.read(uiVersionProvider) == UiVersion.v2) {
      return 'assets/images/ui_v2/classroom-idle.png';
    }
    if (isFreeTalk || isIntro) return AppConstants.freeTalkHeroBgAsset;
    if (isLesson) {
      final lessonId = lessonIdFromChatKey(widget.topicId);
      if (lessonId != null &&
          uiV2LessonApplies(
            version: ref.read(uiVersionProvider),
            lessonId: lessonId,
            path: uiV2OwningPath(
              lessonId,
              foundation: ref.read(foundationV2PathProvider).valueOrNull,
              adventure: ref.read(adventureA2PathProvider).valueOrNull,
            ),
          )) {
        return 'assets/images/ui_v2/classroom-idle.png';
      }
      final custom = lessonId != null
          ? LessonBriefings.sceneHeroBgAssetFor(lessonId)
          : null;
      if (custom != null) return custom;
    }
    return AppConstants.lessonClassroomBgAsset;
  }

  String? _sceneBannerAsset({
    required bool isIntro,
    required bool isSimulation,
    required bool isScenario,
    required bool isLesson,
    required ChatRoomState chatState,
  }) {
    if (isIntro) {
      return ref.read(uiVersionProvider) == UiVersion.v2
          ? 'assets/images/ui_v2/classroom-idle.png'
          : AppConstants.onboardingBannerAsset;
    }
    if (widget.topicId == AppConstants.freeTalkTopicId) {
      return AppConstants.freeTalkCoverAsset;
    }
    if (isLesson) {
      final lessonId = lessonIdFromChatKey(widget.topicId);
      if (lessonId != null &&
          uiV2LessonApplies(
            version: ref.read(uiVersionProvider),
            lessonId: lessonId,
            path: uiV2OwningPath(
              lessonId,
              foundation: ref.read(foundationV2PathProvider).valueOrNull,
              adventure: ref.read(adventureA2PathProvider).valueOrNull,
            ),
          )) {
        return 'assets/images/ui_v2/classroom-idle.png';
      }
      return lessonId != null ? LessonBriefings.coverAssetFor(lessonId) : null;
    }
    if (isScenario) return null;
    if (!isSimulation) return null;
    return chatState.simulationConfig?.bannerAsset;
  }

  String _sceneFallbackEmoji({
    required bool isSimulation,
    required bool isLesson,
    required ChatRoomState chatState,
  }) {
    if (widget.topicId == AppConstants.freeTalkTopicId) return '💬';
    if (isLesson) {
      final lessonId = lessonIdFromChatKey(widget.topicId);
      return LessonBriefings.byId(lessonId ?? '')?.emoji ?? '👋';
    }
    if (isSimulation) {
      return chatState.simulationConfig?.bannerEmoji ?? '🍌';
    }
    return '👋';
  }

  Future<void> _confirmLessonLeave(ChatRoomNotifier notifier) async {
    final chatState = ref.read(chatRoomProvider(widget.topicId));
    if (chatState.isEndingSession || chatState.sessionId == null) {
      return;
    }
    final choice = await showLessonLeaveSheet(
      context: context,
      locale: ref.read(contentLocaleProvider),
    );
    if (!mounted || choice == null || choice == LessonLeaveChoice.stay) {
      return;
    }
    if (choice == LessonLeaveChoice.understood) {
      // "I already know this" = finished: the path must move past it.
      // Mark locally right away too, so the map never waits on the API.
      final lessonId = lessonIdFromChatKey(widget.topicId);
      if (lessonId != null) markLearnPathNodeCompleted(lessonId);
      ref.read(pendingSkipLessonCelebrationProvider.notifier).state = true;
      notifier.requestEndSession(markComplete: true);
      return;
    }
    _leaveChatRoom(false);
  }

  void _leaveChatRoom(bool isIntro) {
    final notifier = ref.read(chatRoomProvider(widget.topicId).notifier);
    final isSimulation = isSimulationChatKey(widget.topicId);
    final isScenario = isScenarioChatKey(widget.topicId);
    final isLesson = isLessonChatKey(widget.topicId);
    final isFreeTalk = widget.topicId == AppConstants.freeTalkTopicId;
    // Ensure audio is fully stopped before navigating away.
    unawaited(() async {
      if (isSimulation) {
        notifier.logMissionAbandoned();
      }
      if (isScenario) {
        notifier.logScenarioAbandoned();
      }
      if (isLesson) {
        notifier.logLessonAbandoned();
      }
      if (isFreeTalk) {
        notifier.logFreeTalkAbandoned();
      }
      // Block BGM restart from late TTS onComplete, then stop and abandon.
      notifier.suppressChatBgm();
      Future<void> quiet() async {
        if (_usesChatBgm) await _stopChatBgm();
        await notifier.abandonSession();
        if (_usesChatBgm) await _stopChatBgm();
      }

      // Sound that never answers must not keep the learner in the room.
      if (_film != null) {
        await quiet().timeout(const Duration(seconds: 1), onTimeout: () {});
        if (!mounted) return;
      } else {
        await quiet();
      }
      ref.invalidate(chatRoomProvider(widget.topicId));
      if (!context.mounted) return;
      if (isIntro) {
        ref.read(pendingIntroReportProvider.notifier).state = null;
        // Left the hello chat during onboarding v2: carry on to Ready.
        context.go(
          widget.introForOnboardingV2 ? OnboardingV2Routes.ready : '/welcome',
        );
        return;
      }
      if (isLesson) {
        final lessonId = lessonIdFromChatKey(widget.topicId);
        if (lessonId != null) {
          goLearnChapterForLesson(context, lessonId);
        } else {
          goLearnBasics(context);
        }
        return;
      }
      if (isFreeTalk) {
        context.go('/learn/free-talk');
        return;
      }
      if (isSimulation) {
        if (_film != null) {
          goLearnBasics(context);
          return;
        }
        context.go('/missions');
        return;
      }
      if (isScenario) {
        if (widget.fromDebug) {
          context.go('/settings');
        } else if (widget.fromGrowth) {
          context.go('/journey');
        } else {
          goLearnBasics(context);
        }
        return;
      }
      context.go('/train');
    }());
  }

  Future<void> _showChatHistorySheet(
    BuildContext context,
    ChatRoomState state,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => ChatHistorySheet(turns: state.conversationHistory),
    );
  }

  Future<void> _showMissionSheet(
    BuildContext context,
    ChatRoomState state,
  ) async {
    final simulation = state.simulationConfig;
    if (simulation == null) return;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => MissionBottomSheet(
        simulation: simulation,
        checkpointStates: state.checkpointStates,
      ),
    );
  }

  Future<void> _showHintsSheet(
    BuildContext context,
    ChatRoomState state,
    ChatRoomNotifier notifier,
  ) async {
    ref.read(analyticsServiceProvider).log(AnalyticsEvents.hintClicked);

    // Open immediately; the sheet shows a skeleton while it loads hints.
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => HintBottomSheet(
        topicId: widget.topicId,
        selectedHint: state.selectedHint,
        onSelect: (hint) {
          Navigator.pop(sheetContext);
          notifier.selectHint(hint);
        },
      ),
    );
  }
}

class _SessionOverlay extends StatelessWidget {
  const _SessionOverlay({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: ColoredBox(
        color: AppColors.charcoal.withValues(alpha: 0.35),
        child: Center(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.lg,
            ),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 32,
                  height: 32,
                  child: CircularProgressIndicator(strokeWidth: 3),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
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

/// Visible only in debug builds while the chat room is opening.
class _ChatRoomInitDebugPanel extends StatefulWidget {
  const _ChatRoomInitDebugPanel({
    required this.topicId,
    required this.state,
  });

  final String topicId;
  final ChatRoomState state;

  @override
  State<_ChatRoomInitDebugPanel> createState() =>
      _ChatRoomInitDebugPanelState();
}

class _ChatRoomInitDebugPanelState extends State<_ChatRoomInitDebugPanel> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final started = widget.state.initStartedAt;
    final elapsed =
        started == null ? Duration.zero : DateTime.now().difference(started);
    final elapsedLabel =
        '${elapsed.inSeconds}.${(elapsed.inMilliseconds % 1000).toString().padLeft(3, '0')}s';
    final logText = widget.state.initDebugLog.isEmpty
        ? '(no steps yet)'
        : widget.state.initDebugLog.join('\n');
    final summary = StringBuffer()
      ..writeln('phase: ${widget.state.initDebugPhase}')
      ..writeln('elapsed: $elapsedLabel')
      ..writeln('topicId: ${widget.topicId}')
      ..writeln('api: ${ApiConfig.baseUrl}')
      ..writeln('receiveTimeout: ${ApiConfig.receiveTimeoutMs}ms')
      ..writeln('---')
      ..write(logText);

    return Material(
      color: const Color(0xFF1E1E1E),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 240),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 8, 4),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'DEBUG · chat room init',
                        style: TextStyle(
                          color: Color(0xFFFFD54F),
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(text: summary.toString()),
                        );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Copied init debug log'),
                            duration: Duration(seconds: 1),
                          ),
                        );
                      },
                      child: const Text(
                        'Copy',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: SelectableText(
                    summary.toString(),
                    style: const TextStyle(
                      color: Color(0xFFE0E0E0),
                      fontSize: 11,
                      height: 1.35,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
