import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../domain/entities/entities.dart';
import '../../../../domain/simulation_display.dart';
import '../../domain/series_display.dart';

class LockedNextSeriesCard extends ConsumerWidget {
  const LockedNextSeriesCard({
    super.key,
    required this.series,
    required this.previousSeriesTitle,
    this.onSelectChapter,
    this.liftOffset = 0,
    this.opacity = 1,
  });

  final Series series;
  final String previousSeriesTitle;

  /// When the next chapter is unlocked, user must tap this to switch to it.
  final VoidCallback? onSelectChapter;

  /// Negative Y lifts the card during chapter-switch focus transfer.
  final double liftOffset;
  final double opacity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final child = series.isUnlocked
        ? _UnlockedNextChapterCard(
            series: series,
            onSelect: onSelectChapter,
            locale: locale,
          )
        : _LockedNextChapterCard(
            series: series,
            previousSeriesTitle: previousSeriesTitle,
            locale: locale,
          );

    return Opacity(
      opacity: opacity.clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(0, liftOffset),
        child: child,
      ),
    );
  }
}

class _UnlockedNextChapterCard extends StatefulWidget {
  const _UnlockedNextChapterCard({
    required this.series,
    required this.locale,
    this.onSelect,
  });

  final Series series;
  final ContentLocale locale;
  final VoidCallback? onSelect;

  @override
  State<_UnlockedNextChapterCard> createState() =>
      _UnlockedNextChapterCardState();
}

class _UnlockedNextChapterCardState extends State<_UnlockedNextChapterCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _sparkle;
  late final Animation<double> _sparkleScale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _scale = Tween<double>(begin: 0.95, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _sparkle = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.25, 1, curve: Curves.easeOut),
      ),
    );
    _sparkleScale = Tween<double>(begin: 0.6, end: 1).animate(_sparkle);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final series = widget.series;
    final locale = widget.locale;
    final en = ContentLocaleResolver.isEnglish(locale);
    final titleStyle = en ? AppTheme.latin : AppTheme.thai;
    final preview = series.missions.take(2).toList();
    final moreCount = series.missions.length - preview.length;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.scale(
          scale: _scale.value,
          alignment: Alignment.center,
          child: child,
        );
      },
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.unlockedChapterBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppColors.unlockedChapterBorder,
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.charcoal.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.missionCompletedGreen,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    ContentLocaleResolver.newChapterBadge(locale),
                    style: titleStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppColors.white,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color:
                            SeriesDisplay.iconBackgroundFor(series.coverImage),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.landingBrown.withValues(alpha: 0.1),
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Image.asset(
                          SeriesDisplay.coverAssetFor(series.coverImage),
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) =>
                              Text('✈️', style: AppTheme.emoji(24)),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            SeriesDisplay.titleFor(series, locale),
                            style: titleStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.charcoal,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            ContentLocaleResolver.newChapterUnlocked(locale),
                            style: titleStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.mutedGray,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    _SelectChapterArrow(onSelect: widget.onSelect),
                  ],
                ),
                if (preview.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final mission in preview)
                        _MissionPreviewChip(
                          emoji: SimulationBriefings.bannerEmojiFor(
                            mission.simulationId,
                          ),
                          label: _missionLabel(mission.simulationId, locale),
                        ),
                      if (moreCount > 0)
                        _MoreMissionsChip(count: moreCount, locale: locale),
                    ],
                  ),
                ],
              ],
            ),
            Positioned(
              top: -4,
              right: -2,
              child: FadeTransition(
                opacity: _sparkle,
                child: ScaleTransition(
                  scale: _sparkleScale,
                  child: Text('✨', style: AppTheme.emoji(18)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _missionLabel(String simulationId, ContentLocale locale) {
    if (ContentLocaleResolver.isEnglish(locale)) {
      final en = SimulationBriefings.englishTitleFor(simulationId);
      if (en.isNotEmpty) {
        return en.replaceAll(RegExp(r'[()]'), '').trim();
      }
    }
    final th = SimulationBriefings.simulationFor(simulationId)?.missionTitleTh;
    if (th != null && th.isNotEmpty) return th;
    final en = SimulationBriefings.englishTitleFor(simulationId);
    if (en.isNotEmpty) {
      return en.replaceAll(RegExp(r'[()]'), '').trim();
    }
    return simulationId;
  }
}

class _SelectChapterArrow extends StatefulWidget {
  const _SelectChapterArrow({this.onSelect});

  final VoidCallback? onSelect;

  @override
  State<_SelectChapterArrow> createState() => _SelectChapterArrowState();
}

class _SelectChapterArrowState extends State<_SelectChapterArrow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _press;
  late final Animation<double> _scale;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _press = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 90),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 1, end: 0.92)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.92, end: 1)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 55,
      ),
    ]).animate(_press);
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  Future<void> _handleTap() async {
    if (_busy || widget.onSelect == null) return;
    _busy = true;
    HapticFeedback.lightImpact();
    await _press.forward(from: 0);
    if (!mounted) return;
    widget.onSelect!();
    _busy = false;
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: Material(
        color: AppColors.missionCompletedGreen,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: _handleTap,
          child: const SizedBox(
            width: 48,
            height: 48,
            child: Icon(
              Icons.arrow_forward_rounded,
              color: AppColors.white,
              size: 26,
            ),
          ),
        ),
      ),
    );
  }
}

