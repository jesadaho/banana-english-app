import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/speaking_tree_stage.dart';
import 'streak_image_saver.dart';
import 'streak_share_card.dart';

const _shareLogicalSize = Size(360, 640);
const _sharePixelRatio = 3.0;

IconData streakShareIcon() {
  return defaultTargetPlatform == TargetPlatform.iOS
      ? Icons.ios_share_rounded
      : Icons.share_rounded;
}

Future<void> shareStreakCelebration({
  required BuildContext context,
  required int streakDays,
  required ContentLocale locale,
  Rect? sharePositionOrigin,
}) async {
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const Center(
      child: SizedBox(
        width: 36,
        height: 36,
        child: CircularProgressIndicator(strokeWidth: 3),
      ),
    ),
  );

  Uint8List? bytes;
  try {
    bytes = await captureStreakSharePng(
      context: context,
      streakDays: streakDays,
      locale: locale,
    );
  } catch (e) {
    debugPrint('Streak share capture failed: $e');
  }

  if (!context.mounted) return;
  Navigator.of(context, rootNavigator: true).pop();
  if (bytes == null || bytes.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ContentLocaleResolver.streakShareFailed(locale))),
    );
    return;
  }

  final png = bytes;
  await showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.cardBorder,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.memory(
                  png,
                  height: 168,
                  fit: BoxFit.fitHeight,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    unawaited(
                      _openNativeShareSheet(
                        bytes: png,
                        streakDays: streakDays,
                        locale: locale,
                        sharePositionOrigin: sharePositionOrigin,
                      ),
                    );
                  },
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                    backgroundColor: const Color(0xFFFFC21C),
                    foregroundColor: AppColors.charcoal,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  icon: Icon(streakShareIcon(), size: 22),
                  label: Text(
                    ContentLocaleResolver.streakShareAction(locale),
                    style: (ContentLocaleResolver.isEnglish(locale)
                        ? AppTheme.latin
                        : AppTheme.thai)(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.charcoal,
                    ),
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  unawaited(_saveImage(context, png, streakDays, locale));
                },
                child: Text(
                  ContentLocaleResolver.streakSaveImage(locale),
                  style: (ContentLocaleResolver.isEnglish(locale)
                      ? AppTheme.latin
                      : AppTheme.thai)(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.mutedGray,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

Future<Uint8List> captureStreakSharePng({
  required BuildContext context,
  required int streakDays,
  required ContentLocale locale,
}) async {
  final stage = speakingTreeStageFor(streakDays);
  await Future.wait([
    precacheImage(AssetImage(stage.sceneAsset(streakDays)), context),
    precacheImage(AssetImage(stage.treeAsset), context),
    if (stage.characterAsset != null)
      precacheImage(AssetImage(stage.characterAsset!), context),
  ]);
  if (!context.mounted) {
    throw StateError('Share context unmounted');
  }

  final theme = Theme.of(context);
  final overlay = Overlay.of(context, rootOverlay: true);
  final boundaryKey = GlobalKey();
  final entry = OverlayEntry(
    builder: (overlayContext) {
      final media = MediaQuery.of(overlayContext);
      return Positioned(
        left: -_shareLogicalSize.width - 80,
        top: 0,
        width: _shareLogicalSize.width,
        height: _shareLogicalSize.height,
        child: MediaQuery(
          data: media.copyWith(
            size: _shareLogicalSize,
            devicePixelRatio: _sharePixelRatio,
            padding: EdgeInsets.zero,
            viewPadding: EdgeInsets.zero,
            viewInsets: EdgeInsets.zero,
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Theme(
              data: theme,
              child: Material(
                color: Colors.transparent,
                child: RepaintBoundary(
                  key: boundaryKey,
                  child: StreakShareCard(
                    streakDays: streakDays,
                    locale: locale,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  overlay.insert(entry);
  await WidgetsBinding.instance.endOfFrame;
  await WidgetsBinding.instance.endOfFrame;
  await Future<void>.delayed(const Duration(milliseconds: 80));

  try {
    final boundary = boundaryKey.currentContext?.findRenderObject()
        as RenderRepaintBoundary?;
    if (boundary == null) {
      throw StateError('Share card was not painted');
    }
    final image = await boundary.toImage(pixelRatio: _sharePixelRatio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) {
      throw StateError('Share card encode failed');
    }
    return data.buffer.asUint8List();
  } finally {
    entry.remove();
  }
}

Future<void> _openNativeShareSheet({
  required Uint8List bytes,
  required int streakDays,
  required ContentLocale locale,
  Rect? sharePositionOrigin,
}) async {
  final filename = 'banana-streak-$streakDays.png';
  final xFile = kIsWeb
      ? XFile.fromData(bytes, mimeType: 'image/png', name: filename)
      : XFile(
          await _writeTempPng(bytes, filename),
          mimeType: 'image/png',
          name: filename,
        );

  await SharePlus.instance.share(
    ShareParams(
      files: [xFile],
      fileNameOverrides: [filename],
      text: ContentLocaleResolver.streakShareCaption(streakDays, locale),
      title: 'Banana English',
      sharePositionOrigin: sharePositionOrigin,
    ),
  );
}

Future<String> _writeTempPng(Uint8List bytes, String filename) async {
  final dir = await getTemporaryDirectory();
  final path = '${dir.path}/$filename';
  await XFile.fromData(bytes, mimeType: 'image/png', name: filename)
      .saveTo(path);
  return path;
}

Future<void> _saveImage(
  BuildContext context,
  Uint8List bytes,
  int streakDays,
  ContentLocale locale,
) async {
  try {
    await saveStreakPng(bytes, 'banana-streak-$streakDays.png');
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(ContentLocaleResolver.streakSaveImageDone(locale))),
    );
  } catch (e) {
    debugPrint('Streak save image failed: $e');
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ContentLocaleResolver.streakSaveImageFailed(locale)),
      ),
    );
  }
}
