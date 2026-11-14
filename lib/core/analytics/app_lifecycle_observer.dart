import 'package:flutter/widgets.dart';

import 'analytics_events.dart';
import 'analytics_service.dart';

class AppLifecycleObserver extends StatefulWidget {
  const AppLifecycleObserver({
    super.key,
    required this.analytics,
    required this.child,
  });

  final AnalyticsService analytics;
  final Widget child;

  @override
  State<AppLifecycleObserver> createState() => _AppLifecycleObserverState();
}

class _AppLifecycleObserverState extends State<AppLifecycleObserver>
    with WidgetsBindingObserver {
  bool _sessionActive = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _onResumed();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _onResumed();
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        _onPaused();
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        break;
    }
  }

  void _onResumed() {
    if (_sessionActive) return;
    _sessionActive = true;
    widget.analytics.log(AnalyticsEvents.sessionStart);
  }

  void _onPaused() {
    if (!_sessionActive) return;
    _sessionActive = false;
    widget.analytics.log(AnalyticsEvents.sessionEnd);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
