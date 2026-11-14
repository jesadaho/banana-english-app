import 'package:banana_english/core/analytics/screen_tracker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('uses the route pattern so ids do not split screens', () {
    expect(screenNameFor('/chat/:roomId', '/chat/abc123?from=home'),
        '/chat/:roomId');
  });

  test('falls back to the location path without query', () {
    expect(screenNameFor('', '/train?tab=course'), '/train');
    expect(screenNameFor('', ''), '/');
  });
}
