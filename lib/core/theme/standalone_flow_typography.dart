import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Typography for full-screen onboarding steps (permission, intro, survey).
abstract final class StandaloneFlowTypography {
  static TextStyle title({required bool english, double? height}) =>
      AppTheme.h1(english: english, height: height);

  static TextStyle subtitle({required bool english, double? height}) =>
      AppTheme.body(english: english, height: height ?? 1.5);

  static TextStyle captionAction({required bool english, Color? color}) =>
      AppTheme.caption(english: english, color: color);

  static TextStyle secondaryButton({required bool english}) =>
      AppTheme.h2(english: english);

  static TextStyle alert({required bool english, Color? color}) =>
      AppTheme.body(english: english, color: color, height: 1.4);
}
