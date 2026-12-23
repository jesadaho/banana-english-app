import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/content_locale.dart';
import '../../core/providers/app_providers.dart';
import '../../core/widgets/banana_bounce_loading.dart';
import '../../domain/entities/entities.dart';
import '../../domain/simulation_display.dart';
import '../conversation_films/conversation_film.dart';
import '../home/presentation/widgets/out_of_bananas_sheet.dart';
import '../learn/learn_navigation.dart';
import '../learn/presentation/scenario_intro_screen.dart';
import '../mission_intro/mission_start.dart';
import '../subscription/subscription_access.dart';
import 'conversation_opening.dart';
import 'conversation_start_card.dart';

/// The intro of a conversation with a drawn scene: a popup over the page it
/// was opened from, normally the path.
Page<void> conversationStartPopupPage({
  required LocalKey pageKey,
  required ConversationStartPopup child,
}) {
  return CustomTransitionPage<void>(
    key: pageKey,
    opaque: false,
    barrierDismissible: true,
    barrierColor: const Color(0x8A1F140E),
    barrierLabel: 'Close',
    transitionDuration: const Duration(milliseconds: 280),
    reverseTransitionDuration: const Duration(milliseconds: 200),
    transitionsBuilder: (context, animation, _, child) =>
        MediaQuery.disableAnimationsOf(context)
            ? FadeTransition(opacity: animation, child: child)
            : SlideTransition(
                position: animation.drive(
                    Tween(begin: const Offset(0, 1), end: Offset.zero)
                        .chain(CurveTween(curve: Curves.easeOutCubic))),
                child: child,
              ),
    child: child,
  );
}

class ConversationStartPopup extends ConsumerStatefulWidget {
  const ConversationStartPopup.simulation({
    super.key,
    required this.id,
    required this.film,
    this.isDailyMission = false,
  }) : isScenario = false;

  /// A final interview.
  const ConversationStartPopup.scenario({
    super.key,
    required this.id,
    required this.film,
  })  : isScenario = true,
        isDailyMission = false;

  final String id;
  final ConversationFilm film;
  final bool isScenario;
  final bool isDailyMission;

  @override
  ConsumerState<ConversationStartPopup> createState() =>
      _ConversationStartPopupState();
}

class _ConversationStartPopupState
    extends ConsumerState<ConversationStartPopup> {
  bool _busy = false;
  bool _placed = false;

  String get _route => widget.isScenario
      ? '/learn/scenario/${widget.id}'
      : '/mission/${widget.id}';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_placed) return;
    _placed = true;
    for (final asset in const [
      BananaBounceLoading.bananaAsset,
      BananaBounceLoading.shadowAsset,
    ]) {
      unawaited(precacheImage(AssetImage(asset), context));
    }
    // Opened with go(), as from a result page: there is nothing below, so
    // put the path there first.
    if (!(ModalRoute.of(context)?.isFirst ?? false)) return;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      goLearnPathRoute(
          context, widget.isDailyMission ? '$_route?daily=1' : _route);
    });
  }

  Future<void> _start(int cost, {bool watch = false}) async {
    if (_busy) return;
    if (!canAffordBananas(
        ref, ref.read(homeProfileProvider).bananaBalance, cost)) {
      unawaited(showOutOfBananasSheet(context, cost: cost));
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(ttsServiceProvider).stop();
      if (!mounted) return;
      if (!await ensureMicBeforeOpening(context, ref) || !mounted) return;
      context.pushReplacement(Uri(
        path: '$_route/play',
        queryParameters: {
          if (watch) 'watch': '1',
          if (widget.isDailyMission) 'daily': '1',
          't': '${DateTime.now().millisecondsSinceEpoch}',
        },
      ).toString());
    } catch (e) {
      if (mounted) showMissionStartError(context, ref, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (ModalRoute.of(context)?.isFirst ?? false) {
      return const SizedBox.shrink();
    }
    final locale = ref.watch(contentLocaleProvider);
    ref.watch(effectiveSubscriptionProvider);
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConversationStartCard(
        closeLabel: ContentLocaleResolver.isEnglish(locale) ? 'Close' : 'ปิด',
        onClose: () => Navigator.of(context).maybePop(),
        child: widget.isScenario ? _scenario(locale) : _mission(locale),
      ),
    );
  }

  Widget _scenario(ContentLocale locale) {
    final minnie = widget.film == ConversationFilm.minnie;
    return _details(
      locale,
      badge: ContentLocaleResolver.scenarioIntroBadge(
        locale,
        checkpoint: false,
        chapterCheck: minnie,
      ),
      title: ContentLocaleResolver.scenarioIntroTitle(
        locale,
        checkpoint: false,
        minnie: minnie,
        nina: false,
      ).replaceAll('\n', ' '),
      goal: ContentLocaleResolver.scenarioIntroBody(locale),
      cost: ScenarioIntroScreen.bananaCostFor(widget.id),
    );
  }

  Widget _mission(ContentLocale locale) {
    final mission = ref.watch(simulationByIdProvider(widget.id));
    final simulation = mission.valueOrNull;
    if (simulation == null) {
      return mission.hasError
          ? ConversationStartError(
              locale: locale,
              onRetry: () => ref.invalidate(simulationByIdProvider(widget.id)),
            )
          : const ConversationStartWaiting();
    }
    final briefing = simulation.withBriefing;
    return _details(
      locale,
      title: briefing.missionTitleFor(locale),
      // The short goals in one line; the full list is behind the chat's ⓘ.
      goal: briefing.introGoalsTh.isEmpty
          ? briefing.scenarioFor(locale)
          : briefing.introGoalsFor(locale).join(' · '),
      cost: simulation.bananaCost,
      simulation: simulation,
    );
  }

  Widget _details(
    ContentLocale locale, {
    String? badge,
    required String title,
    required String goal,
    required int cost,
    SimulationConfig? simulation,
  }) {
    return ConversationStartDetails(
      locale: locale,
      badge: badge,
      title: title,
      goal: goal,
      cost: cost,
      busy: _busy,
      onStart: () => unawaited(_start(cost)),
      links: [
        if (conversationOpeningSeen(ref, widget.id))
          ConversationStartLink(
            icon: Icons.replay_rounded,
            label: ContentLocaleResolver.openingWatchAgain(locale),
            onTap: () => unawaited(_start(cost, watch: true)),
          ),
        if (simulation != null && missionOffersWarmup(simulation))
          ConversationStartLink(
            icon: Icons.record_voice_over_rounded,
            label: ContentLocaleResolver.openingWarmup(locale),
            onTap: () => context.push('/mission/${widget.id}/vocab-drill'),
          ),
      ],
    );
  }
}
