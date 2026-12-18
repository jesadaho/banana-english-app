import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../config/content_locale.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Popup when notifications are already off. Returns true if the user
/// chose to open device Settings. No-ops on web.
Future<bool> showNotificationOffDialog({
  required BuildContext context,
  required ContentLocale locale,
  String? body,
}) async {
  if (kIsWeb) return false;
  final openSettings = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final textStyle = ContentLocaleResolver.isEnglish(locale)
          ? AppTheme.latin
          : AppTheme.thai;
      return AlertDialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Text(
          ContentLocaleResolver.notificationOffTitle(locale),
          style: textStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.charcoal,
          ),
        ),
        content: Text(
          body ?? ContentLocaleResolver.notificationOffBody(locale),
          style: textStyle(
            fontSize: 15,
            height: 1.45,
            color: AppColors.mutedGray,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              ContentLocaleResolver.notificationOffLaterCta(locale),
              style: textStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.mutedGray,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              ContentLocaleResolver.notificationOffOpenCta(locale),
              style: textStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.landingBrown,
              ),
            ),
          ),
        ],
      );
    },
  );
  return openSettings == true;
}
