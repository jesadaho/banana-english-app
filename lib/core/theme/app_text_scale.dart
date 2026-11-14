import 'package:flutter/material.dart';

import 'app_breakpoints.dart';

/// Caps how far the OS font-size setting can enlarge text in the app.
///
/// Much of the UI (badge grids, mission cards, the chat HUD) sits in fixed-size
/// boxes next to artwork, so past a point a larger system font clips text
/// instead of making it easier to read. Text still follows the system setting
/// up to [maxFactor]; beyond that the detail screens, which are scrollable and
/// laid out from the text itself, are where a large font pays off.
///
/// On compact phones ([AppBreakpoints.compactMax]), all text is also scaled by
/// [AppBreakpoints.compactFontScale] so typography breathes on narrow screens
/// without hand-tuning every label.
abstract final class AppTextScale {
  static const maxFactor = 1.3;

  /// Pass as `MaterialApp.builder` so every route sees the capped scaler.
  static Widget capBuilder(BuildContext context, Widget? child) {
    final mq = MediaQuery.of(context);
    final layoutScale = AppBreakpoints.isCompact(context)
        ? AppBreakpoints.compactFontScale
        : 1.0;
    final systemScale = mq.textScaler.scale(1.0).clamp(0.0, maxFactor);

    return MediaQuery(
      data: mq.copyWith(
        textScaler: TextScaler.linear(systemScale * layoutScale),
      ),
      child: child ?? const SizedBox.shrink(),
    );
  }
}
