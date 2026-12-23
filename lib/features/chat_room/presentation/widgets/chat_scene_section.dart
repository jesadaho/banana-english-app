import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/conversation_cover_image.dart';
import '../../../../domain/entities/entities.dart';
import '../../../describe_it/presentation/widgets/describe_it_prompt_card.dart';
import 'roleplay_intro_scaffold.dart';
import 'speaking_status_chip.dart';

class ChatSceneSection extends StatelessWidget {
  const ChatSceneSection({
    super.key,
    this.bannerAsset,
    this.coverSimulationId,
    this.fallbackEmoji = '🍌',
    this.isSpeaking = false,
    this.isPreparingTts = false,
    this.roleplayIntro,
    this.roleplayNpc,
    this.lessonProgressStep,
    this.lessonProgressMax = 8,
    this.progressScores,
    this.placementDebug,
    this.heroBackgroundAsset,
    this.animatedTeacher,
    this.placementTeacherMaxHeight,
    this.mouthSyncDebug,
    this.visual,
    this.onReturnToTeacher,
    this.v2 = false,
    this.fullBleed = false,
  });

  final String? bannerAsset;

  /// Conversation cover id. Storage is tried before [bannerAsset].
  final String? coverSimulationId;
  final String fallbackEmoji;
  final bool isSpeaking;
  final bool isPreparingTts;
  final Widget? animatedTeacher;
  final Widget? mouthSyncDebug;

  /// Interactive scenario / lesson turn visual cue.
  final TurnVisualCue? visual;

  /// Focus-image layout: return to teacher + avatar side by side.
  final VoidCallback? onReturnToTeacher;

  /// Roleplay Intro turn — no card yet (button starts roleplay).
  final RoleplayIntroPrompt? roleplayIntro;

  /// Active roleplay NPC — hero purple overlay + card fade-in.
  final RoleplayNpcPrompt? roleplayNpc;

  /// Teaching progress (1-based). Hidden during active roleplay / when null.
  final int? lessonProgressStep;
  final int lessonProgressMax;

  /// Placement scores (null / 0 / 1 / 2). When set, the bar is 20 colored slots.
  final List<int?>? progressScores;

  /// Latest placement scoring reason shown under the bar.
  final Map<String, dynamic>? placementDebug;

  /// Hero scene art behind Teacher B (Free Talk park / lesson classroom).
  final String? heroBackgroundAsset;

  final double? placementTeacherMaxHeight;

  /// Foundation chapters 1–2 lesson room: studio classroom still, no teacher overlay.
  final bool v2;

  /// The picture goes to the edges of the screen, behind the header.
  final bool fullBleed;

  bool get _showRoleplayScene => roleplayIntro == null && roleplayNpc != null;

  bool get _showScenarioVisual =>
      visual != null &&
      visual!.layout != null &&
      (visual!.imageAsset?.startsWith('assets/') ?? false);

  TurnVisualLayout? get _visualLayout => visual?.layout;

