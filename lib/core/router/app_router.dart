import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/entities.dart';
import '../constants/app_constants.dart';
import '../services/named_sentence_speech.dart';
import '../constants/session_routing.dart';
import '../theme/app_colors.dart';
import 'minigame_result_transition.dart';
import '../../features/clips/clips_access.dart';
import '../../features/conversation_films/conversation_film.dart';
import '../../features/conversation_films/film_page.dart';
import '../../features/conversation_opening/conversation_play_screen.dart';
import '../../features/conversation_opening/conversation_start_popup.dart';
import '../../features/time_hop/presentation/time_hop_screen.dart';
import '../../features/subscription/presentation/pro_game_gate.dart';
import '../../features/clips/domain/clip_models.dart';
import '../../features/clips/presentation/clip_player_screen.dart';
import '../../features/clips/presentation/clips_tab_screen.dart';
import '../../features/series_missions/presentation/series_mission_list_screen.dart';
import '../../features/english_level_survey/domain/english_level_landing.dart';
import '../../features/chat_room/domain/intro_script.dart';
import '../../features/chat_room/presentation/chat_room_screen.dart';
import '../../features/chat_room/presentation/mic_permission_screen.dart';
import '../../features/mission_result/presentation/mission_result_screen.dart';
import '../../features/intro_result/presentation/intro_result_screen.dart';
import '../../features/journey/presentation/journey_screen.dart';
import '../../features/journey/presentation/mission_details_screen.dart';
import '../../features/journey/presentation/me_stats_screen.dart';
import '../../features/journey/presentation/recent_activity_screen.dart';
import '../../features/journey/presentation/achievements_screen.dart';
import '../../features/gem_shop/presentation/gem_shop_app_icon_screen.dart';
import '../../features/gem_shop/presentation/gem_shop_screen.dart';
import '../../features/landing/presentation/landing_screen.dart';
import '../../features/maintenance/presentation/maintenance_screen.dart';
import '../../features/mission_intro/presentation/conversation_cutscene_screen.dart';
import '../../features/mission_intro/presentation/mission_intro_screen.dart';
import '../../core/services/maintenance_remote_config.dart';
import '../../features/notification_intro/presentation/notification_intro_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/english_level_survey/presentation/english_level_survey_screen.dart';
import '../../features/acquisition_source_survey/presentation/acquisition_source_survey_screen.dart';
import '../../features/about_you_survey/domain/about_you_survey_gate.dart';
import '../../features/about_you_survey/presentation/about_you_survey_screen.dart';
import '../../features/emoji_speak/presentation/emoji_speak_screen.dart';
import '../../features/emoji_speak/presentation/emoji_speak_result_screen.dart';
import '../../features/emoji_speak/presentation/emoji_speak_intro_screen.dart';
import '../../features/emoji_speak/presentation/emoji_speak_endless_screen.dart';
import '../../features/info_task/presentation/info_task_screen.dart';
import '../../features/listen_answer/presentation/listen_answer_screen.dart';
import '../../features/say_it_in_english/presentation/say_it_intro_screen.dart';
import '../../features/say_it_in_english/presentation/say_it_screen.dart';
import '../../features/say_it_in_english/presentation/say_it_result_screen.dart';
import '../../features/say_it_in_english/domain/say_it_result.dart';
import '../../features/say_it_in_english/domain/say_it_topics.dart';
import '../../features/describe_it/presentation/describe_it_screen.dart';
import '../../features/describe_it/presentation/describe_it_result_screen.dart';
import '../../features/describe_it/domain/describe_it_pools.dart';
import '../../features/describe_it/presentation/describe_it_intro_screen.dart';
import '../../features/describe_it/domain/describe_it_result.dart';
import '../../features/explain_it/presentation/explain_it_intro_screen.dart';
import '../../features/explain_it/presentation/explain_it_result_screen.dart';
import '../../features/explain_it/presentation/explain_it_screen.dart';
import '../../features/explain_it/domain/explain_it_result.dart';
import '../../features/explain_it/domain/explain_it_topics.dart';
import '../../features/emoji_speak/domain/emoji_speak_result.dart';
import '../../features/new_words/presentation/new_words_screen.dart';
import '../../features/speak_challenge/presentation/speak_challenge_screen.dart';
import '../../features/speak_challenge/presentation/speak_challenge_result_screen.dart';
import '../../features/speak_challenge/domain/speak_challenge_result.dart';
import '../../features/story_builder/presentation/story_builder_screen.dart';
import '../../features/story_builder/presentation/story_builder_result_screen.dart';
import '../../features/story_builder/domain/story_builder_result.dart';
import '../../features/whats_happen/presentation/whats_happen_screen.dart';
import '../../features/whats_happen/presentation/whats_happen_result_screen.dart';
import '../../features/whats_happen/domain/whats_happen_result.dart';
import '../../features/daily_speak/presentation/daily_speak_screen.dart';
import '../../features/daily_speak/presentation/daily_speak_result_screen.dart';
import '../../features/daily_speak/domain/daily_speak_sentence.dart';
import '../../features/word_choice/presentation/word_choice_screen.dart';
import '../../features/word_choice/presentation/word_choice_result_screen.dart';
import '../../features/word_choice/domain/word_choice_result.dart';
import '../../features/vocab_drill/presentation/vocab_drill_screen.dart';
import '../../features/vocab_drill/presentation/warmup_intro_screen.dart';
import '../../features/main_shell/presentation/main_shell_screen.dart';
import '../../features/mission/presentation/mission_screen_v1.dart';
import '../../features/conversation/presentation/conversation_screen.dart';
import '../../features/live_talk/live_talk_routes.dart';
import '../../features/live_talk/presentation/live_talk_create_screen.dart';
import '../../features/live_talk/presentation/live_talk_room_screen.dart';
import '../../features/live_talk/presentation/live_talk_rooms_screen.dart';
import '../../features/games/presentation/games_screen.dart';
import '../../features/settings/presentation/account_screen.dart';
import '../../features/settings/presentation/edit_profile_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/bug_report/presentation/bug_report_screen.dart';
import '../../features/bug_report/presentation/bug_ticket_thread_screen.dart';
import '../../features/bug_report/presentation/bug_tickets_screen.dart';
import '../../features/shop/presentation/debug_iap_preview_screen.dart';
import '../../features/ui_v2/presentation/ui_v2_celebration_preview_screen.dart';
import '../../features/ui_v2/presentation/ui_v2_teacher_compare_screen.dart';
import '../../features/lesson_rating/presentation/lesson_rating_screen.dart';
import '../../features/settings/presentation/store_rating_screen.dart';
import '../../features/streak/presentation/streak_screen.dart';
import '../../features/weekly_report/presentation/weekly_report_debug_screen.dart';
import '../../features/weekly_report/presentation/weekly_report_screen.dart';
import '../../features/train/presentation/train_screen.dart';
import '../../features/learn/presentation/learn_everyday_english_screen.dart';
import '../../features/learn/presentation/learn_pronunciation_screen.dart';
import '../../features/learn/presentation/learn_lesson_intro_screen.dart';
import '../../features/learn/presentation/learn_lesson_result_screen.dart';
import '../../features/learn/presentation/scenario_intro_screen.dart';
import '../../features/learn/domain/lesson_briefings.dart';
import '../../features/learn/domain/pronunciation_lessons.dart';
import '../../features/learn/presentation/free_talk_intro_screen.dart';
import '../../features/learn/presentation/skip_quiz/skip_quiz_result_screen.dart';
import '../../features/learn/data/skip_quiz_repository.dart';
import '../../features/minigames/domain/minigame_play_intro.dart';
import '../../features/minigames/presentation/minigame_play_intro_screen.dart';
import '../../features/referral/presentation/invite_friends_screen.dart';
import '../../features/referral/presentation/referral_code_screen.dart';
import '../../features/in_on_at/domain/in_on_at_item.dart';
import '../../features/in_on_at/presentation/in_on_at_hub_screen.dart';
import '../../features/in_on_at/presentation/in_on_at_learn_screen.dart';
import '../../features/in_on_at/presentation/in_on_at_play_screen.dart';
import '../../features/in_on_at/presentation/in_on_at_result_screen.dart';
import '../../features/in_on_at/presentation/in_on_at_start.dart'
    show inOnAtPathPassProvider;
