import 'package:banana_english/core/minigame_miss_queue.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('appends a missed item once so it is asked again at the end', () {
    final items = ['happy', 'tired', 'hungry'];
    final requeued = <String>{};

    expect(
      appendMissedItemForRetry(
        items: items,
        currentIndex: 0,
        alreadyRequeued: requeued,
        keyOf: (item) => item,
      ),
      isTrue,
    );
    expect(items, ['happy', 'tired', 'hungry', 'happy']);

    expect(
      appendMissedItemForRetry(
        items: items,
        currentIndex: 0,
        alreadyRequeued: requeued,
        keyOf: (item) => item,
      ),
      isFalse,
    );
    expect(items, ['happy', 'tired', 'hungry', 'happy']);
  });

  test('does not requeue the extra attempt after it is already at the end', () {
    final items = ['happy', 'tired', 'hungry', 'happy'];
    final requeued = {'happy'};

    expect(
      appendMissedItemForRetry(
        items: items,
        currentIndex: 3,
        alreadyRequeued: requeued,
        keyOf: (item) => item,
      ),
      isFalse,
    );
    expect(items.length, 4);
  });
}
