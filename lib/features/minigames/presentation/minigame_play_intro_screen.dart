import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/minigame_play_confirm_sheet.dart';
import '../../../core/widgets/mission_banner.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../describe_it/presentation/widgets/describe_it_deal_prep.dart';
import '../../home/presentation/widgets/out_of_bananas_sheet.dart';
import '../../learn/learn_navigation.dart';
import '../domain/minigame_play_intro.dart';
import '../minigame_play_start.dart';
import '../../home/presentation/widgets/rewarded_banana_card.dart';
import '../../referral/presentation/invite_friends_card.dart';
import '../../learn/data/foundation_path_providers.dart';
import '../../learn/domain/foundation_path.dart';
import '../../subscription/subscription_access.dart';
import '../../ui_v2/domain/ui_version.dart';
import '../../ui_v2/presentation/ui_v2_game_intro.dart';

/// Full-page beat before a Learn-path minigame — same role as lesson cover.
class MinigamePlayIntroScreen extends ConsumerStatefulWidget {
  const MinigamePlayIntroScreen({
    super.key,
    required this.kind,
    required this.itemId,
    this.fromFoundation = false,
  });

  final MinigamePlayKind kind;
  final String itemId;
  final bool fromFoundation;

  @override
  ConsumerState<MinigamePlayIntroScreen> createState() =>
      _MinigamePlayIntroScreenState();
}

