import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../core/theme/app_breakpoints.dart';

/// App stays portrait-only except the clip player on tablets.
abstract final class ClipPlayerOrientation {
  static const portraitOnly = <DeviceOrientation>[
    DeviceOrientation.portraitUp,
  ];

  static const tabletWatch = <DeviceOrientation>[
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ];

  static bool allowsLandscape(BuildContext context) =>
      AppBreakpoints.isTablet(context);

  static Future<void> enter(BuildContext context) {
    if (!allowsLandscape(context)) return Future.value();
    return SystemChrome.setPreferredOrientations(tabletWatch);
  }

  static Future<void> exit() =>
      SystemChrome.setPreferredOrientations(portraitOnly);

  /// Video left + practice pane right on a wide landscape tablet.
  static bool useSideBySide(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return AppBreakpoints.isTablet(context) && size.width > size.height;
  }
}
