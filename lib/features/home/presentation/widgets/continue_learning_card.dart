import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../domain/entities/entities.dart';
import '../../../../domain/simulation_display.dart';
import '../../../subscription/subscription_access.dart';

class ContinueLearningCard extends ConsumerStatefulWidget {
  const ContinueLearningCard({
    super.key,
    required this.series,
    required this.simulations,
    required this.bananaBalance,
    required this.onStart,
    this.initialIndex = 0,
    this.switchProgress,
  });

  final Series series;
  final List<SimulationConfig> simulations;
  final int bananaBalance;
  final void Function(SimulationConfig simulation) onStart;
  final int initialIndex;

  /// Full chapter-switch controller (0–1 over ~450ms). When set, this card is
  /// the *incoming* hero and plays progress-dot + CTA entrance pops.
  final Animation<double>? switchProgress;

  @override
  ConsumerState<ContinueLearningCard> createState() =>
      _ContinueLearningCardState();
}

class _ContinueLearningCardState extends ConsumerState<ContinueLearningCard> {
  late final PageController _controller;
  late int _currentPage;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialIndex.clamp(0, widget.simulations.length - 1);
    _controller = PageController(initialPage: _currentPage);
  }

  @override
  void didUpdateWidget(covariant ContinueLearningCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    final maxIndex = widget.simulations.length - 1;
    if (maxIndex < 0) return;

    final targetIndex = widget.initialIndex.clamp(0, maxIndex);
    if (targetIndex == _currentPage) return;

    _currentPage = targetIndex;
    if (_controller.hasClients) {
      unawaited(
        _controller.animateToPage(
          targetIndex,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
        ),
      );
    } else {
      _controller = PageController(initialPage: targetIndex);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _isCompleted(int index) {
    final simId = widget.simulations[index].simulationId;
    for (final mission in widget.series.missions) {
      if (mission.simulationId == simId) return mission.isCompleted;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);

    return Container(
      height: 330,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.1),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: widget.simulations.length,
            onPageChanged: (index) => setState(() => _currentPage = index),
            itemBuilder: (context, index) {
              return _MissionPage(
                simulation: widget.simulations[index],
                locale: locale,
              );
            },
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm + 2,
                AppSpacing.md,
                0,
              ),
              child: _SeriesHeader(
                series: widget.series,
                currentPage: _currentPage,
                isCompleted: _isCompleted,
                switchProgress: widget.switchProgress,
                locale: locale,
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.md,
              ),
              child: _StartButton(
                simulation: widget.simulations[_currentPage],
                isCompleted: _isCompleted(_currentPage),
                canStart: watchCanAffordBananas(
                  ref,
                  widget.bananaBalance,
                  widget.simulations[_currentPage].bananaCost,
                ),
                onStart: () => widget.onStart(widget.simulations[_currentPage]),
                switchProgress: widget.switchProgress,
                locale: locale,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StartButton extends StatelessWidget {
  const _StartButton({
    required this.simulation,
    required this.isCompleted,
    required this.canStart,
    required this.onStart,
    required this.locale,
    this.switchProgress,
  });

  final SimulationConfig simulation;
  final bool isCompleted;
  final bool canStart;
  final VoidCallback onStart;
  final ContentLocale locale;
  final Animation<double>? switchProgress;

  @override
  Widget build(BuildContext context) {
    final isPracticeAgain = canStart && isCompleted;
    final label = canStart
        ? (isCompleted
            ? ContentLocaleResolver.practiceAgainLabel(locale)
            : ContentLocaleResolver.startSpeakingLabel(locale))
        : ContentLocaleResolver.notEnoughBananasLabel(
            simulation.bananaCost,
            locale,
          );
    final textStyle = ContentLocaleResolver.isEnglish(locale)
        ? AppTheme.latin
        : AppTheme.thai;

    final Widget button;
    if (isPracticeAgain) {
      const brown = AppColors.homeCtaBrown;
      button = SizedBox(
        height: 56,
        child: OutlinedButton.icon(
          onPressed: onStart,
          icon: const Icon(Icons.refresh_rounded, size: 22, color: brown),
          label: Text(label),
          style: OutlinedButton.styleFrom(
            foregroundColor: brown,
            backgroundColor: Colors.white.withValues(alpha: 0.65),
            side: const BorderSide(color: brown, width: 1.5),
            elevation: 0,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: textStyle(
              fontWeight: AppTheme.buttonWeight,
              fontSize: 18,
            ),
          ),
        ),
      );
    } else {
      button = SizedBox(
        height: 56,
        child: ElevatedButton.icon(
          onPressed: canStart ? onStart : null,
          icon: Icon(
            Icons.mic_rounded,
            size: 20,
            color: canStart ? AppColors.charcoal : AppColors.mutedGray,
          ),
          label: Text(label),
          style: ElevatedButton.styleFrom(
            backgroundColor: canStart
                ? AppColors.bananaYellow
                : AppColors.white.withValues(alpha: 0.75),
            foregroundColor: AppColors.charcoal,
            disabledBackgroundColor: AppColors.white.withValues(alpha: 0.6),
            disabledForegroundColor: AppColors.mutedGray,
            elevation: 0,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: textStyle(
              fontWeight: AppTheme.buttonWeight,
              fontSize: 18,
            ),
          ),
        ),
      );
    }

    final progress = switchProgress;
    if (progress == null) return button;

    return AnimatedBuilder(
      animation: progress,
      builder: (context, child) {
        // CTA pop: 320–350ms → 0.71–0.78
        final t = ((progress.value - 0.71) / 0.07).clamp(0.0, 1.0);
        final scale = 0.97 + (0.03 * Curves.easeOut.transform(t));
        return Transform.scale(scale: scale, child: child);
      },
      child: button,
    );
  }
}

class _MissionPage extends StatelessWidget {
  const _MissionPage({required this.simulation, required this.locale});

  final SimulationConfig simulation;
  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    final briefing = simulation.withBriefing;
    final title = ContentLocaleResolver.isEnglish(locale)
        ? briefing.displayEnglishMissionTitle
        : briefing.displayMissionTitle;
    final titleStyle = ContentLocaleResolver.isEnglish(locale)
        ? AppTheme.latin
        : AppTheme.thai;

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(child: _FullCardBackground(briefing: briefing)),
        const Positioned.fill(child: _TopDarkGradient()),
        const Positioned.fill(child: _LeftDarkGradient()),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.max,
          children: [
            const Spacer(),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                // Reserve room for the fixed Start button (56 + margins).
                56 + AppSpacing.md + AppSpacing.sm + 4,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 210,
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: titleStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.white,
                        height: 1.1,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm + 2),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _MissionChip(
                        leading: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.accentGreen,
                            shape: BoxShape.circle,
                          ),
                        ),
                        label: ContentLocaleResolver.difficultyValue(
                          simulation.difficulty,
                          locale,
                        ),
                      ),
                      _MissionChip(
                        leading: const Icon(
                          Icons.schedule_rounded,
                          size: 13,
                          color: AppColors.white,
                        ),
                        label: ContentLocaleResolver.minutesChip(
                          simulation.estimatedMinutes,
                          locale,
                        ),
                      ),
                      _MissionChip(
                        leading: Image.asset(
                          'assets/images/home/banana_icon.webp',
                          width: 14,
                          height: 14,
                          errorBuilder: (_, __, ___) =>
                              Text('🍌', style: AppTheme.emoji(11)),
                        ),
                        label: simulation.bananaCost == 1
                            ? '1 Ticket'
                            : '${simulation.bananaCost} Tickets',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SeriesHeader extends StatelessWidget {
  const _SeriesHeader({
    required this.series,
    required this.currentPage,
    required this.isCompleted,
    required this.locale,
    this.switchProgress,
  });

  final Series series;
  final int currentPage;
  final bool Function(int index) isCompleted;
  final ContentLocale locale;
  final Animation<double>? switchProgress;

  @override
  Widget build(BuildContext context) {
    final total = series.totalMissions > 0 ? series.totalMissions : 1;
    final en = ContentLocaleResolver.isEnglish(locale);
    final titleStyle = en ? AppTheme.latin : AppTheme.thai;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 0; i < total; i++) ...[
              if (i > 0)
                Expanded(
                  child: Container(
                    height: 2,
                    color: AppColors.white.withValues(alpha: 0.3),
                  ),
                ),
              _StepDot(
                number: i + 1,
                isCompleted: isCompleted(i),
                isCurrent: i == currentPage,
                switchProgress: switchProgress,
                staggerIndex: i,
                totalDots: total,
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Text(
          ContentLocaleResolver.completedMissions(
            series.completedMissions,
            total,
            locale,
          ),
          style: titleStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.white.withValues(alpha: 0.85),
          ),
        ),
      ],
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot({
    required this.number,
    required this.isCompleted,
    required this.isCurrent,
    this.switchProgress,
    this.staggerIndex = 0,
    this.totalDots = 1,
  });

  final int number;
  final bool isCompleted;
  final bool isCurrent;
  final Animation<double>? switchProgress;
  final int staggerIndex;
  final int totalDots;

  @override
  Widget build(BuildContext context) {
    final Color fillColor;
    if (isCompleted) {
      fillColor = AppColors.missionCompletedGreen;
    } else if (isCurrent) {
      fillColor = AppColors.bananaYellow;
    } else {
      fillColor = Colors.black.withValues(alpha: 0.3);
    }

    final borderColor = isCurrent
        ? AppColors.white
        : isCompleted
            ? AppColors.missionCompletedGreen
            : AppColors.white.withValues(alpha: 0.5);

    final dot = Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: fillColor,
        shape: BoxShape.circle,
        border: Border.all(
          color: borderColor,
          width: isCurrent ? 2 : 1.5,
        ),
      ),
      alignment: Alignment.center,
      child: isCompleted && !isCurrent
          ? const Icon(
              Icons.check_rounded,
              size: 13,
              color: AppColors.white,
            )
          : Text(
              '$number',
              style: AppTheme.latin(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: (isCompleted || isCurrent)
                    ? (isCompleted ? AppColors.white : AppColors.charcoal)
                    : AppColors.white,
              ),
            ),
    );

    final progress = switchProgress;
    if (progress == null) return dot;

    // Progress pop window: 250–320ms → 0.56–0.71, staggered per dot.
    final safeTotal = totalDots > 0 ? totalDots : 1;
    final slot = 0.15 / safeTotal;
    final start = 0.56 + (staggerIndex * slot);
    final end = (start + slot).clamp(0.0, 0.71);

    return AnimatedBuilder(
      animation: progress,
      builder: (context, child) {
        final t = ((progress.value - start) / (end - start).clamp(0.001, 1.0))
            .clamp(0.0, 1.0);
        final scale = Curves.easeOut.transform(t);
        return Opacity(
          opacity: t,
          child: Transform.scale(scale: 0.6 + 0.4 * scale, child: child),
        );
      },
      child: dot,
    );
  }
}

class _MissionChip extends StatelessWidget {
  const _MissionChip({required this.leading, required this.label});

  final Widget leading;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          leading,
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTheme.latin(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _FullCardBackground extends StatelessWidget {
  const _FullCardBackground({required this.briefing});

  final SimulationConfig briefing;

  @override
  Widget build(BuildContext context) {
    if (briefing.bannerAsset != null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: AppColors.creamBackground),
          Image.asset(
            briefing.bannerAsset!,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            errorBuilder: (_, __, ___) =>
                _FallbackBackground(emoji: briefing.bannerEmoji),
          ),
        ],
      );
    }
    return _FallbackBackground(emoji: briefing.bannerEmoji);
  }
}

