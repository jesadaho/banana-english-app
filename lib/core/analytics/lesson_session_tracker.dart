/// Tracks Learn-lesson analytics session state (duration, retries, next funnel).
class LessonSessionTracker {
  DateTime? _startedAt;
  String? _lessonId;
  int _retryCount = 0;

  /// Previous lesson id when user tapped Continue Learning on result.
  /// Consumed by [consumePendingFromLessonId] on next lesson start.
  String? pendingFromLessonId;

  String? get lessonId => _lessonId;

  int get retryCount => _retryCount;

  int get elapsedSec {
    final from = _startedAt;
    if (from == null) return 0;
    final seconds = DateTime.now().difference(from).inSeconds;
    return seconds < 0 ? 0 : seconds;
  }

  void start(String lessonId) {
    _lessonId = lessonId;
    _startedAt = DateTime.now();
    _retryCount = 0;
  }

  void recordRetry() {
    _retryCount++;
  }

  void setPendingFrom(String lessonId) {
    pendingFromLessonId = lessonId;
  }

  String? consumePendingFromLessonId() {
    final from = pendingFromLessonId;
    pendingFromLessonId = null;
    return from;
  }

  void reset() {
    _startedAt = null;
    _lessonId = null;
    _retryCount = 0;
  }
}