import '../../features/speak_card/domain/speak_card_rules.dart';
import '../../features/speak_card/presentation/speak_card_hub_screen.dart';
import '../../features/speak_card/presentation/speak_card_play_screen.dart';
import '../../features/speak_card/presentation/speak_card_result_screen.dart';
import '../../features/speak_card/presentation/word_cards_review_screen.dart';
import '../../features/listen_drill/presentation/listen_drill_screen.dart';
import '../../features/story_talk/presentation/story_talk_screen.dart';
import '../../features/membership/domain/membership_catalog.dart';
import '../../features/membership/presentation/debug_membership_cards_screen.dart';
import '../../features/membership/presentation/early_bird_offer_screen.dart';
import '../../features/membership/presentation/early_bird_purchase_screen.dart';
import '../../features/membership/presentation/early_bird_reserved_screen.dart';
import '../../features/membership/presentation/membership_routes.dart';
import '../../features/membership/presentation/membership_sales_screen.dart';
import '../../features/membership/presentation/membership_theme.dart';
import '../../features/membership/presentation/pro_launch_offer_screen.dart';
import '../../features/onboarding_beach/beach_screen.dart';
import '../../features/onboarding_v2/domain/onboarding_version.dart';
import '../../features/onboarding_v2/presentation/onboarding_entry_gate.dart';
import '../../features/onboarding_v2/presentation/ov2_flow_screens.dart';
import '../../features/onboarding_v2/presentation/ov2_placement_screen.dart';
import '../../features/onboarding_v2/presentation/ov2_survey_screens.dart';
import '../../features/onboarding_v2/presentation/widgets/ov2_motion.dart';
import '../../features/ui_v2/presentation/ui_v2_rewards_screen.dart';
import '../../features/ui_v2/presentation/ui_v2_transitions.dart';

/// Root navigator — bottom sheets / dialogs from shell tabs should use this
/// so they appear above [MainShellScreen]'s bottom navigation bar.
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

