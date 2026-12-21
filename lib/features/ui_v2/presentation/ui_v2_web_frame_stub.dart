import 'package:flutter/widgets.dart';

class UiV2WebFrame extends StatelessWidget {
  const UiV2WebFrame({
    super.key,
    required this.src,
    this.onReady,
  });

  final String src;
  final void Function(UiV2WebFrameHandle handle)? onReady;

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

class UiV2WebFrameHandle {
  void post(String message) {}
}

String uiV2WebAssetUrl(String assetPath) => assetPath;
