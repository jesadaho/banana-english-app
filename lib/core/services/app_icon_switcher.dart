import 'package:flutter/foundation.dart';
import 'package:flutter_dynamic_icon_plus/flutter_dynamic_icon_plus.dart';

import '../../features/gem_shop/domain/gem_shop_catalog.dart';

/// Maps the Gem Shop selection and the seasonal Classic icon to OS icon names.
abstract final class AppIconSwitcher {
  static const senseiB = 'SenseiB';
  static const christmas = 'Christmas';

  // Midnight in Thailand on 15 December and 27 December 2026, respectively.
  static final _christmasStart = DateTime.utc(2026, 12, 14, 17);
  static final _christmasEnd = DateTime.utc(2026, 12, 26, 17);

  static String? _selectedSku;
  static String? _lastAndroidRequest;
  static Future<void> _updates = Future.value();

  /// Classic uses the seasonal artwork when the campaign is active.
  /// A user's selected alternate icon takes precedence.
  static String? osIconNameForSku(String? sku, {DateTime? now}) {
    if (sku?.trim() == GemShopCatalog.appIconSenseiB.sku) return senseiB;
    return _classicIcon(now ?? DateTime.now());
  }

  static String? _classicIcon(DateTime now) {
    return !now.isBefore(_christmasStart) && now.isBefore(_christmasEnd)
        ? christmas
        : null;
  }

  /// Called with the profile selection after syncing it or equipping an icon.
  static Future<void> applySku(String? sku) {
    _selectedSku = sku ?? '';
    return refreshSeasonalIcon();
  }

  /// Recheck dates on startup and resume, even before the profile has loaded.
  static Future<void> refreshSeasonalIcon() {
    _updates = _updates.then((_) => _applyCurrentIcon());
    return _updates;
  }

  static Future<void> _applyCurrentIcon() async {
    final android = defaultTargetPlatform == TargetPlatform.android;
    if (kIsWeb || (!android && defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }
    try {
      if (!await FlutterDynamicIconPlus.supportsAlternateIcons) return;

      final icon = await FlutterDynamicIconPlus.alternateIconName;
      // Android returns the fully qualified activity-alias name.
      final name = icon?.split('.').last;
      final current =
          name == null || name.isEmpty || name == 'DEFAULT' ? null : name;
      final sku = _selectedSku;
      // Before profile sync, only a Classic or seasonal icon should change.
      final target = sku != null
          ? osIconNameForSku(sku)
          : (current == null || current == christmas)
              ? _classicIcon(DateTime.now())
              : current;

      if (android) {
        final alias = target ?? 'DEFAULT';
        // The Android plugin may defer applying an alias until task removal.
        // Replace a pending request even when the displayed icon already matches.
        if (current == target &&
            (_lastAndroidRequest == null || _lastAndroidRequest == alias)) {
          return;
        }
        await FlutterDynamicIconPlus.setAlternateIconName(
          iconName: alias,
          blacklistBrands: const ['Redmi', 'Xiaomi'],
          blacklistManufactures: const ['Xiaomi'],
        );
        _lastAndroidRequest = alias;
      } else if (current != target) {
        await FlutterDynamicIconPlus.setAlternateIconName(iconName: target);
      }
    } catch (error, stack) {
      debugPrint('AppIconSwitcher failed to refresh the icon: $error\n$stack');
    }
  }
}
