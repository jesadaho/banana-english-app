enum MouthShape {
  closed,
  small,
  open,
  wide,
}

class MouthSyncSnapshot {
  const MouthSyncSnapshot({
    required this.mouth,
    required this.blinking,
    required this.headBobY,
    required this.headBobRotation,
    this.poseIndex = 0,
    this.utteranceActive = false,
    this.loopActive = false,
  });

  final MouthShape mouth;
  final bool blinking;
  final double headBobY;
  final double headBobRotation;
  final int poseIndex;
  final bool utteranceActive;
  final bool loopActive;

  String get mouthLabel => mouth.name;

  static const idle = MouthSyncSnapshot(
    mouth: MouthShape.closed,
    blinking: false,
    headBobY: 0,
    headBobRotation: 0,
  );
}
