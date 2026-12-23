import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/analytics/analytics_events.dart';
import '../../../../core/config/content_locale.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../domain/entities/entities.dart';
import '../../../../domain/simulation_display.dart';
import '../../../conversation_films/conversation_film.dart';

class MissionBottomSheet extends ConsumerStatefulWidget {
  const MissionBottomSheet({
    super.key,
    required this.simulation,
    required this.checkpointStates,
  });

  final SimulationConfig simulation;
  final Map<String, bool> checkpointStates;

  @override
  ConsumerState<MissionBottomSheet> createState() => _MissionBottomSheetState();
}

class _MissionBottomSheetState extends ConsumerState<MissionBottomSheet> {
  /// 0 = intent only, 1 = +starter, 2 = +model
  int _hintLevel = 0;
  bool _speaking = false;
  int _speakGeneration = 0;

  SimulationConfig get _briefing => widget.simulation.withBriefing;

  int? get _nextGoalIndex {
    final criteria = widget.simulation.successCriteria;
    for (var i = 0; i < criteria.length; i++) {
      if (widget.checkpointStates[criteria[i]] != true) return i;
    }
    return null;
  }

  SimulationGoalHint? get _nextHint {
    final i = _nextGoalIndex;
    if (i == null) return null;
    final hints = _briefing.goalHints;
    if (i >= hints.length) return null;
    return hints[i];
  }

  @override
  void didUpdateWidget(covariant MissionBottomSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldNext = _nextIncompleteIndex(oldWidget.checkpointStates);
    final newNext = _nextGoalIndex;
    if (oldNext != newNext) {
      _hintLevel = 0;
    }
  }

  int? _nextIncompleteIndex(Map<String, bool> states) {
    final criteria = widget.simulation.successCriteria;
    for (var i = 0; i < criteria.length; i++) {
      if (states[criteria[i]] != true) return i;
    }
    return null;
  }

  void _revealMore() {
    final hint = _nextHint;
    if (hint == null || _hintLevel >= 2) return;
    setState(() => _hintLevel += 1);
    ref.read(analyticsServiceProvider).log(
      AnalyticsEvents.hintClicked,
      {
        'source': 'mission_sheet_authored',
        'level': _hintLevel,
        'simulation_id': widget.simulation.simulationId,
      },
    );
  }

