import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../config/content_locale.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'open_app_settings.dart';

bool isMicAccessError(String message) {
  final lower = message.toLowerCase();
  return lower.contains('ไมโครโฟน') || lower.contains('microphone');
}

/// Popup that explains a blocked mic, then opens app permission settings.
/// No-ops on web (browser permission UI cannot be opened from the app).
Future<void> showMicBlockedDialog({
  required BuildContext context,
  required ContentLocale locale,
}) async {
  if (kIsWeb) return;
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
          ContentLocaleResolver.micPermissionTitle(locale),
          style: textStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.charcoal,
          ),
        ),
        content: Text(
          ContentLocaleResolver.micPermissionBlocked(locale),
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
              ContentLocaleResolver.micPermissionBackCta(locale),
              style: textStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.mutedGray,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              ContentLocaleResolver.micPermissionOpenSettingsCta(locale),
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
  if (openSettings == true) await openAppSettings();
}
