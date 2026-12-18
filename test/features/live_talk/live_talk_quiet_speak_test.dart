import 'package:banana_english/features/live_talk/presentation/live_talk_quiet_speak.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 12, 11, 9);

  test('only a live speaker with the mic off is on the clock', () {
    expect(
      quietSpeakCounting(
        role: 'speaker',
        micOn: false,
        mutedByHost: false,
        waiting: false,
      ),
      isTrue,
    );
    expect(
      quietSpeakCounting(
        role: 'speaker',
        micOn: true,
        mutedByHost: false,
        waiting: false,
      ),
      isFalse,
    );
    expect(
      quietSpeakCounting(
        role: 'host',
        micOn: false,
        mutedByHost: false,
        waiting: false,
      ),
      isFalse,
    );
    expect(
      quietSpeakCounting(
        role: 'cohost',
        micOn: false,
        mutedByHost: false,
        waiting: false,
      ),
      isFalse,
    );
    expect(
      quietSpeakCounting(
        role: 'speaker',
        micOn: false,
        mutedByHost: true,
        waiting: false,
      ),
      isFalse,
    );
    expect(
      quietSpeakCounting(
        role: 'speaker',
        micOn: false,
        mutedByHost: false,
        waiting: true,
      ),
      isFalse,
    );
  });

  test('the warning starts at 7 minutes and ends 30 seconds later', () {
    final off = now.subtract(const Duration(minutes: 6, seconds: 59));
    expect(quietSpeakListenAt(off, now), isNull);
    final due = now.subtract(quietSpeakWait);
    expect(
      quietSpeakListenAt(due, now),
      due.add(quietSpeakWait).add(quietSpeakWarning),
    );
    expect(quietSpeakListenAt(null, now), isNull);
  });
}