class _MoreMissionsChip extends StatelessWidget {
  const _MoreMissionsChip({required this.count, required this.locale});

  final int count;
  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    final style = ContentLocaleResolver.isEnglish(locale)
        ? AppTheme.latin
        : AppTheme.thai;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.landingCream,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppColors.landingBrown.withValues(alpha: 0.18),
        ),
      ),
      child: Text(
        ContentLocaleResolver.moreMissions(count, locale),
        style: style(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: AppColors.homeCtaBrown,
        ),
      ),
    );
  }
}

class _LockedNextChapterCard extends StatelessWidget {
  const _LockedNextChapterCard({
    required this.series,
    required this.previousSeriesTitle,
    required this.locale,
  });

  final Series series;
  final String previousSeriesTitle;
  final ContentLocale locale;

  static const _brownAccent = AppColors.landingBrown;
  static const _warmBorder = Color(0xFFE8DFD0);

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final titleStyle = en ? AppTheme.latin : AppTheme.thai;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: const Color(0xFFFDFCF7),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _warmBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.landingCream,
              shape: BoxShape.circle,
              border: Border.all(
                color: _brownAccent.withValues(alpha: 0.12),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: ColorFiltered(
                colorFilter: const ColorFilter.matrix(<double>[
                  0.2126,
                  0.7152,
                  0.0722,
                  0,
                  0,
                  0.1807,
                  0.6079,
                  0.0614,
                  0,
                  0,
                  0.0957,
                  0.3218,
                  0.0325,
                  0,
                  0,
                  0,
                  0,
                  0,
                  1,
                  0,
                ]),
                child: Image.asset(
                  SeriesDisplay.coverAssetFor(series.coverImage),
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) =>
                      Text('✈️', style: AppTheme.emoji(24)),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.lock_rounded,
                      size: 13,
                      color: _brownAccent.withValues(alpha: 0.75),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      ContentLocaleResolver.nextChapterLabel(locale),
                      style: titleStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _brownAccent.withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  SeriesDisplay.titleFor(series, locale),
                  style: titleStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.homeCtaBrown,
                  ),
                ),
                if (series.missions.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: 5,
                    runSpacing: 5,
                    children: [
                      for (final mission in series.missions.take(3))
                        _MissionPreviewChip(
                          emoji: SimulationBriefings.bannerEmojiFor(
                            mission.simulationId,
                          ),
                          label: _missionLabel(mission.simulationId, locale),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Container(
            width: 1,
            height: 88,
            color: _warmBorder,
          ),
          const SizedBox(width: AppSpacing.sm),
          SizedBox(
            width: 96,
            child: Column(
              children: [
                const _DashedLockBadge(),
                const SizedBox(height: AppSpacing.sm),
                Text.rich(
                  TextSpan(
                    style: titleStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: _brownAccent.withValues(alpha: 0.8),
                      height: 1.35,
                    ),
                    children: [
                      TextSpan(
                        text: ContentLocaleResolver.unlockHintPrefix(locale),
                      ),
                      TextSpan(
                        text: previousSeriesTitle,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      TextSpan(
                        text: ContentLocaleResolver.unlockHintSuffix(locale),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _missionLabel(String simulationId, ContentLocale locale) {
    if (ContentLocaleResolver.isEnglish(locale)) {
      final en = SimulationBriefings.englishTitleFor(simulationId);
      if (en.isNotEmpty) {
        return en.replaceAll(RegExp(r'[()]'), '').trim();
      }
    }
    final th = SimulationBriefings.simulationFor(simulationId)?.missionTitleTh;
    if (th != null && th.isNotEmpty) return th;
    final en = SimulationBriefings.englishTitleFor(simulationId);
    if (en.isNotEmpty) {
      return en.replaceAll(RegExp(r'[()]'), '').trim();
    }
    return simulationId;
  }
}

class _MissionPreviewChip extends StatelessWidget {
  const _MissionPreviewChip({
    required this.emoji,
    required this.label,
  });

  final String emoji;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.landingCream,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppColors.landingBrown.withValues(alpha: 0.18),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: AppTheme.emoji(9)),
          const SizedBox(width: 3),
          Text(
            label,
            style: AppTheme.latin(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppColors.homeCtaBrown,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedLockBadge extends StatelessWidget {
  const _DashedLockBadge();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: CustomPaint(
        painter: _DashedCirclePainter(
          color: AppColors.landingBrown.withValues(alpha: 0.35),
        ),
        child: Center(
          child: Icon(
            Icons.lock_rounded,
            size: 20,
            color: AppColors.landingBrown.withValues(alpha: 0.75),
          ),
        ),
      ),
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  _DashedCirclePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    const dashLength = 4.0;
    const gapLength = 3.5;
    final radius = size.width / 2 - 1;
    final center = Offset(size.width / 2, size.height / 2);
    final circumference = 2 * 3.1415926535 * radius;
    final dashCount = (circumference / (dashLength + gapLength)).floor();

    for (var i = 0; i < dashCount; i++) {
      final startAngle = (i * (dashLength + gapLength)) / radius;
      final sweepAngle = dashLength / radius;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle - 3.1415926535 / 2,
        sweepAngle,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
