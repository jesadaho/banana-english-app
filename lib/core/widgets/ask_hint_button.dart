import 'package:flutter/material.dart';

import '../config/content_locale.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// "💡 Hint (2)": same button as Say It, New Words and Emoji Speak.
class AskHintButton extends StatelessWidget {
  const AskHintButton({
    super.key,
    required this.locale,
    required this.hintsLeft,
    required this.onTap,
  });

  final ContentLocale locale;
  final int hintsLeft;

  /// Null shows the button faded.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textStyle = ContentLocaleResolver.isEnglish(locale)
        ? AppTheme.latin
        : AppTheme.thai;
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Opacity(
          opacity: onTap != null ? 1 : 0.45,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('💡', style: TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                Text(
                  ContentLocaleResolver.sayItAskHint(locale),
                  style: textStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1E3A5F),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.bananaYellow,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '$hintsLeft',
                    style: AppTheme.latin(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.charcoal,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
