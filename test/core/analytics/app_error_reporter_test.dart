import 'package:banana_english/core/analytics/analytics_events.dart';
import 'package:banana_english/core/analytics/analytics_service.dart';
import 'package:banana_english/core/analytics/app_error_reporter.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingAnalytics implements AnalyticsService {
  final events = <MapEntry<String, Map<String, Object?>>>[];

  @override
  Future<void> log(String event,
      [Map<String, Object?> params = const {}]) async {
    events.add(MapEntry(event, params));
  }

  @override
  Future<void> setUserProperty(String name, String? value) async {}

  @override
  Future<void> setUserId(String? id) async {}

  @override
  Future<void> logAppOpen() async {}

  @override
  Future<void> logFirstOpenIfNeeded() async {}

  @override
  Future<void> logScreenView(String screenName) async {}
}

void main() {
  test('errorWhere picks the first frame of our own code', () {
    final stack = StackTrace.fromString('''
#0      ConsumerStatefulElement.ref (package:flutter_riverpod/src/consumer.dart:612:7)
#1      _ChatRoomScreenState._tick (package:banana_english/features/chat_room/presentation/chat_room_screen.dart:412:5)
#2      _rootRunUnary (dart:async/zone.dart:1407:47)
''');
    expect(
      errorWhere(stack),
      'features/chat_room/presentation/chat_room_screen.dart:412 _ChatRoomScreenState._tick',
    );
  });

  test('errorWhere is null without our frames or a stack', () {
    expect(errorWhere(null), isNull);
    expect(
      errorWhere(StackTrace.fromString(
          '#0 _rootRunUnary (dart:async/zone.dart:1407:47)')),
      isNull,
    );
  });

  test('errorWhere keeps the tail within 100 chars', () {
    final long = 'a' * 120;
    final where = errorWhere(StackTrace.fromString(
        '#0 Foo.bar (package:banana_english/$long.dart:7:1)'))!;
    expect(where.length, 100);
    expect(where, endsWith('.dart:7 Foo.bar'));
  });

  test('shown logs error_shown, not app_error', () async {
    final analytics = _RecordingAnalytics();
    AppErrorReporter.configure(analytics: analytics, crashlytics: false);
    addTearDown(() {
      AppErrorReporter.configure(
        analytics: NoOpAnalyticsService(),
        crashlytics: false,
      );
    });

    AppErrorReporter.shown('chat_start', message: 'เริ่มภารกิจไม่สำเร็จ');
    await Future<void>.delayed(Duration.zero);

    expect(analytics.events, hasLength(1));
    expect(analytics.events.single.key, AnalyticsEvents.errorShown);
    expect(
      analytics.events.single.value[AnalyticsParams.source],
      'chat_start',
    );
    expect(
      analytics.events.single.value[AnalyticsParams.message],
      'เริ่มภารกิจไม่สำเร็จ',
    );
  });
}
