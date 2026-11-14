import 'package:flutter/material.dart';

import '../../domain/lesson_talking_teacher.dart';
import '../../domain/teacher_banana_lottie_config.dart';
import '../../services/mouth_sync_controller.dart';

/// Lesson / free-talk talking avatar — pose PNGs + RMS mouth sync.
///
/// [teacher] selects Teacher B (Thai) or T. John / T. Minnie (English).
class TeacherBananaAvatar extends StatefulWidget {
  const TeacherBananaAvatar({
    super.key,
    required this.controller,
    this.height = 200,
    this.teacher = LessonTalkingTeacher.banana,
  });

  final MouthSyncController controller;
  final double height;
  final LessonTalkingTeacher teacher;

  @override
  State<TeacherBananaAvatar> createState() => _TeacherBananaAvatarState();
}

class _TeacherBananaAvatarState extends State<TeacherBananaAvatar> {
  int _poseIndex = 0;

  @override
  void initState() {
    super.initState();
    _poseIndex = _currentPoseIndex();
    widget.controller.addListener(_onSyncChanged);
    widget.controller.onIdleScene(visible: true);
  }

  @override
  void didUpdateWidget(covariant TeacherBananaAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onSyncChanged);
      oldWidget.controller.onIdleScene(visible: false);
      widget.controller.addListener(_onSyncChanged);
      widget.controller.onIdleScene(visible: true);
      _syncPose(force: true);
    } else if (oldWidget.teacher != widget.teacher) {
      _syncPose(force: true);
    }
  }

  @override
  void dispose() {
    widget.controller.onIdleScene(visible: false);
    widget.controller.removeListener(_onSyncChanged);
    super.dispose();
  }

  int _currentPoseIndex() {
    final snap = widget.controller.snapshot;
    return TeacherBananaLottieConfig.poseIndex(
      mouth: snap.mouth,
      blinking: snap.blinking,
      speaking: snap.utteranceActive,
    );
  }

  void _onSyncChanged() {
    _syncPose(force: false);
  }

  void _syncPose({required bool force}) {
    final next = _currentPoseIndex();
    final poseChanged = next != _poseIndex;
    if (!force && !poseChanged) {
      return;
    }
    _poseIndex = next;
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final snap = widget.controller.snapshot;
    final pack = widget.teacher;
    final asset = pack.poseAsset(_poseIndex);

    return LayoutBuilder(
      builder: (context, constraints) {
        final height =
            constraints.maxHeight.isFinite && constraints.maxHeight > 0
                ? constraints.maxHeight
                : widget.height;
        final width = constraints.maxWidth.isFinite && constraints.maxWidth > 0
            ? constraints.maxWidth
            : height * pack.poseAspect;

        // Oversize the canvas so the transparent padding below the bust
        // falls outside the slot and the bust sits on the bottom edge.
        final poseHeight = height / pack.poseContentBottom;
        final slotWidth = poseHeight * pack.poseAspect;
        final offsetX = pack.poseHorizontalOffsetPx(_poseIndex, poseHeight);

        return SizedBox(
          width: width,
          height: height,
          child: OverflowBox(
            alignment: Alignment.topCenter,
            minWidth: slotWidth,
            maxWidth: slotWidth,
            minHeight: poseHeight,
            maxHeight: poseHeight,
            child: Transform.translate(
              offset: Offset(offsetX, snap.headBobY),
              child: Image.asset(
                asset,
                width: slotWidth,
                height: poseHeight,
                fit: BoxFit.contain,
                alignment: Alignment.bottomCenter,
                filterQuality: FilterQuality.medium,
                gaplessPlayback: true,
                errorBuilder: (_, __, ___) => _FallbackMouthImage(
                  height: poseHeight,
                  width: slotWidth,
                  asset: pack.fallbackPng,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FallbackMouthImage extends StatelessWidget {
  const _FallbackMouthImage({
    required this.height,
    required this.width,
    required this.asset,
  });

  final double height;
  final double width;
  final String asset;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      width: width,
      height: height,
      fit: BoxFit.contain,
      alignment: Alignment.bottomCenter,
      filterQuality: FilterQuality.medium,
    );
  }
}
