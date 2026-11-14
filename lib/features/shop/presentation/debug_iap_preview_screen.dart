import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import 'banana_shop_sheet.dart';

/// Debug-only IAP preview (Chrome / Settings → Debug). No login required.
class DebugIapPreviewScreen extends StatelessWidget {
  const DebugIapPreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0x99000000),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.white,
        elevation: 0,
        title: const Text('IAP preview'),
      ),
      body: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: const BananaShopSheet(),
        ),
      ),
    );
  }
}