class _MinigamePlayIntroScreenState
    extends ConsumerState<MinigamePlayIntroScreen>
    with DescribeItDealPrep<MinigamePlayIntroScreen> {
  /// "What you'll do today" card — hidden until product wants it back.
  static const _showGoalCard = false;

  bool _starting = false;

  bool get _needsDealPrep => widget.kind == MinigamePlayKind.describeIt;
  @override
  void initState() {
    super.initState();
    if (_needsDealPrep) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(prepareDescribeItDeal(widget.itemId));
      });
    }
  }

  MinigamePlayIntroSpec get _spec => MinigamePlayIntroSpec.resolve(
        kind: widget.kind,
        itemId: widget.itemId,
        fromFoundation: widget.fromFoundation,
      );

  void _onBack() {
    ref.read(lessonSessionTrackerProvider).consumePendingFromLessonId();
    leaveLearnOverlay(context, contentId: widget.itemId);
  }

  Future<void> _play() async {
    if (_starting) return;

    final spec = _spec;
    final profile = ref.read(homeProfileProvider);
    if (!canAffordBananas(ref, profile.bananaBalance, spec.bananaCost)) {
      // Don't silently ignore — feels like "play is broken".
      unawaited(showOutOfBananasSheet(context, cost: spec.bananaCost));
      return;
    }

    setState(() => _starting = true);
    final started = await startMinigamePlay(
      context: context,
      ref: ref,
      kind: spec.kind,
      itemId: spec.itemId,
      cost: spec.bananaCost,
      fromHub: !widget.fromFoundation,
    );
    if (!mounted) return;
    setState(() => _starting = false);
    if (!started) return;

    ref.read(lessonSessionTrackerProvider).consumePendingFromLessonId();
    await context.push(spec.playRoute());
    if (mounted && _needsDealPrep) {
      unawaited(prepareDescribeItDeal(widget.itemId));
    }
  }

  Widget _buildTimeHopBody({
    required bool english,
    required MinigamePlayIntroSpec spec,
    required String blurb,
  }) {
    final locale = ref.read(contentLocaleProvider);
    final textStyle = english ? AppTheme.latin : AppTheme.thai;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _TimeHopIntroHero(english: english, blurb: blurb),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.quiz_outlined,
                  size: 18, color: AppColors.mutedGray),
              const SizedBox(width: 6),
              Text(
                ContentLocaleResolver.sayItQuestionsCount(
                  locale,
                  spec.questionCount,
                ),
                style: textStyle(fontSize: 14, color: AppColors.charcoal),
              ),
              const SizedBox(width: 20),
              const Icon(Icons.schedule_rounded,
                  size: 18, color: AppColors.mutedGray),
              const SizedBox(width: 6),
              Text(
                ContentLocaleResolver.learnEstimatedDuration(
                  estimatedMinutes: spec.estimatedMinutes,
                  estimatedSeconds: spec.estimatedSeconds,
                  locale: locale,
                ),
                style: textStyle(fontSize: 14, color: AppColors.charcoal),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final profile = ref.watch(homeProfileProvider);
    final spec = _spec;
    final affordable =
        watchCanAffordBananas(ref, profile.bananaBalance, spec.bananaCost);
    final dealReady = !_needsDealPrep || dealPrepDone;
    final canPlay = affordable && dealReady && !_starting;
    final playLabel = !affordable && !_starting
        ? ContentLocaleResolver.notEnoughBananasShortLabel(locale)
        : spec.kind == MinigamePlayKind.newWords
            ? ContentLocaleResolver.newWordsStartCta(locale)
            : ContentLocaleResolver.sayItPlayCta(locale);
    final blurb = switch (spec.kind) {
      MinigamePlayKind.sayIt => MinigameConfirmCopy.sayItBlurb(locale),
      MinigamePlayKind.emojiSpeak =>
        MinigameConfirmCopy.emojiSpeakBlurb(locale),
      MinigamePlayKind.newWords => MinigameConfirmCopy.newWordsBlurb(locale),
      MinigamePlayKind.describeIt =>
        MinigameConfirmCopy.describeItBlurb(locale),
      MinigamePlayKind.listenUp => MinigameConfirmCopy.listenUpBlurb(locale),
      MinigamePlayKind.listenDrill =>
        MinigameConfirmCopy.listenDrillBlurb(locale),
      MinigamePlayKind.timeHop => MinigameConfirmCopy.timeHopBlurb(locale),
    };

    final path = uiV2OwningPath(
      widget.itemId,
      foundation: ref.watch(foundationV2PathProvider).valueOrNull,
      adventure: ref.watch(adventureA2PathProvider).valueOrNull,
    );
    final gameKind = switch (spec.kind) {
      MinigamePlayKind.sayIt => FoundationNodeType.sayIt,
      MinigamePlayKind.newWords => FoundationNodeType.newWords,
      MinigamePlayKind.emojiSpeak => FoundationNodeType.emojiSpeak,
      MinigamePlayKind.describeIt => FoundationNodeType.describeIt,
      MinigamePlayKind.listenUp => FoundationNodeType.listenUp,
      MinigamePlayKind.listenDrill => FoundationNodeType.listenDrill,
      MinigamePlayKind.timeHop => null,
    };
    final pathGame =
        spec.kind != MinigamePlayKind.describeIt || spec.fromFoundation;
    final useV2 = gameKind != null &&
        pathGame &&
        uiV2GameIntroApplies(
          version: ref.watch(uiVersionProvider),
          itemId: widget.itemId,
          kind: gameKind,
          path: path,
        );

    if (useV2) {
      final node = path?.nodeByContentId(widget.itemId);
      return PopScope(
        canPop: learnOverlayCanPop(context),
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) {
            ref.read(lessonSessionTrackerProvider).consumePendingFromLessonId();
            return;
          }
          _onBack();
        },
        child: Scaffold(
          backgroundColor: const Color(0xFFFFFCF8),
          body: UiV2GameIntroBody(
            locale: locale,
            spec: spec,
            code: node?.code ?? '',
            balance: profile.bananaBalance,
            playLabel: !affordable && !_starting
                ? playLabel
                : ContentLocaleResolver.uiV2StartPlay(locale),
            canPlay: canPlay,
            onBack: _onBack,
            onPlay: canPlay ? _play : null,
            invite: !affordable && !_starting
                ? const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      RewardedBananaCard(),
                      InviteFriendsCard(),
                    ],
                  )
                : null,
          ),
        ),
      );
    }

    return PopScope(
      canPop: learnOverlayCanPop(context),
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          ref.read(lessonSessionTrackerProvider).consumePendingFromLessonId();
          return;
        }
        _onBack();
      },
      child: Scaffold(
        backgroundColor: AppColors.creamBackground,
        body: SafeArea(
          child: Column(
            children: [
              if (spec.kind == MinigamePlayKind.timeHop)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: _onBack,
                        icon: const Icon(Icons.arrow_back_rounded, size: 26),
                      ),
                      Expanded(
                        child: Text(
                          ContentLocaleResolver.navGames(locale),
                          textAlign: TextAlign.center,
                          style: textStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF312E81),
                          ),
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                )
              else
                Stack(
                  children: [
                    if (_usesIntroArt(spec))
                      AspectRatio(
                        aspectRatio: 4 / 3,
                        child: Image.asset(
                          spec.bannerAsset,
                          fit: BoxFit.cover,
                          width: double.infinity,
                        ),
                      )
                    else
                      MissionBanner(
                        assetPath: spec.bannerAsset,
                        fallbackEmoji: spec.gameEmoji,
                        height: 200,
                        borderRadius: 0,
                      ),
                    Positioned(
                      top: AppSpacing.md,
                      left: AppSpacing.md,
                      child: IconButton(
                        onPressed: _onBack,
                        icon: const Icon(Icons.arrow_back),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.92),
                        ),
                      ),
                    ),
                  ],
                ),
              Expanded(
                child: spec.kind == MinigamePlayKind.timeHop
                    ? _buildTimeHopBody(english: en, spec: spec, blurb: blurb)
                    : SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.md,
                          AppSpacing.lg,
                          AppSpacing.lg,
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          child: FlatCard(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.lg,
                              AppSpacing.lg,
                              AppSpacing.lg,
                              AppSpacing.md,
                            ),
                            child: Column(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.levelCardYellow,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    spec.gameName.toUpperCase(),
                                    style: textStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.landingBrown,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.md),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Image.asset(
                                      spec.gameIconAsset,
                                      width: 32,
                                      height: 32,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, __, ___) => Text(
                                        spec.gameEmoji,
                                        style: AppTheme.emoji(28),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        spec.titleFor(english: en),
                                        textAlign: TextAlign.center,
                                        style: textStyle(
                                          fontSize: 28,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.charcoal,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  blurb,
                                  textAlign: TextAlign.center,
                                  style: textStyle(
                                    fontSize: 15,
                                    height: 1.4,
                                    color: AppColors.mutedGray,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.md),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.quiz_outlined,
                                      size: 18,
                                      color: AppColors.mutedGray,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      ContentLocaleResolver.sayItQuestionsCount(
                                        locale,
                                        spec.questionCount,
                                      ),
                                      style: textStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.charcoal,
                                      ),
                                    ),
                                    Container(
                                      width: 1,
                                      height: 16,
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                      ),
                                      color: AppColors.cardBorder,
                                    ),
                                    const Icon(
                                      Icons.schedule_rounded,
                                      size: 18,
                                      color: AppColors.mutedGray,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      ContentLocaleResolver
                                          .learnEstimatedDuration(
                                        estimatedMinutes: spec.estimatedMinutes,
                                        estimatedSeconds: spec.estimatedSeconds,
                                        locale: locale,
                                      ),
                                      style: textStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.charcoal,
                                      ),
                                    ),
                                  ],
                                ),
                                if (_showGoalCard) ...[
                                  const SizedBox(height: AppSpacing.lg),
                                  Container(
                                    width: double.infinity,
                                    padding:
                                        const EdgeInsets.all(AppSpacing.md),
                                    decoration: BoxDecoration(
                                      color: AppColors.landingCream,
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          ContentLocaleResolver
                                              .learnLessonGoalSectionLabel(
                                                  locale),
                                          style: textStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.landingBrown,
                                          ),
                                        ),
                                        const SizedBox(height: AppSpacing.xs),
                                        Text(
                                          blurb,
                                          style: textStyle(
                                            fontSize: 14,
                                            height: 1.45,
                                            color: AppColors.landingBrown,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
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
                    if (_needsDealPrep && !dealPrepDone) ...[
                      DescribeItDealPrepProgress(
                        loaded: dealPrepLoaded,
                        total: dealPrepTotal,
                        failed: dealPrepFailed,
                        english: en,
                        onRetry: () =>
                            unawaited(prepareDescribeItDeal(widget.itemId)),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    if (!affordable && !_starting) ...[
                      const RewardedBananaCard(),
                      const InviteFriendsCard(),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    PrimaryButton(
                      label: playLabel,
                      enabled: canPlay,
                      leading: spec.bananaCost > 0
                          ? _BananaCostLeading(
                              enabled: canPlay,
                              cost: spec.bananaCost,
                            )
                          : null,
                      onPressed: canPlay ? _play : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimeHopIntroHero extends StatelessWidget {
  const _TimeHopIntroHero({required this.english, required this.blurb});

  final bool english;
  final String blurb;

  @override
  Widget build(BuildContext context) {
    final textStyle = english ? AppTheme.latin : AppTheme.thai;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF8587F4), Color(0xFF6366F1), Color(0xFF37309B)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withValues(alpha: 0.20),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Time Hop',
                  style: AppTheme.latin(
                    fontSize: 29,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'YESTERDAY · NOW · TOMORROW',
                  style: AppTheme.latin(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFE8E8FF),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  blurb,
                  style:
                      textStyle(fontSize: 14, height: 1.4, color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 104,
            height: 104,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(23),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF101056).withValues(alpha: 0.30),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(23),
              child: Image.asset(
                'assets/images/time_hop/game_icon.webp',
                fit: BoxFit.cover,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BananaCostLeading extends StatelessWidget {
  const _BananaCostLeading({required this.enabled, required this.cost});

  final bool enabled;
  final int cost;

  @override
  Widget build(BuildContext context) {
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
            errorBuilder: (_, __, ___) => Text('🍌', style: AppTheme.emoji(16)),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '$cost',
          style: AppTheme.latin(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: costColor,
          ),
        ),
      ],
    );
  }
}

/// Path games use the big art; See & Say from the Games tab keeps its banner.
bool _usesIntroArt(MinigamePlayIntroSpec spec) {
  switch (spec.kind) {
    case MinigamePlayKind.describeIt:
      return spec.fromFoundation;
    case MinigamePlayKind.emojiSpeak:
    case MinigamePlayKind.listenUp:
    case MinigamePlayKind.listenDrill:
      return true;
    case MinigamePlayKind.sayIt:
    case MinigamePlayKind.newWords:
    case MinigamePlayKind.timeHop:
      return false;
  }
}