  @override
  Widget build(BuildContext context) {
    if (_showScenarioVisual && _visualLayout == TurnVisualLayout.focusImage) {
      return _FocusImageVisualSection(
        visual: visual!,
        fallbackEmoji: fallbackEmoji,
        isSpeaking: isSpeaking,
        isPreparingTts: isPreparingTts,
        onReturnToTeacher: onReturnToTeacher,
        lessonProgressStep: lessonProgressStep,
        lessonProgressMax: lessonProgressMax,
        progressScores: progressScores,
        placementDebug: placementDebug,
      );
    }

    final showRoleplayScene = _showRoleplayScene;
    final npc = roleplayNpc;
    final besideTeacher =
        _showScenarioVisual && _visualLayout == TurnVisualLayout.besideTeacher;
    // With talking teacher avatar, scene art is full-bleed behind the teacher
    // (not a side card). Side-by-side only when there is no animated teacher.
    final besideTeacherSplit = besideTeacher && animatedTeacher == null;
    final sceneHeroAsset =
        animatedTeacher != null && AppConstants.freeTalkUseHeroBgImage
            ? (visual?.imageAsset != null &&
                    visual!.imageAsset!.startsWith('assets/')
                ? visual!.imageAsset
                : heroBackgroundAsset)
            : null;
    final showTeacherSpeaking =
        !showRoleplayScene && (isSpeaking || isPreparingTts);
    final step = lessonProgressStep;
    final showLessonProgress =
        !showRoleplayScene && step != null && step > 0 && lessonProgressMax > 0;
    final showStageTeacher =
        animatedTeacher != null && !showRoleplayScene && !besideTeacherSplit;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: fullBleed ? 0 : AppSpacing.md),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(fullBleed
            ? 0
            : v2
                ? 28
                : 20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _RemoteVisualSplitStage(
              imageUrl: showStageTeacher ? visual?.imageUrl : null,
              fullBleed: fullBleed,
              teacherMaxHeight: placementTeacherMaxHeight,
              stage: Stack(
                fit: StackFit.expand,
                children: [
                  // A film draws its own background.
                  if (!fullBleed)
                  _SceneBackground(
                    assetPath: animatedTeacher != null ? null : bannerAsset,
                    coverSimulationId:
                        animatedTeacher != null ? null : coverSimulationId,
                    useFreeTalkColorBg: animatedTeacher != null,
                    heroBackgroundAsset: sceneHeroAsset,
                    fallbackEmoji: fallbackEmoji,
                    alignment: v2 ? Alignment.center : Alignment.topCenter,
                  ),
                  // Teacher B animated avatar (Free Talk / intro / lessons
                  // lip sync). Fixed layout — chip overlays (no size jump).
                  if (showStageTeacher)
                    v2
                        ? Positioned.fill(child: animatedTeacher!)
                        : Align(
                            alignment: Alignment.bottomCenter,
                            child: animatedTeacher!,
                          ),
                  // Full bleed, the words below already say so.
                  if (showTeacherSpeaking && !fullBleed)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: AppSpacing.md,
                      child: IgnorePointer(
                        child: Center(
                          child: SpeakingStatusChip(
                            isSpeaking: isSpeaking,
                            isPreparingTts: isPreparingTts,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            // Soft purple wash once roleplay starts.
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: showRoleplayScene ? 1 : 0,
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOut,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          RoleplayColors.purple.withValues(alpha: 0.55),
                          RoleplayColors.purple.withValues(alpha: 0.32),
                          RoleplayColors.purple.withValues(alpha: 0.12),
                        ],
                        stops: const [0.0, 0.5, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Lesson teaching progress — not shown during roleplay.
            if (showLessonProgress)
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: IgnorePointer(
                  child: _LessonTeachingProgressBar(
                    step: step,
                    stepMax: lessonProgressMax,
                    scores: progressScores,
                    debug: placementDebug,
                    v2: v2,
                  ),
                ),
              ),
            // Roleplay card fades in after "เริ่ม Roleplay" — centered on hero.
            if (npc != null)
              Positioned.fill(
                child: IgnorePointer(
                  ignoring: !showRoleplayScene,
                  child: AnimatedOpacity(
                    opacity: showRoleplayScene ? 1 : 0,
                    duration: const Duration(milliseconds: 560),
                    curve: Curves.easeOutCubic,
                    child: AnimatedSlide(
                      offset: showRoleplayScene
                          ? Offset.zero
                          : const Offset(0, -0.08),
                      duration: const Duration(milliseconds: 560),
                      curve: Curves.easeOutCubic,
                      child: LayoutBuilder(
                        builder: (context, cardConstraints) {
                          // Flat banner ONLY when scene height is very tight.
                          final compact = cardConstraints.maxHeight < 144;
                          final ultraCompact = cardConstraints.maxHeight < 99;
                          return Align(
                            alignment: Alignment.center,
                            child: RoleplayHeroCard.fromNpc(
                              npc,
                              isNpcSpeaking: showRoleplayScene && isSpeaking,
                              isPreparingTts:
                                  showRoleplayScene && isPreparingTts,
                              compact: compact,
                              ultraCompact: ultraCompact,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            // Lip sync debug HUD (Settings → Chat debug logs).
            if (mouthSyncDebug != null && !showRoleplayScene)
              Positioned(
                top: 8,
                left: 8,
                child: mouthSyncDebug!,
              ),
            if (besideTeacherSplit)
              Positioned.fill(
                child: _BesideTeacherVisual(
                  imageAsset: visual!.imageAsset!,
                  animatedTeacher: animatedTeacher,
                  fallbackEmoji: fallbackEmoji,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Remote stimulus card: the teacher stage slides into the left 35%, then the
/// card fades in on the right 65%. Hiding plays the sequence in reverse.
class _RemoteVisualSplitStage extends StatefulWidget {
  const _RemoteVisualSplitStage({
    required this.stage,
    this.imageUrl,
    this.fullBleed = false,
    this.teacherMaxHeight,
  });

  final Widget stage;
  final String? imageUrl;

  /// The stage goes to the edges of the screen: beside a card it gets smaller
  /// instead of being cut, so the whole face stays in view.
  final bool fullBleed;
  final double? teacherMaxHeight;

  @override
  State<_RemoteVisualSplitStage> createState() =>
      _RemoteVisualSplitStageState();
}

class _RemoteVisualSplitStageState extends State<_RemoteVisualSplitStage>
    with SingleTickerProviderStateMixin {
  static const _phoneTeacherFraction = 0.35;
  static const _tabletTeacherFraction = 0.28;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );
  late final Animation<double> _split = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0, 0.55, curve: Curves.easeOutCubic),
    reverseCurve: const Interval(0, 0.55, curve: Curves.easeInCubic),
  );
  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.55, 1, curve: Curves.easeOut),
  );

  /// Kept while reversing so the card fades out instead of vanishing.
  String? _shownUrl;

  @override
  void initState() {
    super.initState();
    _shownUrl = _normalized(widget.imageUrl);
    if (_shownUrl != null) _controller.value = 1;
  }

  @override
  void didUpdateWidget(covariant _RemoteVisualSplitStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = _normalized(widget.imageUrl);
    if (next != null) {
      _shownUrl = next;
      _controller.forward();
    } else if (_shownUrl != null) {
      _controller.reverse();
    }
  }

  /// Next card slides in from the right; the previous one drifts left.
  static Widget _cardSwapTransition(Widget child, Animation<double> animation) {
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final t = animation.value;
        final outgoing = animation.status == AnimationStatus.reverse;
        final dx = (1 - t) * (outgoing ? -0.18 : 0.18);
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: FractionalTranslation(
            translation: Offset(dx, 0),
            child: Transform.scale(scale: 0.94 + 0.06 * t, child: child),
          ),
        );
      },
    );
  }

  static String? _normalized(String? url) {
    final trimmed = url?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        return AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final split = _split.value;
            final teacherMaxHeight = widget.teacherMaxHeight;
            final hasSeparateCards = teacherMaxHeight != null;
            final teacherFraction = widget.fullBleed
                ? .45
                : hasSeparateCards
                    ? _tabletTeacherFraction
                    : _phoneTeacherFraction;
            final stageScale = widget.fullBleed ? 1 - .44 * split : 1.0;
            final stageWidth = width * (1 - (1 - teacherFraction) * split);
            final stageHeight = teacherMaxHeight == null
                ? height
                : height.clamp(0.0, teacherMaxHeight);
            final url = _shownUrl;
            return Stack(
              children: [
                if (url != null && _controller.value > 0)
                  Positioned(
                    left: hasSeparateCards
                        ? stageWidth + AppSpacing.sm * split
                        : stageWidth - 20,
                    top: 0,
                    bottom: 0,
                    right: 0,
                    child: ColoredBox(
                      color: AppColors.creamBackground,
                      child: Padding(
                        padding: widget.fullBleed
                            // Clear of the header above and the sheet below.
                            ? EdgeInsets.fromLTRB(
                                20,
                                MediaQuery.viewPaddingOf(context).top + 76,
                                0,
                                28,
                              )
                            : hasSeparateCards
                                ? EdgeInsets.zero
                                : const EdgeInsets.only(left: 20),
                        child: Opacity(
                          opacity: _fade.value,
                          child: Align(
                            alignment: hasSeparateCards
                                ? Alignment.bottomCenter
                                : Alignment.center,
                            child: Padding(
                              padding: hasSeparateCards
                                  ? EdgeInsets.zero
                                  : const EdgeInsets.all(10),
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 480),
                                switchInCurve: Curves.easeOutCubic,
                                switchOutCurve: Curves.easeInCubic,
                                transitionBuilder: _cardSwapTransition,
                                child: DescribeItSceneImage(
                                  key: ValueKey(url),
                                  imageUrl: url,
                                  debugLabel: 'scenario',
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  left: 0,
                  bottom: 0,
                  height: stageHeight,
                  width: stageWidth,
                  child: ClipRRect(
                    borderRadius: hasSeparateCards
                        ? BorderRadius.circular(20)
                        : BorderRadius.horizontal(
                            right: Radius.circular(20 * split),
                          ),
                    child: OverflowBox(
                      alignment: widget.fullBleed
                          ? Alignment.topCenter
                          : Alignment.center,
                      minWidth: width,
                      maxWidth: width,
                      minHeight: stageHeight / stageScale,
                      maxHeight: stageHeight / stageScale,
                      child: Transform.scale(
                        scale: stageScale,
                        alignment: Alignment.topCenter,
                        child: widget.stage,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

/// Frosted top strip: teaching progress only (hidden in roleplay).
class _LessonTeachingProgressBar extends StatelessWidget {
  const _LessonTeachingProgressBar({
    required this.step,
    required this.stepMax,
    this.scores,
    this.debug,
    this.v2 = false,
  });

  final int step;
  final int stepMax;
  final List<int?>? scores;
  final Map<String, dynamic>? debug;
  final bool v2;

  @override
  Widget build(BuildContext context) {
    final scored = scores;
    final safeMax = scored != null && scored.isNotEmpty
        ? scored.length
        : (stepMax <= 0 ? 1 : stepMax);
    final safeStep = step.clamp(1, safeMax);

    return Container(
      padding: v2
          ? const EdgeInsets.fromLTRB(14, 13, 14, 8)
          : const EdgeInsets.fromLTRB(14, 12, 14, 16),
      decoration: v2
          ? null
          : BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.white.withValues(alpha: 0.96),
                  AppColors.white.withValues(alpha: 0.82),
                  AppColors.white.withValues(alpha: 0.0),
                ],
                stops: const [0.0, 0.7, 1.0],
              ),
            ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: scored != null && scored.isNotEmpty
                    ? _PlacementScoreTrack(
                        scores: scored,
                        currentIndex: safeStep - 1,
                      )
                    : v2
                        ? Container(
                            height: 14,
                            decoration: BoxDecoration(
                              color: const Color(0xFFCDE9F8),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor:
                                    (safeStep / safeMax).clamp(0.0, 1.0),
                                heightFactor: 1,
                                child: const DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: Color(0xFF4FB0F0),
                                    borderRadius:
                                        BorderRadius.all(Radius.circular(14)),
                                  ),
                                ),
                              ),
                            ),
                          )
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: safeStep / safeMax,
                              minHeight: 10,
                              borderRadius: BorderRadius.circular(999),
                              backgroundColor:
                                  AppColors.everydayEnglishSky.withValues(
                                alpha: 0.22,
                              ),
                              color: AppColors.everydayEnglishSky,
                            ),
                          ),
              ),
              const SizedBox(width: 10),
              v2
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xE6FFFDF7),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$safeStep / $safeMax',
                        style: AppTheme.latin(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF2D2722),
                        ),
                      ),
                    )
                  : Text(
                      '$safeStep / $safeMax',
                      style: AppTheme.latin(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.charcoal,
                      ),
                    ),
            ],
          ),
          if (_placementDebugText(debug) != null) ...[
            const SizedBox(height: 6),
            Text(
              _placementDebugText(debug)!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.thai(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.charcoal,
                height: 1.3,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String? _placementDebugText(Map<String, dynamic>? debug) {
  if (debug == null || debug.isEmpty) return null;
  final id = '${debug['questionId'] ?? ''}'.trim();
  final score = debug['score'];
  final reason = '${debug['reason'] ?? ''}'.trim();
  final parts = [
    if (id.isNotEmpty) id,
    if (score is num) '$score',
    if (reason.isNotEmpty) reason,
  ];
  if (parts.isEmpty) return null;
  return parts.join(' · ');
}

class _PlacementScoreTrack extends StatelessWidget {
  const _PlacementScoreTrack({
    required this.scores,
    required this.currentIndex,
  });

  final List<int?> scores;
  final int currentIndex;

  Color _fillFor(int? score) {
    if (score == 2) return AppColors.missionCompletedGreen;
    if (score == 1) return AppColors.bananaYellow;
    if (score == 0) return AppColors.charcoal;
    if (score == -1) return const Color(0xFF7C3AED);
    return AppColors.skillTrack;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 10,
      child: Row(
        children: [
          for (var i = 0; i < scores.length; i++) ...[
            if (i > 0) const SizedBox(width: 2),
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: _fillFor(scores[i]),
                  borderRadius: BorderRadius.circular(999),
                  border: i == currentIndex && scores[i] == null
                      ? Border.all(color: AppColors.headingBrown, width: 1.2)
                      : null,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SceneBackground extends StatelessWidget {
  const _SceneBackground({
    required this.assetPath,
    required this.fallbackEmoji,
    this.coverSimulationId,
    this.useFreeTalkColorBg = false,
    this.heroBackgroundAsset,
    this.alignment = Alignment.topCenter,
  });

  final String? assetPath;
  final String? coverSimulationId;
  final bool useFreeTalkColorBg;
  final String? heroBackgroundAsset;
  final String fallbackEmoji;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    if (useFreeTalkColorBg || heroBackgroundAsset != null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          const _FreeTalkHeroColorBg(),
          if (heroBackgroundAsset != null)
            Image.asset(
              heroBackgroundAsset!,
              fit: BoxFit.cover,
              alignment: alignment,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
        ],
      );
    }

    final coverId = coverSimulationId;
    if (coverId != null && coverId.isNotEmpty) {
      return ConversationCoverImage(
        simulationId: coverId,
        localAsset: assetPath,
        fit: BoxFit.cover,
        alignment: alignment,
        fallback: _FallbackScene(emoji: fallbackEmoji),
      );
    }

    if (assetPath == null || assetPath!.isEmpty) {
      return _FallbackScene(emoji: fallbackEmoji);
    }

    return Image.asset(
      assetPath!,
      fit: BoxFit.cover,
      alignment: alignment,
      errorBuilder: (_, __, ___) => _FallbackScene(emoji: fallbackEmoji),
    );
  }
}

/// Placeholder until custom Free Talk hero art is dropped in
/// [AppConstants.freeTalkHeroBgAsset].
class _FreeTalkHeroColorBg extends StatelessWidget {
  const _FreeTalkHeroColorBg();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.creamBackground,
            Color(0xFFF3F0EB),
            Color(0xFFE8E4DE),
          ],
          stops: [0.0, 0.55, 1.0],
        ),
      ),
    );
  }
}

class _BesideTeacherVisual extends StatelessWidget {
  const _BesideTeacherVisual({
    required this.imageAsset,
    required this.fallbackEmoji,
    this.animatedTeacher,
  });

  final String imageAsset;
  final String fallbackEmoji;
  final Widget? animatedTeacher;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 8, right: 4),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: Image.asset(
                  imageAsset,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      _FallbackScene(emoji: fallbackEmoji),
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: animatedTeacher ?? _FallbackScene(emoji: fallbackEmoji),
          ),
        ),
      ],
    );
  }
}

class _FocusImageVisualSection extends StatelessWidget {
  const _FocusImageVisualSection({
    required this.visual,
    required this.fallbackEmoji,
    required this.isSpeaking,
    required this.isPreparingTts,
    this.onReturnToTeacher,
    this.lessonProgressStep,
    this.lessonProgressMax = 8,
    this.progressScores,
    this.placementDebug,
  });

  final TurnVisualCue visual;
  final String fallbackEmoji;
  final bool isSpeaking;
  final bool isPreparingTts;
  final VoidCallback? onReturnToTeacher;
  final int? lessonProgressStep;
  final int lessonProgressMax;
  final List<int?>? progressScores;
  final Map<String, dynamic>? placementDebug;

  @override
  Widget build(BuildContext context) {
    final asset = visual.imageAsset!;
    final showSpeaking = isSpeaking || isPreparingTts;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              asset,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              errorBuilder: (_, __, ___) =>
                  _FallbackScene(emoji: fallbackEmoji),
            ),
            if (lessonProgressStep != null &&
                lessonProgressStep! > 0 &&
                lessonProgressMax > 0)
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: IgnorePointer(
                  child: _LessonTeachingProgressBar(
                    step: lessonProgressStep!,
                    stepMax: lessonProgressMax,
                    scores: progressScores,
                    debug: placementDebug,
                  ),
                ),
              ),
            Positioned(
              top: 10,
              right: 10,
              child: Material(
                color: AppColors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(999),
                child: InkWell(
                  onTap: onReturnToTeacher,
                  borderRadius: BorderRadius.circular(999),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.person_rounded,
                          size: 18,
                          color: AppColors.landingBrown,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'ครู',
                          style: AppTheme.thai(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.landingBrown,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (showSpeaking)
              Positioned(
                left: 0,
                right: 0,
                bottom: AppSpacing.md,
                child: IgnorePointer(
                  child: Center(
                    child: SpeakingStatusChip(
                      isSpeaking: isSpeaking,
                      isPreparingTts: isPreparingTts,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FallbackScene extends StatelessWidget {
  const _FallbackScene({required this.emoji});

  final String emoji;

  static const _teacherAsset = 'assets/images/home/teacher_banana.webp';

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.creamBackground,
            AppColors.bananaYellow.withValues(alpha: 0.25),
          ],
        ),
      ),
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Image.asset(
            _teacherAsset,
            fit: BoxFit.contain,
            height: 220,
            errorBuilder: (_, __, ___) =>
                Text(emoji, style: const TextStyle(fontSize: 72)),
          ),
        ],
      ),
    );
  }
}
