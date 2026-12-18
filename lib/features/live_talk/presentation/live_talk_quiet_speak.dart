const quietSpeakWait = Duration(minutes: 7);
const quietSpeakWarning = Duration(seconds: 30);

/// Speaker seat, mic off, not host-muted, room already live.
bool quietSpeakCounting({
  required String role,
  required bool micOn,
  required bool mutedByHost,
  required bool waiting,
}) {
  return role == 'speaker' && !micOn && !mutedByHost && !waiting;
}

/// Null during the first 7 minutes. Then the time the seat should move to listen.
DateTime? quietSpeakListenAt(DateTime? micOffAt, DateTime now) {
  if (micOffAt == null) return null;
  final warnAt = micOffAt.add(quietSpeakWait);
  if (now.isBefore(warnAt)) return null;
  return warnAt.add(quietSpeakWarning);
}
