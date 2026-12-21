import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

abstract final class UiV2Colors {
  static const page = Color(0xFFFFFCF8);
  static const ink = Color(0xFF2E211B);
  static const muted = Color(0xFF6B5A4E);
  static const gold = Color(0xFFB08634);
  static const yellow = Color(0xFFFFD43B);
  static const yellowShadow = Color(0xFFD9A400);
  static const cardLine = Color(0xFFEFE6DB);
  static const doneBg = Color(0xFFE3F5E1);
  static const doneFg = Color(0xFF2E7D32);
  static const warnBg = Color(0xFFFFF3E0);
  static const warnFg = Color(0xFF8A5300);
  static const speakBg = Color(0xFFE9F7FE);
  static const speakLine = Color(0xFF8FD2F0);
  static const speakInk = Color(0xFF175D81);
  static const room = Color(0xFFFFFBF3);
}

class UiV2RoundBack extends StatelessWidget {
  const UiV2RoundBack({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.9),
      shape: const CircleBorder(),
      elevation: 1,
      shadowColor: UiV2Colors.ink.withValues(alpha: 0.12),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: const SizedBox(
          width: 40,
          height: 40,
          child: Icon(Icons.arrow_back_ios_new_rounded, size: 18),
        ),
      ),
    );
  }
}

class UiV2BananaBalance extends StatelessWidget {
  const UiV2BananaBalance({super.key, required this.balance});

  final int balance;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: UiV2Colors.ink.withValues(alpha: 0.12),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/images/ui_v2/banana_icon.webp',
            width: 18,
            height: 18,
            errorBuilder: (_, __, ___) => Text('🍌', style: AppTheme.emoji(14)),
          ),
          const SizedBox(width: 4),
          Text(
            '$balance',
            style: AppTheme.latin(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: UiV2Colors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class UiV2PrimaryButton extends StatelessWidget {
  const UiV2PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.cost,
    this.enabled = true,
    this.textStyle,
  });

  final String label;
  final VoidCallback? onPressed;
  final int? cost;
  final bool enabled;
  final TextStyle Function({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
  })? textStyle;

  @override
  Widget build(BuildContext context) {
    final style = textStyle ?? AppTheme.thai;
    final active = enabled && onPressed != null;
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            // Soft gold edge, no dark outline (v4).
            BoxShadow(
              color: active ? const Color(0xFFD9A400) : const Color(0xFFDAD2C9),
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: active ? UiV2Colors.yellow : const Color(0xFFEDE7E0),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: active ? onPressed : null,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (cost != null && cost! > 0) ...[
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Image.asset(
                          'assets/images/ui_v2/banana_icon.webp',
                          width: 18,
                          height: 18,
                          errorBuilder: (_, __, ___) =>
                              Text('🍌', style: AppTheme.emoji(14)),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$cost',
                          style: AppTheme.latin(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: active
                                ? UiV2Colors.ink
                                : const Color(0xFF9A8F85),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Text(
                  label,
                  style: style(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: active ? UiV2Colors.ink : const Color(0xFF9A8F85),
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
