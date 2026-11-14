/// Puts a missed prompt at the back of the deal so it can be asked again.
///
/// Each item is requeued at most once. Returns whether the item was appended.
bool appendMissedItemForRetry<T>({
  required List<T> items,
  required int currentIndex,
  required Set<String> alreadyRequeued,
  required String Function(T item) keyOf,
}) {
  if (currentIndex < 0 || currentIndex >= items.length) return false;
  final item = items[currentIndex];
  final key = keyOf(item);
  if (key.isEmpty || alreadyRequeued.contains(key)) return false;
  alreadyRequeued.add(key);
  items.add(item);
  return true;
}
