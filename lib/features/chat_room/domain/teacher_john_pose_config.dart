import 'mouth_shape.dart';
import 'teacher_banana_lottie_config.dart';

/// Talking pose pack for Teacher John (English-mode lessons).
///
/// Same 6-pose contract as [TeacherBananaLottieConfig], sliced from
/// `teacher_john_spritesheet.png` (362×724 cells, L→R).
class TeacherJohnPoseConfig {
  TeacherJohnPoseConfig._();

  static const fallbackPng =
      'assets/images/avatars/teacher_john_poses/mouth_closed.webp';

  /// Bust aspect (width / height) for 362×724 cells.
  static const poseAspect = 362 / 724;
  static const poseCanvasHeight = 724.0;

  /// Opaque bust ends at y=625 of 724; the rest is transparent padding.
  static const poseContentBottom = 625 / 724;

  static const poseCount = TeacherBananaLottieConfig.poseCount;
  static const frameClosed = TeacherBananaLottieConfig.frameClosed;
  static const frameSmall = TeacherBananaLottieConfig.frameSmall;
  static const frameOpen = TeacherBananaLottieConfig.frameOpen;
  static const frameWide = TeacherBananaLottieConfig.frameWide;
  static const frameBlink = TeacherBananaLottieConfig.frameBlink;
  static const frameBlinkSmall = TeacherBananaLottieConfig.frameBlinkSmall;

  static int poseIndex({
    required MouthShape mouth,
    required bool blinking,
    required bool speaking,
  }) {
    return TeacherBananaLottieConfig.poseIndex(
      mouth: mouth,
      blinking: blinking,
      speaking: speaking,
    );
  }

  static String poseName(int index) =>
      TeacherBananaLottieConfig.poseName(index);

  static String poseAsset(int index) {
    return 'assets/images/avatars/teacher_john_poses/${poseName(index)}.webp';
  }

  /// Sheet cells are already aligned — no per-pose nudge.
  static double poseHorizontalOffsetPx(int index, double displayHeight) => 0;
}
