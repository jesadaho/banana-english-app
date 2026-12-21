import 'dart:html' as html;
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';

class UiV2WebFrame extends StatefulWidget {
  const UiV2WebFrame({
    super.key,
    required this.src,
    this.onReady,
  });

  final String src;
  final void Function(UiV2WebFrameHandle handle)? onReady;

  @override
  State<UiV2WebFrame> createState() => _UiV2WebFrameState();
}

class _UiV2WebFrameState extends State<UiV2WebFrame> {
  static int _seq = 0;
  late final String _viewType;

  @override
  void initState() {
    super.initState();
    _viewType = 'ui-v2-web-frame-${_seq++}';
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
      final iframe = html.IFrameElement()
        ..src = widget.src
        ..style.border = 'none'
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.pointerEvents = 'none'
        ..allow = 'autoplay';
      iframe.onLoad.listen((_) {
        widget.onReady?.call(UiV2WebFrameHandle(iframe));
      });
      return iframe;
    });
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(viewType: _viewType);
  }
}

class UiV2WebFrameHandle {
  UiV2WebFrameHandle(this._iframe);

  final html.IFrameElement _iframe;

  void post(String message) {
    _iframe.contentWindow?.postMessage(message, '*');
  }
}

String uiV2WebAssetUrl(String assetPath) {
  final base = Uri.base;
  final asset = Uri.parse(assetPath);
  return Uri(
    scheme: base.scheme,
    host: base.host,
    port: base.hasPort ? base.port : null,
    path: '/assets/${asset.path}',
    query: asset.hasQuery ? asset.query : null,
  ).toString();
}
