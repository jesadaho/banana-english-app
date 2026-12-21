import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import '../../chat_room/domain/chat_character_state.dart';
import '../../chat_room/domain/mouth_shape.dart';
import '../domain/ui_v2_teacher_pose.dart';
import 'ui_v2_film_server.dart';
import 'ui_v2_web_frame.dart';

class UiV2TeacherRoom extends StatefulWidget {
  const UiV2TeacherRoom({
    super.key,
    required this.characterState,
    required this.mouth,
    this.teacherTextEn = '',
    this.teacherTextTh,
    this.expectsUserSpeech = true,
    this.assessmentTiers = const [],
    this.previewMood,
    this.previewMouth,
  });

  final ChatCharacterState characterState;
  final MouthShape mouth;
  final String teacherTextEn;
  final String? teacherTextTh;
  final bool expectsUserSpeech;
  final List<String> assessmentTiers;

  /// Locks the studio pose for the Flutter comparison screen.
  final String? previewMood;
  final double? previewMouth;

  @override
  State<UiV2TeacherRoom> createState() => _UiV2TeacherRoomState();
}

class _UiV2TeacherRoomState extends State<UiV2TeacherRoom> {
  WebViewController? _controller;
  UiV2WebFrameHandle? _web;
  bool _ready = false;
  bool _openingWave = true;
  int _seenTiers = 0;
  int _correctStreak = 0;
  String? _reactionMood;
  Timer? _waveTimer;
  Timer? _reactionTimer;
  Timer? _thumbTimer;

  bool get _canPlay {
    if (kIsWeb) return false;
    try {
      return WebViewPlatform.instance != null;
    } catch (_) {
      return false;
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.previewMood != null) {
      _waveTimer = Timer.periodic(const Duration(milliseconds: 400), (_) {
        if (!mounted) return;
        _pushPose();
      });
    }
    _waveTimer ??= Timer(const Duration(milliseconds: 2400), () {
      if (!mounted) return;
      setState(() => _openingWave = false);
      _pushPose();
    });
    _takeNewTiers();
    if (_canPlay) {
      _open();
    }
  }

  @override
  void didUpdateWidget(covariant UiV2TeacherRoom oldWidget) {
    super.didUpdateWidget(oldWidget);
    final tiersChanged = _takeNewTiers();
    _armReactionIfVisible();
    if (tiersChanged ||
        oldWidget.characterState != widget.characterState ||
        oldWidget.mouth != widget.mouth ||
        oldWidget.teacherTextEn != widget.teacherTextEn ||
        oldWidget.teacherTextTh != widget.teacherTextTh ||
        oldWidget.expectsUserSpeech != widget.expectsUserSpeech ||
        oldWidget.previewMood != widget.previewMood ||
        oldWidget.previewMouth != widget.previewMouth) {
      _pushPose();
    }
  }

  @override
  void dispose() {
    _waveTimer?.cancel();
    _reactionTimer?.cancel();
    _thumbTimer?.cancel();
    super.dispose();
  }

  bool _takeNewTiers() {
    final tiers = widget.assessmentTiers;
    if (tiers.length <= _seenTiers) return false;
    UiV2AnswerReaction? latest;
    for (var i = _seenTiers; i < tiers.length; i++) {
      latest = uiV2ReactionForTier(tiers[i], _correctStreak);
      _correctStreak = latest.correctStreak;
    }
    _seenTiers = tiers.length;
    if (latest == null) return false;
    _startReaction(latest);
    return true;
  }

  UiV2AnswerReaction? _pendingReaction;

  void _startReaction(UiV2AnswerReaction reaction) {
    _pendingReaction = reaction;
    _armReactionIfVisible();
  }

  void _armReactionIfVisible() {
    final pending = _pendingReaction;
    if (pending == null) return;
    if (widget.characterState == ChatCharacterState.thinking ||
        widget.characterState == ChatCharacterState.listening ||
        widget.characterState == ChatCharacterState.preparingMic) {
      return;
    }
    _pendingReaction = null;
    _reactionTimer?.cancel();
    _thumbTimer?.cancel();
    _reactionMood = pending.mood;
    if (pending.thenThumb) {
      _thumbTimer = Timer(const Duration(milliseconds: 1100), () {
        if (!mounted) return;
        setState(() => _reactionMood = 'thumb');
        _pushPose();
      });
    }
    final hold = pending.mood == 'combo'
        ? const Duration(milliseconds: 2600)
        : const Duration(milliseconds: 2200);
    _reactionTimer = Timer(hold, () {
      if (!mounted) return;
      setState(() => _reactionMood = null);
      _pushPose();
    });
  }

  Future<void> _open() async {
    try {
      final port = await UiV2FilmServer.port();
      if (!mounted) return;
      late final PlatformWebViewControllerCreationParams params;
      if (WebViewPlatform.instance is WebKitWebViewPlatform) {
        params = WebKitWebViewControllerCreationParams(
          allowsInlineMediaPlayback: true,
          mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
        );
      } else {
        params = const PlatformWebViewControllerCreationParams();
      }
      final controller = WebViewController.fromPlatformCreationParams(params)
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(const Color(0xFFF7EBCF));
      final platform = controller.platform;
      if (platform is AndroidWebViewController) {
        await platform.setMediaPlaybackRequiresUserGesture(false);
      }
      await controller.setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            _ready = true;
            _pushPose();
          },
        ),
      );
      if (!mounted) return;
      setState(() => _controller = controller);
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      await controller.loadRequest(
        Uri.parse('http://127.0.0.1:$port/studio/teacher-b/lesson-room.html'),
      );
    } catch (error, stack) {
      debugPrint('UiV2 teacher room failed: $error\n$stack');
    }
  }

  ({String mood, double mouth}) get _pose {
    final mood = widget.previewMood ??
        uiV2TeacherMood(
      characterState: widget.characterState,
      openingWave: _openingWave,
      teacherQuestion: uiV2TeacherQuestion(
        textEn: widget.teacherTextEn,
        textTh: widget.teacherTextTh,
        expectsUserSpeech: widget.expectsUserSpeech,
      ),
      expectsUserSpeech: widget.expectsUserSpeech,
      reactionMood: _reactionMood,
    );
    final mouth = widget.previewMouth ?? switch (widget.mouth) {
      MouthShape.closed => 0.0,
      MouthShape.small => 0.35,
      MouthShape.open => 0.85,
      MouthShape.wide => 1.0,
    };
    final speaking = widget.previewMouth != null ||
        widget.characterState == ChatCharacterState.speaking ||
        widget.characterState == ChatCharacterState.preparingSpeech;
    return (mood: mood, mouth: speaking ? mouth : 0);
  }

  Future<void> _pushPose() async {
    final pose = _pose;
    final web = _web;
    if (web != null) {
      web.post(jsonEncode({
        'type': 'lesson-pose',
        'mood': pose.mood,
        'mouth': pose.mouth,
      }));
      return;
    }
    final controller = _controller;
    if (!_ready || controller == null) return;
    try {
      await controller.runJavaScript(
        "window.setLessonPose && setLessonPose('${pose.mood}', ${pose.mouth})",
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return UiV2WebFrame(
        src: uiV2WebAssetUrl(
          'assets/ui_v2_web/studio/teacher-b/lesson-room.html',
        ),
        onReady: (handle) {
          _web = handle;
          _ready = true;
          _pushPose();
        },
      );
    }
    final controller = _controller;
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/ui_v2/classroom-idle.png',
          fit: BoxFit.contain,
          alignment: Alignment.center,
        ),
        if (controller != null) WebViewWidget(controller: controller),
      ],
    );
  }
}
