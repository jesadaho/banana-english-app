class MissionSessionTracker {
  DateTime? _startedAt;
  DateTime? _micStartedAt;
  int _turnCount = 0;
  int _lastMicDurationSec = 0;
  int _lastTeacherSpeakDurationSec = 0;
  DateTime? _teacherSpeakStartedAt;

  void start() {
    _startedAt ??= DateTime.now();
  }

  void reset() {
    _startedAt = null;
    _micStartedAt = null;
    _turnCount = 0;
    _lastMicDurationSec = 0;
    _lastTeacherSpeakDurationSec = 0;
    _teacherSpeakStartedAt = null;
  }

  void recordConversationStarted() {
    start();
  }

  void recordMicPressed() {
    start();
    _micStartedAt = DateTime.now();
  }

  int recordUserSpoke() {
    start();
    _turnCount++;
    _lastMicDurationSec = _elapsedSince(_micStartedAt);
    _micStartedAt = null;
    return _lastMicDurationSec;
  }

  void recordTeacherSpeakStarted() {
    start();
    _teacherSpeakStartedAt = DateTime.now();
  }

  int recordTeacherSpoke() {
    _lastTeacherSpeakDurationSec = _elapsedSince(_teacherSpeakStartedAt);
    _teacherSpeakStartedAt = null;
    return _lastTeacherSpeakDurationSec;
  }

  int get elapsedSec {
    return _elapsedSince(_startedAt);
  }

  int get turnCount => _turnCount;

  int get lastMicDurationSec => _lastMicDurationSec;

  int get lastTeacherSpeakDurationSec => _lastTeacherSpeakDurationSec;

  int? _lastFinishedDurationSec;
  int? get lastFinishedDurationSec => _lastFinishedDurationSec;

  void recordConversationFinished() {
    _lastFinishedDurationSec = elapsedSec;
  }

  int _elapsedSince(DateTime? from) {
    if (from == null) return 0;
    final seconds = DateTime.now().difference(from).inSeconds;
    return seconds < 0 ? 0 : seconds;
  }
}
