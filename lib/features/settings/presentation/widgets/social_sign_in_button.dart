import 'package:flutter/material.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

enum SocialSignInKind { apple, google }

class SocialSignInButton extends StatelessWidget {
  const SocialSignInButton({
    super.key,
    required this.kind,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.locale = ContentLocale.th,
  });

  final SocialSignInKind kind;
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    final isApple = kind == SocialSignInKind.apple;
    final background = isApple ? AppColors.charcoal : AppColors.white;
    final foreground = isApple ? AppColors.white : AppColors.charcoal;
    final borderColor = isApple ? AppColors.charcoal : AppColors.cardBorder;
    final textStyle = ContentLocaleResolver.isEnglish(locale)
        ? AppTheme.latin
        : AppTheme.thai;

    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: loading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          side: BorderSide(color: borderColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
        ),
        child: loading
            ? SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: foreground,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _ProviderIcon(kind: kind, color: foreground),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      label,
                      style: textStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: foreground,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _ProviderIcon extends StatelessWidget {
  const _ProviderIcon({required this.kind, required this.color});

  final SocialSignInKind kind;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (kind == SocialSignInKind.apple) {
      return Icon(Icons.apple, size: 22, color: color);
    }
    return Text(
      'G',
      style: AppTheme.latin(
        fontSize: 20,
        fontWeight: FontWeight.w800,
        color: const Color(0xFF4285F4),
      ),
    );
  }
}
