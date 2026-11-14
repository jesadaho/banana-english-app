import 'dart:async';

import 'package:go_router/go_router.dart';

import 'analytics_service.dart';

/// Route pattern used as the Analytics screen name, e.g. `/chat/:roomId`
/// (ids are left out so screens group together). Query strings are dropped.
String screenNameFor(String fullPath, String location) {
  final name = fullPath.isNotEmpty ? fullPath : Uri.parse(location).path;
  if (name.isEmpty) return '/';
  return name.length <= 100 ? name : name.substring(0, 100);
}

/// Logs a screen view whenever the router lands on a different route, so
/// `app_error` / `api_error` / `stt_error` show which screen they came from.
/// Returns a function that stops tracking.
void Function() attachScreenTracking(
  GoRouter router,
  AnalyticsService analytics,
) {
  String? last;
  void report() {
    final config = router.routerDelegate.currentConfiguration;
    if (config.isEmpty) return;
    final name = screenNameFor(config.fullPath, config.uri.toString());
    if (name == last) return;
    last = name;
    unawaited(analytics.logScreenView(name).catchError((_) {}));
  }

  router.routerDelegate.addListener(report);
  scheduleMicrotask(report);
  return () => router.routerDelegate.removeListener(report);
}