class _FallbackBackground extends StatelessWidget {
  const _FallbackBackground({required this.emoji});

  final String emoji;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.bananaYellow.withValues(alpha: 0.55),
            AppColors.landingCream,
            AppColors.categoryYellow.withValues(alpha: 0.4),
          ],
        ),
      ),
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: AppSpacing.xl),
      child: Text(emoji, style: AppTheme.emoji(80)),
    );
  }
}

/// Dark scrim at the top so the series header + stepper stay legible.
class _TopDarkGradient extends StatelessWidget {
  const _TopDarkGradient();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.charcoal.withValues(alpha: 0.55),
            AppColors.charcoal.withValues(alpha: 0.18),
            Colors.transparent,
          ],
          stops: const [0.0, 0.22, 0.4],
        ),
      ),
    );
  }
}

/// Game-style dark scrim: strong on the left for text legibility, fading to
/// transparent on the right so the illustration stays visible.
class _LeftDarkGradient extends StatelessWidget {
  const _LeftDarkGradient();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Colors.black.withValues(alpha: 0.45),
            Colors.black.withValues(alpha: 0.30),
            Colors.black.withValues(alpha: 0.14),
            Colors.black.withValues(alpha: 0.03),
          ],
          stops: const [0.0, 0.38, 0.68, 1.0],
        ),
      ),
    );
  }
}
