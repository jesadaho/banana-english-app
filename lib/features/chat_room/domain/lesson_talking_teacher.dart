import '../../../core/services/gemini_tts_voices.dart';
import '../../../core/services/tts_style_prompt.dart';
import 'teacher_banana_lottie_config.dart';
import 'teacher_john_pose_config.dart';
import 'teacher_minnie_pose_config.dart';
import 'teacher_nina_pose_config.dart';

/// Which talking teacher to render in lesson / free-talk scenes.
enum LessonTalkingTeacher {
  banana,
  john,
  minnie,
  nina;

  bool get isEnglishNative => this == john || this == minnie || this == nina;

  String get displayName => switch (this) {
        banana => 'ครูพี่บี',
        john => 'T. John',
        minnie => 'T. Minnie',
        nina => 'T. Nina',
      };

  String? get ttsVoice => switch (this) {
        banana => null, // Teacher B default
        john => GeminiTtsVoices.john,
        minnie => GeminiTtsVoices.minnie,
        nina => GeminiTtsVoices.nina,
      };

  String get ttsPrompt => switch (this) {
        banana => TtsStylePrompt.teacherB,
        john => TtsStylePrompt.teacherJohn,
        minnie => TtsStylePrompt.teacherMinnie,
        nina => TtsStylePrompt.teacherNina,
      };

  static const _ninaPortrait =
      'assets/images/learn/foundation_map/icon_nina.webp';

  String poseAsset(int index) => switch (this) {
        banana => TeacherBananaLottieConfig.poseAsset(index),
        john => TeacherJohnPoseConfig.poseAsset(index),
        minnie => TeacherMinniePoseConfig.poseAsset(index),
        nina => TeacherNinaPoseConfig.poseAsset(index),
      };

  String get fallbackPng => switch (this) {
        banana => TeacherBananaLottieConfig.fallbackPng,
        john => TeacherJohnPoseConfig.fallbackPng,
        minnie => TeacherMinniePoseConfig.fallbackPng,
        nina => _ninaPortrait,
      };

  double get poseAspect => switch (this) {
        banana => TeacherBananaLottieConfig.poseAspect,
        john => TeacherJohnPoseConfig.poseAspect,
        minnie => TeacherMinniePoseConfig.poseAspect,
        nina => TeacherNinaPoseConfig.poseAspect,
      };

  /// Fraction of the pose canvas height where the opaque bust ends.
  double get poseContentBottom => switch (this) {
        banana => 1,
        john => TeacherJohnPoseConfig.poseContentBottom,
        minnie => TeacherMinniePoseConfig.poseContentBottom,
        nina => TeacherNinaPoseConfig.poseContentBottom,
      };

  double poseHorizontalOffsetPx(int index, double displayHeight) =>
      switch (this) {
        banana => TeacherBananaLottieConfig.poseHorizontalOffsetPx(
            index,
            displayHeight,
          ),
        john => TeacherJohnPoseConfig.poseHorizontalOffsetPx(
            index,
            displayHeight,
          ),
        minnie => TeacherMinniePoseConfig.poseHorizontalOffsetPx(
            index,
            displayHeight,
          ),
        nina => TeacherNinaPoseConfig.poseHorizontalOffsetPx(
            index,
            displayHeight,
          ),
      };

  String get storageValue => name;

  static LessonTalkingTeacher? fromStorage(String? raw) {
    return switch (raw?.trim()) {
      'john' => john,
      'minnie' => minnie,
      'nina' => nina,
      'banana' => banana,
      _ => null,
    };
  }

  /// Pick John / Minnie for English lessons from survey gender (stable).
  static LessonTalkingTeacher englishNativeFromGender(String? surveyGender) {
    return switch (surveyGender?.trim()) {
      'female' => minnie,
      'male' => john,
      _ => john,
    };
  }
}
