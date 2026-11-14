import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/basics_lessons.dart';

class BasicsLessonIcon extends StatelessWidget {
  const BasicsLessonIcon({
    super.key,
    required this.lesson,
    this.size = 32,
    this.grayscale = false,
  });

  final BasicsLesson lesson;
  final double size;
  final bool grayscale;

  @override
  Widget build(BuildContext context) {
    final iconAsset = lesson.iconAsset;
    Widget child;
    if (iconAsset != null) {
      child = Image.asset(
        iconAsset,
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => Text(
          lesson.emoji,
          style: AppTheme.emoji(size),
          textAlign: TextAlign.center,
        ),
      );
    } else {
      child = Text(
        lesson.emoji,
        style: AppTheme.emoji(size),
        textAlign: TextAlign.center,
      );
    }

    if (!grayscale) return child;

    return ColorFiltered(
      colorFilter: const ColorFilter.matrix(<double>[
        0.2126,
        0.7152,
        0.0722,
        0,
        0,
        0.2126,
        0.7152,
        0.0722,
        0,
        0,
        0.2126,
        0.7152,
        0.0722,
        0,
        0,
        0,
        0,
        0,
        1,
        0,
      ]),
      child: child,
    );
  }
}