GoRouter createAppRouter(SharedPreferences prefs) {
  final completed = isOnboardingCompleted(prefs);
  final webDebugPath =
      kIsWeb && Uri.base.path.startsWith('/debug/') ? Uri.base.path : null;

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: webDebugPath ??
        (completed ? postOnboardingHomeRoute(prefs) : '/welcome'),
    redirect: (context, state) {
      final path = state.uri.path;
      if (path.startsWith('/debug/')) return null;

      final completedNow = isOnboardingCompleted(prefs);
      final location = state.matchedLocation;

      if (!completedNow) {
        if (location == '/welcome' ||
            location.startsWith('/debug/') ||
            location.startsWith('/chat/') ||
            location.startsWith('/mic-permission') ||
            location.startsWith('/notification-intro') ||
            location.startsWith('/english-level-survey') ||
            location.startsWith('/about-you-survey') ||
            location.startsWith('/acquisition-source-survey') ||
            location.startsWith('/referral-code') ||
            OnboardingV2Routes.isV2(location) ||
            location.startsWith('/mission/') ||
            location.startsWith('/series/') ||
            location.startsWith('/journey/') ||
            location.startsWith('/mission-result/') ||
            location.startsWith('/streak/') ||
            location == '/streak-path' ||
            location.startsWith('/intro-result/')) {
          return null;
        }
        return '/welcome';
      }

      if (location == '/welcome' || location == '/') {
        return postOnboardingHomeRoute(prefs);
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/welcome',
        // v1 LandingScreen or onboarding v2 (Remote Config `onboarding_version`).
        builder: (context, state) => const OnboardingEntryGate(),
      ),
      GoRoute(
        path: OnboardingV2Routes.name,
        pageBuilder: (context, state) => ov2Page(
          key: state.pageKey,
          child: const Ov2NameScreen(),
        ),
      ),
      GoRoute(
        path: OnboardingV2Routes.aboutYou,
        pageBuilder: (context, state) => ov2Page(
          key: state.pageKey,
          child: const Ov2AboutYouScreen(),
        ),
      ),
      GoRoute(
        path: OnboardingV2Routes.source,
        pageBuilder: (context, state) => ov2Page(
          key: state.pageKey,
          child: const Ov2SourceScreen(),
        ),
      ),
      GoRoute(
        path: OnboardingV2Routes.mic,
        pageBuilder: (context, state) => ov2Page(
          key: state.pageKey,
          child: Ov2MicScreen(
            next: Ov2MicNext.values.asNameMap()[
                    state.uri.queryParameters['next']] ??
                Ov2MicNext.basics,
          ),
        ),
      ),
      GoRoute(
        path: OnboardingV2Routes.path,
        pageBuilder: (context, state) => ov2Page(
          key: state.pageKey,
          child: const Ov2PathScreen(),
        ),
      ),
      GoRoute(
        path: OnboardingV2Routes.placement,
        pageBuilder: (context, state) => ov2Page(
          key: state.pageKey,
          child: Ov2PlacementScreen(
            fromGrowth: state.uri.queryParameters['from'] == 'growth',
            fromDebug: state.uri.queryParameters['from'] == 'debug',
          ),
        ),
      ),
      GoRoute(
        path: OnboardingV2Routes.placementResult,
        pageBuilder: (context, state) => ov2Page(
          key: state.pageKey,
          child: Ov2PlacementResultScreen(
            fromGrowth: state.uri.queryParameters['from'] == 'growth',
            fromDebug: state.uri.queryParameters['from'] == 'debug',
          ),
        ),
      ),
      GoRoute(
        path: OnboardingV2Routes.notify,
        pageBuilder: (context, state) => ov2Page(
          key: state.pageKey,
          child: Ov2NotifyScreen(
            source: state.uri.queryParameters['from'] ?? 'lesson',
          ),
        ),
      ),
      GoRoute(
        path: OnboardingV2Routes.ready,
        pageBuilder: (context, state) => ov2Page(
          key: state.pageKey,
          child: const Ov2ReadyScreen(),
        ),
      ),
      GoRoute(
        path: OnboardingV2Routes.beach,
        pageBuilder: (context, state) {
          final start = BeachStart.values
                  .asNameMap()[state.uri.queryParameters['at']] ??
              BeachStart.beach;
          return (start == BeachStart.five || start == BeachStart.hello
              ? beachEntrancePage
              : beachPage)(state, BeachScreen(start: start));
        },
      ),
      GoRoute(
        path: OnboardingV2Routes.hello,
        pageBuilder: (context, state) {
          final sessionKey = state.uri.queryParameters['t'] ?? 'default';
          return beachPage(
            state,
            ChatRoomScreen(
              key: ValueKey('hello-$sessionKey'),
              topicId: IntroScript.topicId,
              launchKey: sessionKey,
              introForOnboardingV2: true,
              onBeach: true,
            ),
          );
        },
      ),
      GoRoute(
        path: OnboardingV2Routes.root,
        pageBuilder: (context, state) => ov2Page(
          key: state.pageKey,
          child: const Ov2LandingScreen(),
        ),
      ),
      GoRoute(
        path: '/debug/onboarding-v2',
        pageBuilder: (context, state) => ov2Page(
          key: state.pageKey,
          child: const Ov2LandingScreen(preview: true),
        ),
      ),

      /// Current flow (v2 screens + v3 notify after Teacher Bee).
      GoRoute(
        path: '/debug/onboarding-v3',
        pageBuilder: (context, state) => ov2Page(
          key: state.pageKey,
          child: const Ov2LandingScreen(preview: true),
        ),
      ),
      GoRoute(
        path: '/debug/onboarding-beach',
        pageBuilder: (context, state) => ov2Page(
          key: state.pageKey,
          child: const Ov2LandingScreen(preview: true, beach: true),
        ),
      ),
      GoRoute(
        path: '/debug/onboarding-v3/notify',
        pageBuilder: (context, state) => ov2Page(
          key: state.pageKey,
          child: const Ov2NotifyScreen(source: 'placement'),
        ),
      ),
      GoRoute(
        path: '/debug/welcome',
        builder: (context, state) => const LandingScreen(),
      ),
      GoRoute(
        path: '/gem-shop',
        builder: (context, state) => const GemShopScreen(),
      ),
      GoRoute(
        path: '/gem-shop/app-icon',
        builder: (context, state) => GemShopAppIconScreen(
          initialIconId: state.uri.queryParameters['icon'],
        ),
      ),
      GoRoute(
        path: '/debug/ui-v2-teacher',
        builder: (context, state) => const UiV2TeacherCompareScreen(),
      ),
      GoRoute(
        path: '/debug/ui-v2-celebration',
        builder: (context, state) => const UiV2CelebrationPreviewScreen(),
      ),
      GoRoute(
        path: '/debug/iap',
        builder: (context, state) => const DebugIapPreviewScreen(),
      ),
      GoRoute(
        path: '/debug/membership-cards',
        builder: (context, state) => const DebugMembershipCardsScreen(),
      ),
      GoRoute(
        path: '/debug/weekly-report',
        builder: (context, state) => WeeklyReportDebugScreen(
          stateId: state.uri.queryParameters['state'],
        ),
      ),
      GoRoute(
        path: '/weekly-report/:weekKey',
        builder: (context, state) => WeeklyReportScreen(
          weekKey: state.pathParameters['weekKey'] ?? '',
          source: state.uri.queryParameters['source'] ?? 'inbox',
        ),
      ),
      GoRoute(
        path: '/debug/streak',
        builder: (context, state) {
          final parsed = int.tryParse(state.uri.queryParameters['day'] ?? '');
          final day = (parsed ?? 1).clamp(1, 999).toInt();
          return StreakScreen(
            sessionId: 'debug_preview',
            previewStreakDays: day,
          );
        },
      ),
      GoRoute(
        path: '/streak-path',
        builder: (context, state) {
          final parsed = int.tryParse(state.uri.queryParameters['day'] ?? '');
          final day = (parsed ?? 1).clamp(1, 999).toInt();
          return StreakScreen(
            sessionId: 'path_preview',
            previewStreakDays: day,
          );
        },
      ),
      GoRoute(
        path: '/maintenance',
        builder: (context, state) => const MaintenanceScreen(
          status: MaintenanceStatus(
            enabled: true,
            title: '🚧 กำลังปรับปรุงอยู่',
            message: 'ครูพี่บีกำลังอัปเดตให้ดีขึ้น 🍌\n'
                'อีกไม่นานก็กลับมาฝึกภาษาอังกฤษกันได้แล้ว',
          ),
        ),
      ),
      StatefulShellRoute.indexedStack(
        pageBuilder: (context, state, navigationShell) {
          return NoTransitionPage<void>(
            child: MainShellScreen(navigationShell: navigationShell),
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/train',
                builder: (context, state) => const TrainScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/missions',
                builder: (context, state) => const ConversationScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/games',
                builder: (context, state) => const GamesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/journey',
                builder: (context, state) => const JourneyScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
          // Index 5: Clips tab (shown instead of Settings when enabled).
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: ClipRoutes.tab,
                builder: (context, state) => const ClipsTabScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/clips/:id',
        builder: (context, state) => ClipPlayerScreen(
          clipId: state.pathParameters['id'] ?? '',
          initialMode: ClipMode.parse(state.uri.queryParameters['mode']) ??
              ClipMode.watch,
        ),
      ),
      GoRoute(
        path: MembershipRoutes.offer,
        builder: (context, state) => EarlyBirdOfferScreen(
          source: state.uri.queryParameters['source'] ?? 'settings',
        ),
      ),
      GoRoute(
        path: MembershipRoutes.reserved,
        builder: (context, state) => const EarlyBirdReservedScreen(),
      ),
      GoRoute(
        path: MembershipRoutes.buy,
        builder: (context, state) => const EarlyBirdPurchaseScreen(),
      ),
      GoRoute(
        path: MembershipRoutes.proLaunch,
        builder: (context, state) => const ProLaunchOfferScreen(),
      ),
      GoRoute(
        path: MembershipRoutes.plans,
        builder: (context, state) {
          final q = state.uri.queryParameters;
          final initialPeriod = switch (q['period']) {
            'month1' => MembershipPeriod.month1,
            'month3' => MembershipPeriod.month3,
            'year1' => MembershipPeriod.year1,
            _ => MembershipPeriod.year1,
          };
          final serverDefault = switch (q['serverDefault']) {
            '1' || 'true' => true,
            '0' || 'false' => false,
            // Pro Max–only upsells keep Pro Max; everything else follows the
            // server's default plan (paywall A/B test).
            _ => q['plan'] != 'max',
          };
          return MembershipSalesScreen(
            initialPlan:
                q['plan'] == 'max' ? MembershipPlan.proMax : MembershipPlan.pro,
            initialPeriod: initialPeriod,
            serverDefault: serverDefault,
            source: q['source'],
          );
        },
      ),
      GoRoute(
        path: '/settings/account',
        builder: (context, state) {
          final returnTo = state.uri.queryParameters['returnTo'];
          return AccountScreen(returnTo: returnTo);
        },
      ),
      GoRoute(
        path: '/settings/bug-report',
        redirect: (context, state) {
          final ticket = state.uri.queryParameters['ticket']?.trim();
          return ticket == null || ticket.isEmpty
              ? null
              : '/settings/bug-report/tickets/${Uri.encodeComponent(ticket)}';
        },
        builder: (context, state) => const BugReportScreen(),
      ),
      GoRoute(
        path: '/settings/bug-report/tickets',
        builder: (context, state) => const BugTicketsScreen(),
      ),
      GoRoute(
        path: '/settings/bug-report/tickets/:id',
        builder: (context, state) => BugTicketThreadScreen(
          ticketId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: '/learn/basics',
        redirect: (context, state) => '/train',
      ),
      GoRoute(
        path: '/learn/everyday-english',
        builder: (context, state) => const LearnEverydayEnglishScreen(),
      ),
      GoRoute(
        path: '/learn/pronunciation',
        // Games hub stays Pro; path nodes use /learn/lesson/…?from=foundation.
        builder: (context, state) =>
            const ProGameGate(child: LearnPronunciationScreen()),
      ),
      GoRoute(
        path: '/learn/free-talk',
        builder: (context, state) => const FreeTalkIntroScreen(),
      ),
      GoRoute(
        path: LiveTalkRoutes.list,
        builder: (context, state) => const LiveTalkRoomsScreen(),
      ),
      GoRoute(
        path: LiveTalkRoutes.create,
        builder: (context, state) => const LiveTalkCreateScreen(),
      ),
      GoRoute(
        path: '/conversation/live-talk/:id',
        builder: (context, state) {
          final extra = state.extra;
          final args = extra is LiveTalkRoomArgs
              ? extra
              : LiveTalkRoomArgs(
                  roomId: state.pathParameters['id'] ?? '',
                  role: 'listener',
                  livekitUrl: '',
                  token: '',
                );
          return LiveTalkRoomScreen(args: args);
        },
      ),
      GoRoute(
        path: '/learn/lesson/:lessonId',
        builder: (context, state) {
          final lessonId = state.pathParameters['lessonId']!;
          final from = state.uri.queryParameters['from'];
          final fromPath = from == 'foundation';
          final pronunciationStyle = from == 'pronunciation' ||
              LessonBriefings.isPronunciationLessonId(lessonId);
          final lesson = LearnLessonIntroScreen(
            lessonId: lessonId,
            pronunciationStyle: pronunciationStyle,
          );
          // Path pronunciation (?from=foundation) is free so chapters continue.
          // Games → Pronunciation catalog stays Pro-gated.
          if (pronunciationStyle && !fromPath) {
            return ProGameGate(child: lesson);
          }
          return lesson;
        },
      ),
      GoRoute(
        path: '/learn/scenario/:scenarioId',
        pageBuilder: (context, state) {
          final scenarioId = state.pathParameters['scenarioId']!;
          if (ConversationFilm.forScenario(scenarioId) case final film?) {
            return conversationStartPopupPage(
              pageKey: state.pageKey,
              child: ConversationStartPopup.scenario(
                  id: scenarioId, film: film),
            );
          }
          return plainPage(state, ScenarioIntroScreen(scenarioId: scenarioId));
        },
      ),
      GoRoute(
        path: '/learn/scenario/:scenarioId/play',
        redirect: (context, state) {
          final scenarioId = state.pathParameters['scenarioId']!;
          return ConversationFilm.forScenario(scenarioId) == null
              ? '/learn/scenario/$scenarioId'
              : null;
        },
        pageBuilder: (context, state) {
          final scenarioId = state.pathParameters['scenarioId']!;
          return fadeMinigameResultPage(
            pageKey: state.pageKey,
            child: ConversationPlayScreen(
              id: scenarioId,
              film: ConversationFilm.forScenario(scenarioId)!,
              isScenario: true,
              watch: state.uri.queryParameters['watch'] == '1',
            ),
          );
        },
      ),
      GoRoute(
        path: '/learn/lesson/:lessonId/vocab-drill',
        builder: (context, state) {
          final lessonId = state.pathParameters['lessonId']!;
          // Follow-on after a pronunciation lesson (path or Pro catalog).
          return VocabDrillScreen(
            lessonId: lessonId,
            words: PronunciationLessons.drillWordsFor(lessonId),
          );
        },
      ),
      GoRoute(
        path: '/games/emoji-speak',
        builder: (context, state) => const EmojiSpeakIntroScreen(),
      ),
      GoRoute(
        path: '/games/say-it-in-english',
        builder: (context, state) => const SayItIntroScreen(),
      ),
      GoRoute(
        path: '/games/speak-card',
        builder: (context, state) => const SpeakCardHubScreen(),
      ),
      GoRoute(
        path: '/games/speak-card/play/:packId',
        pageBuilder: (context, state) => minigamePlayPage(
          pageKey: state.pageKey,
          child: SpeakCardPlayScreen(
            mode: SpeakCardMode.classic,
            packId: state.pathParameters['packId'],
          ),
        ),
      ),
      GoRoute(
        path: '/learn/listen-drill/:poolId/intro',
        builder: (context, state) => MinigamePlayIntroScreen(
          kind: MinigamePlayKind.listenDrill,
          itemId: state.pathParameters['poolId']!,
        ),
      ),
      GoRoute(
        path: '/learn/listen-drill/:poolId',
        pageBuilder: (context, state) => minigamePlayPage(
          pageKey: state.pageKey,
          child: ListenDrillScreen(
            poolId: state.pathParameters['poolId']!,
          ),
        ),
      ),
      GoRoute(
        path: '/learn/story-talk/:storyId',
        pageBuilder: (context, state) => minigamePlayPage(
          pageKey: state.pageKey,
          child: StoryTalkScreen(storyId: state.pathParameters['storyId']!),
        ),
      ),
      GoRoute(
        path: '/learn/word-cards/:poolId',
        pageBuilder: (context, state) => minigamePlayPage(
          pageKey: state.pageKey,
          child: WordCardsReviewScreen(
            poolId: state.pathParameters['poolId']!,
          ),
        ),
      ),
      GoRoute(
        path: '/games/speak-card/endless',
        pageBuilder: (context, state) => minigamePlayPage(
          pageKey: state.pageKey,
          child: const SpeakCardPlayScreen(mode: SpeakCardMode.endless),
        ),
      ),
      GoRoute(
        path: '/games/speak-card/result',
        pageBuilder: (context, state) {
          final extra = state.extra;
          return fadeMinigameResultPage(
            pageKey: state.pageKey,
            child: SpeakCardResultScreen(
              args: extra is SpeakCardResultArgs ? extra : null,
            ),
          );
        },
      ),
      GoRoute(
        path: '/games/in-on-at',
        builder: (context, state) =>
            const ProGameGate(child: InOnAtHubScreen()),
      ),
      GoRoute(
        path: '/games/time-hop/intro',
        builder: (context, state) => const ProGameGate(
            child: MinigamePlayIntroScreen(
          kind: MinigamePlayKind.timeHop,
          itemId: 'time_hop',
        )),
      ),
      GoRoute(
        path: '/games/time-hop',
        pageBuilder: (context, state) => minigamePlayPage(
          pageKey: state.pageKey,
          child: const ProGameGate(child: TimeHopScreen()),
        ),
      ),
      GoRoute(
        path: '/games/in-on-at/:topicId/learn',
        builder: (context, state) => ProGameGate(
            allowFree: (ref) =>
                ref.read(inOnAtPathPassProvider) ==
                state.pathParameters['topicId'],
            child: InOnAtLearnScreen(
              topicId: state.pathParameters['topicId']!,
              preview: state.uri.queryParameters['preview'] == '1',
            )),
      ),
      GoRoute(
        path: '/games/in-on-at/:topicId',
        pageBuilder: (context, state) => minigamePlayPage(
          pageKey: state.pageKey,
          child: ProGameGate(
              allowFree: (ref) =>
                  ref.read(inOnAtPathPassProvider) ==
                  state.pathParameters['topicId'],
              child:
                  InOnAtPlayScreen(topicId: state.pathParameters['topicId']!)),
        ),
      ),
      GoRoute(
        path: '/games/in-on-at/:topicId/result',
        pageBuilder: (context, state) {
          final extra = state.extra;
          return fadeMinigameResultPage(
            pageKey: state.pageKey,
            child: ProGameGate(
                allowFree: (ref) =>
                    ref.read(inOnAtPathPassProvider) ==
                    state.pathParameters['topicId'],
                child: InOnAtResultScreen(
                  topicId: state.pathParameters['topicId']!,
                  args: extra is InOnAtResultArgs ? extra : null,
                )),
          );
        },
      ),
      GoRoute(
        path: '/games/explain-it',
        builder: (context, state) => const ExplainItIntroScreen(),
      ),
      GoRoute(
        path: '/games/explain-it/challenge',
        pageBuilder: (context, state) => minigamePlayPage(
          pageKey: state.pageKey,
          child: const ExplainItScreen(topicId: ExplainItTopics.challengeId),
        ),
      ),
      GoRoute(
        path: '/games/explain-it/challenge/result',
        pageBuilder: (context, state) {
          final extra = state.extra;
          final args = extra is ExplainItResultArgs ? extra : null;
          return fadeMinigameResultPage(
            pageKey: state.pageKey,
            child: ExplainItResultScreen(
              topicId: ExplainItTopics.challengeId,
              args: args,
            ),
          );
        },
      ),
      GoRoute(
        path: '/games/explain-it/:topicId',
        pageBuilder: (context, state) => minigamePlayPage(
          pageKey: state.pageKey,
          child: ExplainItScreen(topicId: state.pathParameters['topicId']!),
        ),
      ),
      GoRoute(
        path: '/games/explain-it/:topicId/result',
        pageBuilder: (context, state) {
          final topicId = state.pathParameters['topicId']!;
          final extra = state.extra;
          final args = extra is ExplainItResultArgs ? extra : null;
          return fadeMinigameResultPage(
            pageKey: state.pageKey,
            child: ExplainItResultScreen(topicId: topicId, args: args),
          );
        },
      ),
      GoRoute(
        path: '/games/say-it-in-english/:topicId/intro',
        builder: (context, state) {
          final topicId = state.pathParameters['topicId']!;
          final fromFoundation =
              state.uri.queryParameters['from'] == 'foundation' ||
                  SayItTopics.isFoundationTopic(topicId);
          return MinigamePlayIntroScreen(
            kind: MinigamePlayKind.sayIt,
            itemId: topicId,
            fromFoundation: fromFoundation,
          );
        },
      ),
      GoRoute(
        path: '/games/say-it-in-english/:topicId',
        pageBuilder: (context, state) {
          final topicId = state.pathParameters['topicId']!;
          final fromFoundation =
              state.uri.queryParameters['from'] == 'foundation' ||
                  SayItTopics.isFoundationTopic(topicId);
          return minigamePlayPage(
            pageKey: state.pageKey,
            child: SayItScreen(
              topicId: topicId,
              fromFoundation: fromFoundation,
            ),
          );
        },
      ),
      GoRoute(
        path: '/games/say-it-in-english/:topicId/result',
        pageBuilder: (context, state) {
          final topicId = state.pathParameters['topicId']!;
          final extra = state.extra;
          final args = extra is SayItResultArgs ? extra : null;
          return fadeMinigameResultPage(
            pageKey: state.pageKey,
            child: SayItResultScreen(topicId: topicId, args: args),
          );
        },
      ),
      GoRoute(
        path: '/learn/skip-quiz/:chapterId/play',
        builder: (context, state) {
          final chapterId = state.pathParameters['chapterId']!;
          final extra = state.extra;
          final session = extra is SkipQuizSessionArgs
              ? extra
              : SkipQuizSessionArgs(
                  chapterId: chapterId,
                  attemptId: '',
                  items: const [],
                );
          return SayItScreen(
            topicId: 'skip_quiz_$chapterId',
            fromFoundation: true,
            initialItems: session.items,
            skipQuizChapterId: session.chapterId,
            skipQuizAttemptId: session.attemptId,
          );
        },
      ),
      GoRoute(
        path: '/learn/skip-quiz/:chapterId/result',
        builder: (context, state) {
          final chapterId = state.pathParameters['chapterId']!;
          final extra = state.extra;
          final args = extra is SkipQuizResultArgs ? extra : null;
          return SkipQuizResultScreen(chapterId: chapterId, args: args);
        },
      ),
      GoRoute(
        path: DescribeItPools.hubRoute,
        builder: (context, state) => const DescribeItIntroScreen(),
      ),
      GoRoute(
        path: '/games/describe-it/:poolId/intro',
        builder: (context, state) {
          final poolId = state.pathParameters['poolId']!;
          final fromFoundation =
              state.uri.queryParameters['from'] == 'foundation';
          return MinigamePlayIntroScreen(
            kind: MinigamePlayKind.describeIt,
            itemId: poolId,
            fromFoundation: fromFoundation,
          );
        },
      ),
      GoRoute(
        path: '/games/describe-it/:poolId',
        pageBuilder: (context, state) => minigamePlayPage(
          pageKey: state.pageKey,
          child: DescribeItScreen(
            poolId: state.pathParameters['poolId']!,
            fromFoundation: state.uri.queryParameters['from'] == 'foundation',
          ),
        ),
      ),
      GoRoute(
        path: '/games/describe-it/:poolId/result',
        pageBuilder: (context, state) {
          final poolId = state.pathParameters['poolId']!;
          final extra = state.extra;
          final args = extra is DescribeItResultArgs ? extra : null;
          return fadeMinigameResultPage(
            pageKey: state.pageKey,
            child: DescribeItResultScreen(poolId: poolId, args: args),
          );
        },
      ),
      GoRoute(
        path: '/games/emoji-speak/endless',
        builder: (context, state) => const EmojiSpeakEndlessScreen(),
      ),
      GoRoute(
        path: '/learn/emoji-speak/:poolId/intro',
        builder: (context, state) {
          final poolId = state.pathParameters['poolId']!;
          return MinigamePlayIntroScreen(
            kind: MinigamePlayKind.emojiSpeak,
            itemId: poolId,
          );
        },
      ),
      GoRoute(
        path: '/learn/emoji-speak/:poolId',
        pageBuilder: (context, state) => minigamePlayPage(
          pageKey: state.pageKey,
          child: EmojiSpeakScreen(
            poolId: state.pathParameters['poolId']!,
            fromWorldMap: state.uri.queryParameters['from'] == 'world-map',
          ),
        ),
      ),
      GoRoute(
        path: '/learn/emoji-speak/:poolId/result',
        pageBuilder: (context, state) {
          final poolId = state.pathParameters['poolId']!;
          final extra = state.extra;
          final args = extra is EmojiSpeakResultArgs ? extra : null;
          return fadeMinigameResultPage(
            pageKey: state.pageKey,
            child: EmojiSpeakResultScreen(poolId: poolId, args: args),
          );
        },
      ),
      GoRoute(
        path: '/learn/new-words/:poolId/intro',
        builder: (context, state) {
          final poolId = state.pathParameters['poolId']!;
          return MinigamePlayIntroScreen(
            kind: MinigamePlayKind.newWords,
            itemId: poolId,
          );
        },
      ),
      GoRoute(
        path: '/learn/new-words/:poolId',
        pageBuilder: (context, state) => minigamePlayPage(
          pageKey: state.pageKey,
          child: NewWordsScreen(poolId: state.pathParameters['poolId']!),
        ),
      ),
      GoRoute(
        path: '/learn/info-task/:poolId',
        builder: (context, state) {
          final poolId = state.pathParameters['poolId']!;
          return InfoTaskScreen(poolId: poolId);
        },
      ),
      GoRoute(
        path: '/learn/listen-up/:poolId/intro',
        builder: (context, state) => MinigamePlayIntroScreen(
          kind: MinigamePlayKind.listenUp,
          itemId: state.pathParameters['poolId']!,
        ),
      ),
      GoRoute(
        path: '/learn/listen-up/:poolId',
        builder: (context, state) => ListenAnswerScreen(
          poolId: state.pathParameters['poolId']!,
          mode: ListenAnswerMode.listenUp,
        ),
      ),
      GoRoute(
        path: '/learn/story-bites/:poolId',
        builder: (context, state) => ListenAnswerScreen(
          poolId: state.pathParameters['poolId']!,
          mode: ListenAnswerMode.storyBites,
        ),
      ),
      GoRoute(
        path: '/learn/new-words/:poolId/result',
        pageBuilder: (context, state) {
          final poolId = state.pathParameters['poolId']!;
          final extra = state.extra;
          final args = extra is EmojiSpeakResultArgs ? extra : null;
          return fadeMinigameResultPage(
            pageKey: state.pageKey,
            child: EmojiSpeakResultScreen(poolId: poolId, args: args),
          );
        },
      ),
      GoRoute(
        path: '/learn/speak-challenge/:poolId',
        pageBuilder: (context, state) => minigamePlayPage(
          pageKey: state.pageKey,
          child: SpeakChallengeScreen(poolId: state.pathParameters['poolId']!),
        ),
      ),
      GoRoute(
        path: '/learn/speak-challenge/:poolId/result',
        pageBuilder: (context, state) {
          final poolId = state.pathParameters['poolId']!;
          final extra = state.extra;
          final args = extra is SpeakChallengeResultArgs ? extra : null;
          return fadeMinigameResultPage(
            pageKey: state.pageKey,
            child: SpeakChallengeResultScreen(poolId: poolId, args: args),
          );
        },
      ),
      GoRoute(
        path: '/daily-speak',
        builder: (context, state) => const DailySpeakScreen(),
      ),
      GoRoute(
        path: '/daily-speak/result',
        builder: (context, state) {
          final extra = state.extra;
          final args = extra is DailySpeakResultArgs ? extra : null;
          return DailySpeakResultScreen(args: args);
        },
      ),
      GoRoute(
        path: '/learn/word-choice/:poolId',
        pageBuilder: (context, state) => minigamePlayPage(
          pageKey: state.pageKey,
          child: WordChoiceScreen(poolId: state.pathParameters['poolId']!),
        ),
      ),
      GoRoute(
        path: '/learn/word-choice/:poolId/result',
        pageBuilder: (context, state) {
          final poolId = state.pathParameters['poolId']!;
          final extra = state.extra;
          final args = extra is WordChoiceResultArgs ? extra : null;
          return fadeMinigameResultPage(
            pageKey: state.pageKey,
            child: WordChoiceResultScreen(poolId: poolId, args: args),
          );
        },
      ),
      GoRoute(
        path: '/learn/story-builder/:poolId',
        pageBuilder: (context, state) => minigamePlayPage(
          pageKey: state.pageKey,
          child: StoryBuilderScreen(poolId: state.pathParameters['poolId']!),
        ),
      ),
      GoRoute(
        path: '/learn/story-builder/:poolId/result',
        pageBuilder: (context, state) {
          final poolId = state.pathParameters['poolId']!;
          final extra = state.extra;
          final args = extra is StoryBuilderResultArgs ? extra : null;
          return fadeMinigameResultPage(
            pageKey: state.pageKey,
            child: StoryBuilderResultScreen(poolId: poolId, args: args),
          );
        },
      ),
      GoRoute(
        path: '/learn/whats-happen/:poolId',
        pageBuilder: (context, state) => minigamePlayPage(
          pageKey: state.pageKey,
          child: WhatsHappenScreen(poolId: state.pathParameters['poolId']!),
        ),
      ),
      GoRoute(
        path: '/learn/whats-happen/:poolId/result',
        pageBuilder: (context, state) {
          final poolId = state.pathParameters['poolId']!;
          final extra = state.extra;
          final args = extra is WhatsHappenResultArgs ? extra : null;
          return fadeMinigameResultPage(
            pageKey: state.pageKey,
            child: WhatsHappenResultScreen(poolId: poolId, args: args),
          );
        },
      ),
      GoRoute(
        path: '/lesson-result/:lessonId',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) {
          final lessonId = state.pathParameters['lessonId']!;
          return NoTransitionPage<void>(
            child: LearnLessonResultScreen(lessonId: lessonId),
          );
        },
      ),
      GoRoute(
        path: '/missions-v1',
        builder: (context, state) => const Scaffold(
          backgroundColor: AppColors.creamBackground,
          body: MissionScreenV1(),
        ),
      ),
      GoRoute(
        path: '/series/:seriesId',
        builder: (context, state) {
          final seriesId = state.pathParameters['seriesId']!;
          return SeriesMissionListScreen(seriesId: seriesId);
        },
      ),
      GoRoute(
        path: '/journey/activity',
        builder: (context, state) => const RecentActivityScreen(),
      ),
      GoRoute(
        path: MeStatsScreen.route,
        builder: (context, state) => const MeStatsScreen(),
      ),
      GoRoute(
        path: EditProfileScreen.route,
        builder: (context, state) => const EditProfileScreen(),
      ),
      // Settings as its own page over Me (no bottom tabs) — Me's gear.
      GoRoute(
        path: '/me/settings',
        builder: (context, state) => const Scaffold(
          backgroundColor: AppColors.creamBackground,
          body: SettingsScreen(),
        ),
      ),
      GoRoute(
        path: '/journey/achievements',
        builder: (context, state) => const AchievementsScreen(),
      ),
      GoRoute(
        path: '/journey/mission-details/:sessionId',
        builder: (context, state) {
          final sessionId = state.pathParameters['sessionId']!;
          return MissionDetailsScreen(sessionId: sessionId);
        },
      ),
      GoRoute(
        path: '/mission/:simulationId',
        pageBuilder: (context, state) {
          final simulationId = state.pathParameters['simulationId']!;
          final isDailyMission = state.uri.queryParameters['daily'] == '1';
          if (ConversationFilm.forSimulation(simulationId) case final film?) {
            return conversationStartPopupPage(
              pageKey: state.pageKey,
              child: ConversationStartPopup.simulation(
                id: simulationId,
                film: film,
                isDailyMission: isDailyMission,
              ),
            );
          }
          return plainPage(
            state,
            MissionIntroScreen(
              simulationId: simulationId,
              isDailyMission: isDailyMission,
            ),
          );
        },
      ),
      GoRoute(
        path: '/mission/:simulationId/play',
        redirect: (context, state) {
          final simulationId = state.pathParameters['simulationId']!;
          return ConversationFilm.forSimulation(simulationId) == null
              ? '/mission/$simulationId'
              : null;
        },
        pageBuilder: (context, state) {
          final simulationId = state.pathParameters['simulationId']!;
          return fadeMinigameResultPage(
            pageKey: state.pageKey,
            child: ConversationPlayScreen(
              id: simulationId,
              film: ConversationFilm.forSimulation(simulationId)!,
              isDailyMission: state.uri.queryParameters['daily'] == '1',
              watch: state.uri.queryParameters['watch'] == '1',
            ),
          );
        },
      ),
      GoRoute(
        path: '/mission/:simulationId/cutscene',
        builder: (context, state) {
          final simulationId = state.pathParameters['simulationId']!;
          final isDailyMission = state.uri.queryParameters['daily'] == '1';
          return ConversationCutsceneScreen(
            simulationId: simulationId,
            isDailyMission: isDailyMission,
          );
        },
      ),
      GoRoute(
        path: '/mission/:simulationId/warmup-intro',
        builder: (context, state) {
          final simulationId = state.pathParameters['simulationId']!;
          final isDailyMission = state.uri.queryParameters['daily'] == '1';
          return WarmupIntroScreen(
            simulationId: simulationId,
            isDailyMission: isDailyMission,
          );
        },
      ),
      GoRoute(
        path: '/mission/:simulationId/vocab-drill',
        builder: (context, state) {
          final simulationId = state.pathParameters['simulationId']!;
          final isWarmUp = state.uri.queryParameters['mode'] == 'warmup';
          final isDailyMission = state.uri.queryParameters['daily'] == '1';
          final focusWord = state.uri.queryParameters['word'];
          final focusMeaningTh = state.uri.queryParameters['meaning'];
          return VocabDrillScreen(
            simulationId: simulationId,
            isWarmUp: isWarmUp,
            isDailyMission: isDailyMission,
            focusWord: focusWord,
            focusMeaningTh: focusMeaningTh,
          );
        },
      ),
      GoRoute(
        path: '/mic-permission',
        builder: (context, state) {
          final next = state.uri.queryParameters['next'] ?? '/';
          return MicPermissionScreen(nextRoute: next);
        },
      ),
      GoRoute(
        path: '/notification-intro',
        builder: (context, state) => const NotificationIntroScreen(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/english-level-survey',
        builder: (context, state) {
          final next = state.uri.queryParameters['next'];
          return EnglishLevelSurveyScreen(nextRoute: next);
        },
      ),
      GoRoute(
        path: '/about-you-survey',
        redirect: (context, state) {
          if (isAboutYouSurveyEnabled) return null;
          final next = state.uri.queryParameters['next'];
          if (next != null && next.isNotEmpty) return next;
          return '/acquisition-source-survey';
        },
        builder: (context, state) {
          final next = state.uri.queryParameters['next'];
          return AboutYouSurveyScreen(nextRoute: next);
        },
      ),
      GoRoute(
        path: '/acquisition-source-survey',
        builder: (context, state) {
          final next = state.uri.queryParameters['next'];
          return AcquisitionSourceSurveyScreen(nextRoute: next);
        },
      ),
      GoRoute(
        path: '/referral-code',
        builder: (context, state) {
          final params = state.uri.queryParameters;
          return ReferralCodeScreen(
            nextRoute: params['next'] ?? postOnboardingHomeRoute(prefs),
            initialCode: params['code'],
            initialSource: params['source'],
            previewCouponSuccess: params['preview'] == 'coupon_success',
          );
        },
      ),
      GoRoute(
        path: '/invite',
        builder: (context, state) => const InviteFriendsScreen(),
      ),
      GoRoute(
        path: '/lesson-rating',
        builder: (context, state) {
          final lessonId = state.uri.queryParameters['lessonId'];
          final sessionId = state.uri.queryParameters['sessionId'];
          final next = state.uri.queryParameters['next'];
          return LessonRatingScreen(
            lessonId: lessonId,
            sessionId: sessionId,
            nextRoute: next,
          );
        },
      ),
      GoRoute(
        path: '/store-rating',
        builder: (context, state) {
          final next = state.uri.queryParameters['next'];
          return StoreRatingScreen(nextRoute: next);
        },
      ),
      GoRoute(
        path: '/chat/simulation/:simulationId',
        pageBuilder: (context, state) {
          final simulationId = state.pathParameters['simulationId']!;
          final chatKey = simulationChatKey(simulationId);
          final sessionKey = state.uri.queryParameters['t'] ?? 'default';
          return chatPageAfterFilm(
            state,
            ConversationFilm.forSimulation(simulationId),
            ChatRoomScreen(
              key: ValueKey('$chatKey-$sessionKey'),
              topicId: chatKey,
              launchKey: sessionKey,
            ),
          );
        },
      ),
      GoRoute(
        path: '/chat/lesson/:lessonId',
        builder: (context, state) {
          final lessonId = state.pathParameters['lessonId']!;
          final chatKey = lessonChatKey(lessonId);
          final sessionKey = state.uri.queryParameters['t'] ?? 'default';
          return ChatRoomScreen(
            key: ValueKey('$chatKey-$sessionKey'),
            topicId: chatKey,
            launchKey: sessionKey,
          );
        },
      ),
      GoRoute(
        path: '/chat/scenario/:scenarioId',
        pageBuilder: (context, state) {
          final scenarioId = state.pathParameters['scenarioId']!;
          final chatKey = scenarioChatKey(scenarioId);
          final sessionKey = state.uri.queryParameters['t'] ?? 'default';
          final from = state.uri.queryParameters['from'];
          final onBeach = state.uri.queryParameters['room'] == 'beach';
          final film = ConversationFilm.forScenario(scenarioId);
          return (onBeach ? beachPage : (s, c) => chatPageAfterFilm(s, film, c))(
            state,
            ChatRoomScreen(
              key: ValueKey('$chatKey-$sessionKey'),
              topicId: chatKey,
              launchKey: sessionKey,
              onBeach: onBeach,
              fromOnboarding: from == 'onboarding-v2' ||
                  from == 'growth' ||
                  from == 'debug',
              fromGrowth: from == 'growth',
              fromDebug: from == 'debug',
            ),
          );
        },
      ),
      GoRoute(
        path: '/chat/:topicId',
        builder: (context, state) {
          final topicId = state.pathParameters['topicId']!;
          final sessionKey = state.uri.queryParameters['t'] ?? 'default';
          return ChatRoomScreen(
            key: ValueKey('$topicId-$sessionKey'),
            topicId: topicId,
            launchKey: sessionKey,
            // Onboarding v2 "start from basics": the v1 hello chat with
            // Teacher Bee, then back into the v2 flow.
            introForOnboardingV2: state.uri.queryParameters['from'] == 'ov2',
          );
        },
      ),
      GoRoute(
        path: '/intro-result/:sessionId',
        builder: (context, state) {
          final sessionId = state.pathParameters['sessionId']!;
          return IntroResultScreen(sessionId: sessionId);
        },
      ),
      GoRoute(
        path: '/mission-result/:sessionId',
        builder: (context, state) {
          final sessionId = state.pathParameters['sessionId']!;
          return MissionResultScreen(sessionId: sessionId);
        },
      ),
      GoRoute(
        path: lessonRewardsRoute,
        pageBuilder: (context, state) => uiV2FadeThroughPage(
          key: state.pageKey,
          child: const UiV2RewardsScreen(),
        ),
      ),
      GoRoute(
        path: '/streak/:sessionId',
        // Part of the lesson-end celebration: fade through, no slide.
        pageBuilder: (context, state) => uiV2FadeThroughPage(
          key: state.pageKey,
          child: StreakScreen(sessionId: state.pathParameters['sessionId']!),
        ),
      ),
    ],
  );
}

Future<void> markOnboardingCompleted(SharedPreferences prefs) async {
  await prefs.setBool(AppConstants.onboardingCompletedKey, true);
  if (prefs.getString(AppConstants.onboardingCompletedDateKey) == null) {
    final today = DateTime.now();
    final dateKey =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    await prefs.setString(AppConstants.onboardingCompletedDateKey, dateKey);
  }
}

Future<void> hydrateLocalProfileFromServer(
  SharedPreferences prefs,
  UserProfile profile,
) async {
  if (profile.onboardingCompleted) {
    await markOnboardingCompleted(prefs);
  }

  final name = profile.displayName.trim();
  if (name.isNotEmpty && name != 'เพื่อน') {
    await prefs.setString(AppConstants.userDisplayNameKey, name);
    await NameSpeechCache.instance.remember(lessonFirstName(name));
  }

  final sessionId = profile.authSessionId?.trim();
  if (sessionId != null && sessionId.isNotEmpty) {
    await prefs.setString(AppConstants.authSessionIdKey, sessionId);
  }

  await prefs.setInt(AppConstants.bananaBalanceKey, profile.bananaBalance);
  await prefs.setInt(AppConstants.freeBananaBalanceKey, profile.freeBananas);
  await prefs.setInt(AppConstants.xpBalanceKey, profile.xpBalance);
  await prefs.setInt(
    AppConstants.bananaSeedBalanceKey,
    profile.bananaSeedBalance,
  );
  await prefs.setStringList(
    AppConstants.unlockedAvatarIdsKey,
    profile.unlockedAvatarIds,
  );
  await prefs.setString(
    AppConstants.lessonTeachingLanguageKey,
    profile.lessonTeachingLanguage == 'english' ? 'english' : 'thai',
  );

  final level = profile.selfReportedEnglishLevel;
  if (level != null && level.isNotEmpty) {
    await prefs.setString(AppConstants.selfReportedEnglishLevelKey, level);
  }

  final acquisition = profile.acquisitionSource;
  if (acquisition != null && acquisition.isNotEmpty) {
    await prefs.setString(AppConstants.acquisitionSourceKey, acquisition);
  }
  final acquisitionDetail = profile.acquisitionDetail;
  if (acquisitionDetail != null && acquisitionDetail.isNotEmpty) {
    await prefs.setString(AppConstants.acquisitionDetailKey, acquisitionDetail);
  }

  final gender = profile.surveyGender;
  if (gender != null && gender.isNotEmpty) {
    await prefs.setString(AppConstants.surveyGenderKey, gender);
  }
  final ageRange = profile.surveyAgeRange;
  if (ageRange != null && ageRange.isNotEmpty) {
    await prefs.setString(AppConstants.surveyAgeRangeKey, ageRange);
  }
  final reminder = profile.reminderSlot;
  if (reminder != null &&
      (reminder == 'morning' || reminder == 'noon' || reminder == 'evening')) {
    await prefs.setString(AppConstants.reminderSlotKey, reminder);
  }
}

bool isOnboardingCompleted(SharedPreferences prefs) {
  if (prefs.getBool(AppConstants.onboardingCompletedKey) == true) {
    return true;
  }

  final name = prefs.getString(AppConstants.userDisplayNameKey)?.trim();
  return name != null && name.isNotEmpty;
}
