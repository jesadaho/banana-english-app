import 'mouth_shape.dart';
import 'teacher_banana_lottie_config.dart';

/// Talking pose pack for Teacher Minnie (English-mode lessons).
///
/// Same 6-pose contract as [TeacherBananaLottieConfig], using the padded
/// transparent frames in `teacher_minnie_poses/`.
class TeacherMinniePoseConfig {
  TeacherMinniePoseConfig._();

  static const fallbackPng =
      'assets/images/avatars/teacher_minnie_poses/mouth_closed.png';

  /// Square frames registered on the face, cropped flat at the shirt line.
  static const poseAspect = 1.0;
  static const poseCanvasHeight = 450.0;
  static const poseContentBottom = 1.0;

  static const poseCount = TeacherBananaLottieConfig.poseCount;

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
    return 'assets/images/avatars/teacher_minnie_poses/${poseName(index)}.png';
  }

  /// Sheet cells are already aligned — no per-pose nudge.
  static double poseHorizontalOffsetPx(int index, double displayHeight) => 0;
}
