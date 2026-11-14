import 'mouth_shape.dart';

/// Lottie pose map for Teacher B (Free Talk Level 1.5 lip sync).
///
/// ## Designer export spec (Lottie, not sprite sheet)
///
/// **File:** `assets/lottie/teacher_banana_avatar.lottie` (or `.json`)
///
/// **Structure:** one composition, **6 poses on the main timeline** (no tween
/// between mouth shapes — each pose is a hold frame).
///
/// | Frame | Marker name   | Pose        |
/// |-------|---------------|-------------|
/// | 0     | mouth_closed  | 😐 Closed   |
/// | 1     | mouth_small   | 🙂 Small    |
/// | 2     | mouth_open    | 😮 Open     |
/// | 3     | mouth_wide    | 😲 Wide     |
/// | 4     | blink         | one-eye wink (filename legacy) |
/// | 5     | blink_small   | both eyes shut (filename legacy) |
///
/// **Timeline:** 30 fps, **6 frames total** (frames 0–5). Do not animate
/// between poses — Flutter jumps directly to the frame index.
///
/// **Keep fixed across all poses:** body, head position, arms, glasses, outfit.
/// **Only change:** mouth (+ eyes on blink frame).
///
/// **Do not animate in Lottie:** head bob — Flutter applies bob via Transform.
///
/// **Canvas:** ~660×765 @3x (display ~220×255 @1x), transparent background,
/// pivot bottom-center.
class TeacherBananaLottieConfig {
  TeacherBananaLottieConfig._();

  static const assetPath = 'assets/lottie/teacher_banana_avatar.lottie';
  static const fallbackPng = 'assets/images/home/teacher_banana.webp';

  /// Display aspect (width / height) for hawaiian-shirt pose PNGs (~382×750).
  static const poseAspect = 382 / 750;
  static const poseCanvasHeight = 750.0;

  /// Head-region X on [frameClosed] — stable anchor for face/body alignment.
  static const _referenceHeadCx750 = 205.94;
  static const _headCxAt750 = <int, double>{
    frameClosed: 205.94,
    frameSmall: 221.57,
    frameOpen: 223.78,
    frameWide: 222.71,
    frameBlink: 218.79,
    frameBlinkSmall: 201.85,
  };

  /// Horizontal nudge so every pose shares the same head anchor when swapped.
  static double poseHorizontalOffsetPx(int index, double displayHeight) {
    final head =
        _headCxAt750[index.clamp(0, poseCount - 1)] ?? _referenceHeadCx750;
    return (_referenceHeadCx750 - head) * (displayHeight / poseCanvasHeight);
  }

  /// Number of pose frames on the Lottie timeline (0 … poseCount-1).
  static const poseCount = 6;

  static const frameClosed = 0;
  static const frameSmall = 1;
  static const frameOpen = 2;
  static const frameWide = 3;
  static const frameBlink = 4;
  static const frameBlinkSmall = 5;

  static int poseIndex({
    required MouthShape mouth,
    required bool blinking,
    required bool speaking,
  }) {
    if (blinking) {
      // PNG names are swapped vs art: blink=wink, blink_small=both eyes shut.
      return speaking ? frameBlink : frameBlinkSmall;
    }
    return switch (mouth) {
      MouthShape.closed => frameClosed,
      MouthShape.small => frameSmall,
      MouthShape.open => frameOpen,
      MouthShape.wide => frameWide,
    };
  }

  /// Maps pose index → [AnimationController.value] (0.0–1.0).
  ///
  /// Lands in the **middle** of each frame slot on a 6-frame timeline.
  static double progressForPose(int index) {
    return (index.clamp(0, poseCount - 1) + 0.5) / poseCount;
  }

  static String poseName(int index) {
    const names = [
      'mouth_closed',
      'mouth_small',
      'mouth_open',
      'mouth_wide',
      'blink',
      'blink_small',
    ];
    return names[index.clamp(0, names.length - 1)];
  }

  static String poseAsset(int index) {
    return 'assets/images/avatars/teacher_banana_poses/${poseName(index)}.webp';
  }
}
