import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../domain/entities/entities.dart';

class SpeakingSkillsRadar extends StatelessWidget {
  const SpeakingSkillsRadar({
    super.key,
    required this.skills,
    required this.locale,
  });

  final SpeakingSkills skills;
  final ContentLocale locale;

  static const _axes = [
    _RadarAxis('pronunciation', 0),
    _RadarAxis('fluency', 1),
    _RadarAxis('confidence', 2),
    _RadarAxis('vocabulary', 3),
    _RadarAxis('grammar', 4),
  ];

  @override
  Widget build(BuildContext context) {
    final scores = [
      skills.pronunciation,
      skills.fluency,
      skills.confidence,
      skills.vocabulary,
      skills.grammar,
    ];

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ContentLocaleResolver.speakingSkillsTitle(locale),
                  style: AppTheme.thai(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.landingBrown,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => _showInfoSheet(context),
                icon: const Icon(Icons.info_outline_rounded),
                color: AppColors.mutedGray,
                tooltip: ContentLocaleResolver.speakingSkillsInfoTitle(locale),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AspectRatio(
            aspectRatio: 1,
            child: CustomPaint(
              painter: _RadarChartPainter(
                scores: scores,
                labels: _axes
                    .map(
                      (a) => ContentLocaleResolver.speakingSkillLabel(
                        a.key,
                        locale,
                      ),
                    )
                    .toList(),
              ),
              child: const SizedBox.expand(),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              for (var i = 0; i < _axes.length; i++)
                _ScoreChip(
                  label: ContentLocaleResolver.speakingSkillLabel(
                    _axes[i].key,
                    locale,
                  ),
                  score: scores[i],
                ),
            ],
          ),
        ],
      ),
    );
  }

  void _showInfoSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ContentLocaleResolver.speakingSkillsInfoTitle(locale),
                  style: AppTheme.thai(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.landingBrown,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                for (final axis in _axes) ...[
                  Text(
                    ContentLocaleResolver.speakingSkillLabel(axis.key, locale),
                    style: AppTheme.thai(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.landingBrown,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    ContentLocaleResolver.speakingSkillInfo(axis.key, locale),
                    style: AppTheme.thai(
                      fontSize: 14,
                      height: 1.45,
                      color: AppColors.mutedGray,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _RadarAxis {
  const _RadarAxis(this.key, this.index);
  final String key;
  final int index;
}

class _ScoreChip extends StatelessWidget {
  const _ScoreChip({required this.label, required this.score});

  final String label;
  final double score;

  @override
  Widget build(BuildContext context) {
    final color =
        score >= 4.0 ? AppColors.accentGreen : const Color(0xFFFFA726);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        '$label ${score.toStringAsFixed(1)}',
        style: AppTheme.latin(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppColors.landingBrown,
        ),
      ),
    );
  }
}

class _RadarChartPainter extends CustomPainter {
  _RadarChartPainter({
    required this.scores,
    required this.labels,
  });

  final List<double> scores;
  final List<String> labels;

  static const _maxScore = 5.0;
  static const _rings = 5;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * 0.32;
    const sides = 5;
    final angleStep = (2 * math.pi) / sides;
    const startAngle = -math.pi / 2;

    final gridPaint = Paint()
      ..color = AppColors.cardBorder
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (var ring = 1; ring <= _rings; ring++) {
      final ringRadius = radius * (ring / _rings);
      final path = Path();
      for (var i = 0; i < sides; i++) {
        final angle = startAngle + angleStep * i;
        final point = Offset(
          center.dx + ringRadius * math.cos(angle),
          center.dy + ringRadius * math.sin(angle),
        );
        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      path.close();
      canvas.drawPath(path, gridPaint);
    }

    for (var i = 0; i < sides; i++) {
      final angle = startAngle + angleStep * i;
      canvas.drawLine(
        center,
        Offset(
          center.dx + radius * math.cos(angle),
          center.dy + radius * math.sin(angle),
        ),
        gridPaint,
      );
    }

    final dataPath = Path();
    for (var i = 0; i < sides; i++) {
      final normalized = (scores[i].clamp(0, _maxScore)) / _maxScore;
      final angle = startAngle + angleStep * i;
      final point = Offset(
        center.dx + radius * normalized * math.cos(angle),
        center.dy + radius * normalized * math.sin(angle),
      );
      if (i == 0) {
        dataPath.moveTo(point.dx, point.dy);
      } else {
        dataPath.lineTo(point.dx, point.dy);
      }
    }
    dataPath.close();

    canvas.drawPath(
      dataPath,
      Paint()
        ..color = AppColors.accentGreen.withValues(alpha: 0.25)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      dataPath,
      Paint()
        ..color = AppColors.accentGreen
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    for (var i = 0; i < sides; i++) {
      final normalized = (scores[i].clamp(0, _maxScore)) / _maxScore;
      final angle = startAngle + angleStep * i;
      final point = Offset(
        center.dx + radius * normalized * math.cos(angle),
        center.dy + radius * normalized * math.sin(angle),
      );
      canvas.drawCircle(point, 4, Paint()..color = AppColors.accentGreen);
    }

    for (var i = 0; i < sides; i++) {
      final angle = startAngle + angleStep * i;
      final labelRadius = radius + 28;
      final offset = Offset(
        center.dx + labelRadius * math.cos(angle),
        center.dy + labelRadius * math.sin(angle),
      );
      _drawLabel(canvas, labels[i], offset);
    }
  }

  void _drawLabel(Canvas canvas, String text, Offset center) {
    final builder = ui.ParagraphBuilder(
      ui.ParagraphStyle(
        textAlign: TextAlign.center,
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    )
      ..pushStyle(
        ui.TextStyle(color: AppColors.landingBrown),
      )
      ..addText(text);

    final paragraph = builder.build()
      ..layout(ui.ParagraphConstraints(width: 88));
    canvas.drawParagraph(
      paragraph,
      Offset(center.dx - 44, center.dy - paragraph.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _RadarChartPainter oldDelegate) {
    return oldDelegate.scores != scores || oldDelegate.labels != labels;
  }
}
