import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import '../domain/ui_v2_lesson_stats.dart';
import 'ui_v2_film_server.dart';
import 'ui_v2_web_frame.dart';

class UiV2CelebrationFilm extends StatefulWidget {
  const UiV2CelebrationFilm({
    super.key,
    required this.level,
    required this.castTurn,
    this.onWebReady,
  });

  final UiV2CelebrationLevel level;
  final int castTurn;
  final VoidCallback? onWebReady;

  @override
  State<UiV2CelebrationFilm> createState() => _UiV2CelebrationFilmState();
}

class _UiV2CelebrationFilmState extends State<UiV2CelebrationFilm> {
  WebViewController? _controller;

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
    if (_canPlay) _open();
  }

  Future<void> _open() async {
    try {
      final root = await UiV2FilmServer.rootPath();
      final port = await UiV2FilmServer.port();
      if (!mounted) return;
      final level = switch (widget.level) {
        UiV2CelebrationLevel.great => 'great',
        _ => 'normal',
      };
      await UiV2FilmServer.writeCastParams(
        level: level,
        turn: widget.castTurn,
      );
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
        ..setBackgroundColor(Colors.transparent);
      final platform = controller.platform;
      if (platform is AndroidWebViewController) {
        await platform.setMediaPlaybackRequiresUserGesture(false);
      }
      final relative = switch (widget.level) {
        UiV2CelebrationLevel.normal =>
          'studio/celebrate-cast/embed-v4.html?level=normal&turn=${widget.castTurn}',
        UiV2CelebrationLevel.great =>
          'studio/celebrate-cast/embed-v4.html?level=great&turn=${widget.castTurn}',
        UiV2CelebrationLevel.perfect =>
          'studio/lesson-ending/embed-v4.html?v=23',
        UiV2CelebrationLevel.milestone => 'studio/end-moon/embed-v4.html?v=23',
      };
      var mainFrameFailed = false;
      await controller.setNavigationDelegate(
        NavigationDelegate(
          onWebResourceError: (error) {
            if (error.isForMainFrame ?? true) mainFrameFailed = true;
          },
        ),
      );
      if (!mounted) return;
      setState(() => _controller = controller);
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      try {
        await controller.loadRequest(
          Uri.parse('http://127.0.0.1:$port/$relative'),
        );
        await Future<void>.delayed(const Duration(milliseconds: 400));
        if (mainFrameFailed) {
          await _loadFile(controller, root, relative.split('?').first);
        }
      } catch (_) {
        await _loadFile(controller, root, relative.split('?').first);
      }
    } catch (error, stack) {
      debugPrint('UiV2 celebration film failed: $error\n$stack');
    }
  }

  Future<void> _loadFile(
    WebViewController controller,
    String root,
    String relative,
  ) async {
    final path = '$root/$relative';
    final platform = controller.platform;
    if (platform is WebKitWebViewController) {
      await platform.loadFileWithParams(
        WebKitLoadFileParams(
          absoluteFilePath: path,
          readAccessPath: root,
        ),
      );
      return;
    }
    await controller.loadFile(path);
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      final relative = switch (widget.level) {
        UiV2CelebrationLevel.normal =>
          'assets/ui_v2_web/studio/celebrate-cast/embed-v4.html?level=normal&turn=${widget.castTurn}',
        UiV2CelebrationLevel.great =>
          'assets/ui_v2_web/studio/celebrate-cast/embed-v4.html?level=great&turn=${widget.castTurn}',
        UiV2CelebrationLevel.perfect =>
          'assets/ui_v2_web/studio/lesson-ending/embed-v4.html?v=23',
        UiV2CelebrationLevel.milestone =>
          'assets/ui_v2_web/studio/end-moon/embed-v4.html?v=23',
      };
      return UiV2WebFrame(
        src: uiV2WebAssetUrl(relative),
        onReady: (_) => widget.onWebReady?.call(),
      );
    }
    final controller = _controller;
    if (controller == null) return const SizedBox.expand();
    return WebViewWidget(controller: controller);
  }
}