  Future<void> _speakModel(String text) async {
    if (_speaking) {
      _speakGeneration++;
      await ref.read(ttsServiceProvider).stop();
      if (mounted) setState(() => _speaking = false);
      return;
    }
    _speakGeneration++;
    await ref.read(ttsServiceProvider).stop();
    await ref.read(audioPlaybackServiceProvider).stop();
    final generation = _speakGeneration;
    if (!mounted) return;
    setState(() => _speaking = true);
    try {
      final ttsMode = ref.read(ttsModeProvider);
      await ref.read(ttsServiceProvider).speakHybrid(
        text,
        switchLanguages: ttsMode == TtsMode.deviceAuto,
        onComplete: () {
          if (generation != _speakGeneration || !mounted) return;
          setState(() => _speaking = false);
        },
      );
    } catch (e) {
      debugPrint('Mission hint TTS failed: $e');
      if (mounted && generation == _speakGeneration) {
        setState(() => _speaking = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final useIntroGoals = _briefing.introGoalsTh.isNotEmpty &&
        _briefing.introGoalIndexes.length == _briefing.introGoalsTh.length;
    final goals = useIntroGoals
        ? _briefing.introGoalsFor(locale)
        : _briefing.goalsFor(locale);
    final nextHint = _nextHint;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.cardBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              '🎯 MISSION',
              style: AppTheme.latin(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.landingBrown,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '"${_briefing.missionTitleFor(locale)}"',
              style: AppTheme.thai(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.charcoal,
                height: 1.35,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              ContentLocaleResolver.situationSectionLabel(locale),
              style: AppTheme.thai(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.landingBrown,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              _briefing.scenarioFor(locale),
              style: (ContentLocaleResolver.isEnglish(locale)
                  ? AppTheme.latin
                  : AppTheme.thai)(
                fontSize: 15,
                height: 1.5,
                color: AppColors.charcoal,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              ContentLocaleResolver.goalsSectionLabel(locale),
              style: AppTheme.thai(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.landingBrown,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            for (var i = 0; i < goals.length; i++)
              _GoalRow(
                index: i + 1,
                label: goals[i],
                completed: _isGoalComplete(
                  useIntroGoals ? _briefing.introGoalIndexes[i] : i,
                ),
              ),
            if (nextHint != null && nextHint.intentTh.trim().isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                'คำใบ้ถัดไป',
                style: AppTheme.thai(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.landingBrown,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _AuthoredHintLadder(
                hint: nextHint,
                level: _hintLevel,
                speaking: _speaking,
                onReveal: _revealMore,
                onSpeakModel: () => _speakModel(nextHint.modelEn),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            // Its start popup has no room for the tip.
            if (ConversationFilm.forSimulation(
                    widget.simulation.simulationId) !=
                null) ...[
              Text(
                ContentLocaleResolver.missionIntroTip(locale),
                style: (ContentLocaleResolver.isEnglish(locale)
                    ? AppTheme.latin
                    : AppTheme.thai)(
                  fontSize: 14,
                  height: 1.45,
                  color: AppColors.landingBrown,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ],
        ),
      ),
    );
  }

  bool _isGoalComplete(int goalIndex) {
    if (goalIndex >= widget.simulation.successCriteria.length) return false;
    final key = widget.simulation.successCriteria[goalIndex];
    return widget.checkpointStates[key] == true;
  }
}

class _AuthoredHintLadder extends StatelessWidget {
  const _AuthoredHintLadder({
    required this.hint,
    required this.level,
    required this.speaking,
    required this.onReveal,
    required this.onSpeakModel,
  });

  final SimulationGoalHint hint;
  final int level;
  final bool speaking;
  final VoidCallback onReveal;
  final VoidCallback onSpeakModel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.creamBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            hint.intentTh,
            style: AppTheme.thai(
              fontSize: 15,
              height: 1.45,
              fontWeight: FontWeight.w600,
              color: AppColors.charcoal,
            ),
          ),
          if (level >= 1 && hint.starterEn.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              hint.starterEn,
              style: AppTheme.latin(
                fontSize: 15,
                height: 1.4,
                fontWeight: FontWeight.w600,
                color: AppColors.landingBrown,
              ),
            ),
          ],
          if (level >= 2 && hint.modelEn.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: Text(
                    hint.modelEn,
                    style: AppTheme.latin(
                      fontSize: 16,
                      height: 1.4,
                      fontWeight: FontWeight.w700,
                      color: AppColors.charcoal,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: onSpeakModel,
                  icon: Icon(
                    speaking ? Icons.stop_circle_outlined : Icons.volume_up,
                    color: AppColors.landingBrown,
                  ),
                ),
              ],
            ),
          ],
          if (level < 2) ...[
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: onReveal,
                child: Text(
                  level == 0 ? 'ดูคำเริ่มต้น' : 'ดูประโยคเต็ม',
                  style: AppTheme.thai(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.landingBrown,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _GoalRow extends StatelessWidget {
  const _GoalRow({
    required this.index,
    required this.label,
    required this.completed,
  });

  final int index;
  final String label;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: completed
              ? AppColors.accentGreen.withValues(alpha: 0.12)
              : AppColors.creamBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: completed ? AppColors.accentGreen : AppColors.cardBorder,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              completed ? '✅' : '$index.',
              style: AppTheme.emoji(completed ? 18 : 16),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                label,
                style: AppTheme.thai(
                  fontSize: 15,
                  height: 1.45,
                  fontWeight: completed ? FontWeight.w700 : FontWeight.w500,
                  color: completed ? AppColors.accentGreen : AppColors.charcoal,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
