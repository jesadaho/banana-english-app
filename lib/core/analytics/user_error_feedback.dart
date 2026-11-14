import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'app_error_reporter.dart';

/// Red snackbar plus GA `error_shown`. Use only for real failure toasts,
/// not success, coaching, or "not enough bananas".
void showUserErrorSnackBar(
  BuildContext context, {
  required String source,
  required String message,
  Color? backgroundColor,
  Duration duration = const Duration(seconds: 8),
  SnackBarAction? action,
}) {
  AppErrorReporter.shown(source, message: message);
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: backgroundColor ?? AppColors.listeningRed,
      duration: duration,
      behavior: SnackBarBehavior.floating,
      action: action,
    ),
  );
}
