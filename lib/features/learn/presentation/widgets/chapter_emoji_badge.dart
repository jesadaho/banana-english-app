import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class ChapterIconStyle {
  const ChapterIconStyle({
    required this.icon,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final Color background;
  final Color foreground;
}

/// Soft circle badge tinted with the **course** avatar color.
/// Completed chapters keep the course color and show a check.
class ChapterIconBadge extends StatelessWidget {
  const ChapterIconBadge({
    super.key,
    required this.style,
    this.emoji,
    this.enabled = true,
    this.completed = false,
    this.completedAccent,
    this.size = 36,
  });

  final ChapterIconStyle style;

  /// When set, shows this emoji instead of [style.icon] (unless completed).
  final String? emoji;
  final bool enabled;
  final bool completed;

  /// Course progress color for completed check (falls back to [style.foreground]).
  final Color? completedAccent;
  final double size;

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;

    if (!enabled) {
      bg = AppColors.mutedGray.withValues(alpha: 0.10);
      fg = AppColors.mutedGray.withValues(alpha: 0.55);
    } else if (completed) {
      final accent = completedAccent ?? style.foreground;
      bg = Color.alphaBlend(
        accent.withValues(alpha: 0.18),
        Colors.white,
      );
      fg = accent;
    } else {
      bg = style.background;
      fg = style.foreground;
    }

    final Widget child;
    final emojiText = emoji?.trim();
    if (completed) {
      child = Icon(Icons.check_rounded, size: size * 0.5, color: fg);
    } else if (emojiText != null && emojiText.isNotEmpty) {
      child = Opacity(
        opacity: enabled ? 1 : 0.55,
        child: Text(
          emojiText,
          style: TextStyle(fontSize: size * 0.48, height: 1),
        ),
      );
    } else {
      child = Icon(
        style.icon,
        size: size * 0.5,
        color: enabled ? fg : AppColors.mutedGray.withValues(alpha: 0.55),
      );
    }

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
      ),
      child: child,
    );
  }
}

/// Chapter icons share the parent course avatar palette
/// (Basics = yellow, Everyday English = blue).
abstract final class ChapterIcons {
  // Basics course avatar — soft yellow
  static const _basicsBg = Color(0xFFFFF3C4);
  static const _basicsFg = Color(0xFFD79A00);

  // Everyday English course avatar — soft blue
  static const _eeBg = Color(0xFFEAF4FF);
  static const _eeFg = Color(0xFF5B9BD5);

  // Pronunciation course avatar — soft red
  static const _pronBg = Color(0xFFFFEBEE);
  static const _pronFg = Color(0xFFE57373);

  static ChapterIconStyle forBasics(String chapterId) {
    final icon = switch (chapterId) {
      'first_contact' => Icons.waving_hand_rounded,
      'people_around_you' => Icons.groups_rounded,
      'numbers_daily_utility' => Icons.tag_rounded,
      'expressing_yourself' => Icons.chat_bubble_outline_rounded,
      _ => Icons.menu_book_rounded,
    };
    return ChapterIconStyle(
      icon: icon,
      background: _basicsBg,
      foreground: _basicsFg,
    );
  }

  static ChapterIconStyle forEverydayEnglish(String chapterId) {
    final icon = switch (chapterId) {
      'about_me' => Icons.waving_hand_rounded,
      'everyday_life' => Icons.location_city_rounded,
      'around_town' => Icons.location_city_rounded,
      'stories' => Icons.auto_stories_rounded,
      'daily_life' => Icons.restaurant_rounded,
      'social_life' => Icons.celebration_rounded,
      'tell_your_story' => Icons.menu_book_rounded,
      'future_plans' => Icons.rocket_launch_rounded,
      'life_experiences' => Icons.star_rounded,
      _ => Icons.menu_book_rounded,
    };
    return ChapterIconStyle(
      icon: icon,
      background: _eeBg,
      foreground: _eeFg,
    );
  }

  static ChapterIconStyle forPronunciation(String chapterId) {
    final icon = switch (chapterId) {
      'unlock_sound_code' => Icons.spellcheck_rounded,
      'patterns_that_travel' => Icons.auto_awesome_rounded,
      'clear_sounds_thai' || 'speak_clearly' => Icons.record_voice_over_rounded,
      'clean_word_endings' || 'break_the_habit' => Icons.autorenew_rounded,
      'tune_your_vowels' || 'fine_tune_sounds' => Icons.tune_rounded,
      'find_the_beat' || 'stress_rhythm' => Icons.music_note_rounded,
      'speak_smooth_chunks' || 'speak_smoothly' => Icons.waves_rounded,
      'everyday_speech' => Icons.forum_rounded,
      _ => Icons.mic_rounded,
    };
    return ChapterIconStyle(
      icon: icon,
      background: _pronBg,
      foreground: _pronFg,
    );
  }
}
