import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/mission_banner.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/simulation_display.dart';
import '../mission_start.dart';
import '../../home/presentation/widgets/out_of_bananas_sheet.dart';
import '../../home/presentation/widgets/rewarded_banana_card.dart';
import '../../referral/presentation/invite_friends_card.dart';
import '../../subscription/subscription_access.dart';

class MissionIntroScreen extends ConsumerWidget {
  const MissionIntroScreen({
    super.key,
    required this.simulationId,
    this.isDailyMission = false,
  });

  final String simulationId;
  final bool isDailyMission;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final simulationAsync = ref.watch(simulationByIdProvider(simulationId));
    final profile = ref.watch(homeProfileProvider);

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      body: SafeArea(
        child: simulationAsync.when(
          data: (simulation) => _MissionIntroContent(
            simulation: simulation,
            isDailyMission: isDailyMission,
            bananaBalance: profile.bananaBalance,
            onStart: () => _onStartPressed(context, ref, simulation, profile),
            onBack: () => context.pop(),
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('โหลดภารกิจไม่สำเร็จ: $error'),
                  const SizedBox(height: AppSpacing.md),
                  PrimaryButton(
                    label: 'กลับหน้าแรก',
                    onPressed: () => context.go('/missions'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _onStartPressed(
    BuildContext context,
    WidgetRef ref,
    SimulationConfig simulation,
    HomeProfile profile,
  ) async {
    if (!canAffordBananas(ref, profile.bananaBalance, simulation.bananaCost)) {
      unawaited(showOutOfBananasSheet(context, cost: simulation.bananaCost));
      return;
    }

    try {
      await ref.read(ttsServiceProvider).stop();
      if (!context.mounted) return;

      if (missionOffersWarmupNow(ref, simulation)) {
        final daily = isDailyMission ? '?daily=1' : '';
        context.push(
          '/mission/${simulation.simulationId}/warmup-intro$daily',
        );
        return;
      }

      await openCutsceneOrMission(
        context: context,
        ref: ref,
        simulationId: simulation.simulationId,
        isDailyMission: isDailyMission,
      );
    } catch (e) {
      if (!context.mounted) return;
      showMissionStartError(context, ref, e);
    }
  }
}

class _MissionIntroContent extends ConsumerStatefulWidget {
  const _MissionIntroContent({
    required this.simulation,
    required this.isDailyMission,
    required this.bananaBalance,
    required this.onStart,
    required this.onBack,
  });

  final SimulationConfig simulation;
  final bool isDailyMission;
  final int bananaBalance;
  final Future<void> Function() onStart;
  final VoidCallback onBack;

  @override
  ConsumerState<_MissionIntroContent> createState() =>
      _MissionIntroContentState();
}

class _MissionIntroContentState extends ConsumerState<_MissionIntroContent> {
  bool _isStarting = false;

  @override
  void deactivate() {
    unawaited(ref.read(ttsServiceProvider).stop());
    super.deactivate();
  }

  bool get _canStart => canAffordBananas(ref, widget.bananaBalance, widget.simulation.bananaCost);

  bool get _routesToWarmup {
    return missionOffersWarmupNow(ref, widget.simulation);
  }

  String _startLabel(ContentLocale locale) {
    if (!canAffordBananas(ref, widget.bananaBalance, widget.simulation.bananaCost)) {
      return ContentLocaleResolver.notEnoughBananasShortLabel(locale);
    }
    return ContentLocaleResolver.isEnglish(locale)
        ? 'Start mission'
        : 'เริ่มภารกิจ';
  }

  Widget _bananaCostLeading({required bool enabled}) {
    final costColor = enabled ? AppColors.charcoal : AppColors.mutedGray;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: enabled
                ? AppColors.levelCardYellow
                : AppColors.levelCardYellow.withValues(alpha: 0.6),
            shape: BoxShape.circle,
          ),
          child: Image.asset(
            'assets/images/home/banana_icon.webp',
            width: 20,
            height: 20,
            errorBuilder: (_, __, ___) => Text(
              '🍌',
              style: AppTheme.emoji(16),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '${widget.simulation.bananaCost}',
          style: AppTheme.latin(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: costColor,
          ),
        ),
      ],
    );
  }

  Future<void> _handleBack() async {
    await ref.read(ttsServiceProvider).stop();
    widget.onBack();
  }

  Future<void> _handleStart() async {
    if (_isStarting || !_canStart) return;

    final showStartingLabel = !_routesToWarmup;
    if (showStartingLabel) {
      setState(() => _isStarting = true);
    }
    try {
      await ref.read(ttsServiceProvider).stop();
      await widget.onStart();
    } finally {
      if (mounted && showStartingLabel) {
        setState(() => _isStarting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final briefing = widget.simulation.withBriefing;
    final locale = ref.watch(contentLocaleProvider);
    ref.watch(effectiveSubscriptionProvider);
    final goals = briefing.introGoalsFor(locale);

    return Column(
      children: [
        Stack(
          children: [
            MissionBanner(
              assetPath: briefing.bannerAsset,
              coverSimulationId: widget.simulation.simulationId,
              fallbackEmoji: briefing.bannerEmoji,
              height: 200,
              borderRadius: 0,
              missionLabel: '🎯 MISSION',
              title: briefing.missionTitleFor(locale),
            ),
            Positioned(
              top: AppSpacing.md,
              left: AppSpacing.md,
              right: AppSpacing.md,
              child: Row(
                children: [
                  IconButton(
                    onPressed: _handleBack,
                    icon: const Icon(Icons.arrow_back),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.92),
                    ),
                  ),
                  const Spacer(),
                ],
              ),
            ),
          ],
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: FlatCard(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionTitle(
                    label: ContentLocaleResolver.situationSectionLabel(locale),
                    locale: locale,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    briefing.scenarioFor(locale),
                    style: _bodyTextStyle(locale),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _SectionTitle(
                    label: ContentLocaleResolver.goalsSectionLabel(locale),
                    locale: locale,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  for (var i = 0; i < goals.length; i++) ...[
                    Text(
                      '${i + 1}. ${goals[i]}',
                      style: _bodyTextStyle(locale),
                    ),
                    if (i < goals.length - 1)
                      const SizedBox(height: AppSpacing.xs),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.bananaYellow.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Text(
                      ContentLocaleResolver.missionIntroTip(locale),
                      style: (ContentLocaleResolver.isEnglish(locale)
                          ? AppTheme.latin
                          : AppTheme.thai)(
                        fontSize: 14,
                        height: 1.45,
                        color: AppColors.landingBrown,
                      ),
                    ),
                  ),
                  if (missionOffersWarmup(widget.simulation)) ...[
                    const SizedBox(height: AppSpacing.md),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          await ref.read(ttsServiceProvider).stop();
                          if (!context.mounted) return;
                          context.push(
                            '/mission/${widget.simulation.simulationId}/vocab-drill',
                          );
                        },
                        icon: const Icon(
                          Icons.record_voice_over_rounded,
                          size: 20,
                        ),
                        label: Text(
                          ContentLocaleResolver.isEnglish(locale)
                              ? 'Practice Pronunciation'
                              : 'ซ้อมออกเสียงก่อนเริ่ม',
                          style: (ContentLocaleResolver.isEnglish(locale)
                              ? AppTheme.latin
                              : AppTheme.thai)(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.landingBrown,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                            color: AppColors.bananaYellow,
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!_canStart) ...[
                const RewardedBananaCard(),
                const InviteFriendsCard(),
                const SizedBox(height: AppSpacing.sm),
              ],
              PrimaryButton(
                label: _isStarting
                    ? (ContentLocaleResolver.isEnglish(locale)
                        ? 'Starting...'
                        : 'กำลังเริ่ม...')
                    : _startLabel(locale),
                leading:
                    _isStarting ? null : _bananaCostLeading(enabled: _canStart),
                enabled: _canStart && !_isStarting,
                onPressed: _canStart && !_isStarting ? _handleStart : null,
              ),
            ],
          ),
        ),
      ],
    );
  }

  TextStyle _bodyTextStyle(ContentLocale locale) {
    return (ContentLocaleResolver.isEnglish(locale)
        ? AppTheme.latin
        : AppTheme.thai)(
      fontSize: 16,
      height: 1.5,
      color: AppColors.charcoal,
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.label, required this.locale});

  final String label;
  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: (ContentLocaleResolver.isEnglish(locale)
          ? AppTheme.latin
          : AppTheme.thai)(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: AppColors.landingBrown,
      ),
    );
  }
}
