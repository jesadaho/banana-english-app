import 'mouth_shape.dart';
import 'teacher_banana_lottie_config.dart';

/// Talking pose pack for Teacher Nina in Interactive Scenarios.
class TeacherNinaPoseConfig {
  TeacherNinaPoseConfig._();

  static const fallbackPng =
      'assets/images/learn/foundation_map/icon_nina.webp';

  /// Square frames registered on the head, cropped flat at the shirt line.
  static const poseAspect = 1.0;
  static const poseCanvasHeight = 380.0;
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
    return 'assets/images/avatars/teacher_nina_poses/${poseName(index)}.png';
  }

  static double poseHorizontalOffsetPx(int index, double displayHeight) => 0;
}
