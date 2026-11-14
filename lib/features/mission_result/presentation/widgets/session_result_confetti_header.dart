import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';

class SessionResultConfettiHeader extends StatelessWidget {
  const SessionResultConfettiHeader({
    super.key,
    required this.title,
    required this.sessionLabel,
    required this.sessionEmoji,
    required this.locale,
  });

  final String title;
  final String sessionLabel;
  final String sessionEmoji;
  final ContentLocale locale;

  static const _confettiAsset = 'assets/lottie/intro_result_confetti.lottie';

  @override
  Widget build(BuildContext context) {
    final isEnglish = ContentLocaleResolver.isEnglish(locale);
    final titleStyle = isEnglish ? AppTheme.latin : AppTheme.thai;
    final pillStyle = isEnglish ? AppTheme.latin : AppTheme.thai;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: titleStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: AppColors.landingBrown,
              height: 1.1,
              letterSpacing: isEnglish ? 0.4 : 0,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Positioned(
                top: -52,
                left: -AppSpacing.lg,
                right: -AppSpacing.lg,
                height: 132,
                child: IgnorePointer(
                  child: Lottie.asset(
                    _confettiAsset,
                    repeat: false,
                    fit: BoxFit.fitWidth,
                    alignment: Alignment.bottomCenter,
                    errorBuilder: (context, error, stackTrace) {
                      debugPrint('Mission result confetti failed: $error');
                      return const SizedBox.shrink();
                    },
                  ),
                ),
              ),
              _SessionTagPill(
                emoji: sessionEmoji,
                label: sessionLabel,
                labelStyle: pillStyle,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SessionTagPill extends StatelessWidget {
  const _SessionTagPill({
    required this.emoji,
    required this.label,
    required this.labelStyle,
  });

  final String emoji;
  final String label;
  final TextStyle Function({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
  }) labelStyle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: labelStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.charcoal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
