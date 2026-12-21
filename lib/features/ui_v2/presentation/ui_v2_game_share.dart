import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/theme/app_theme.dart';
import '../../streak/presentation/widgets/streak_image_saver.dart';
import '../domain/ui_v2_game_result_copy.dart';
import 'ui_v2_chrome.dart';
import 'ui_v2_game_result.dart';

const _cardSize = Size(360, 640);
const _pixelRatio = 3.0;

/// What goes on the game share card.
class UiV2GameShareData {
  const UiV2GameShareData({
    required this.copy,
    required this.gameName,
    required this.correct,
    required this.total,
    this.english = false,
  });

  final UiV2GameResultCopy copy;
  final String gameName;
  final int correct;
  final int total;
  final bool english;

  bool get perfect => total > 0 && correct >= total;
  String get fileName =>
      'banana-${gameName.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '-')}.png';
}

/// 9:16 meme card: Capy's sign is the hook, the score rides along.
/// Works for Stories and chats alike.
class UiV2GameShareCard extends StatelessWidget {
  const UiV2GameShareCard({super.key, required this.data});

  final UiV2GameShareData data;

  static const assets = [
    UiV2CapySign.blankAsset,
    UiV2CapySign.goldAsset,
    'assets/images/ui_v2/banana_icon.webp',
  ];

  @override
  Widget build(BuildContext context) {
    final rare = data.copy.rare;
    final hot = rare || data.perfect;
    return SizedBox.fromSize(
      size: _cardSize,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.15),
            radius: 1.0,
            colors: rare
                ? const [Color(0xFFFFD653), Color(0xFFFFE9A6), Color(0xFFFBE3B0)]
                : hot
                    ? const [Color(0xFFFFE7A1), Color(0xFFFFF3CF), Color(0xFFFCEFDC)]
                    : const [Color(0xFFFFF3CF), Color(0xFFFFF8EA), Color(0xFFFCEFDC)],
            stops: const [0, 0.5, 1],
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (hot)
              Positioned(
                top: 70,
                child: CustomPaint(
                  size: const Size(520, 520),
                  painter: UiV2RaysPainter(strength: rare ? 1 : 0.7),
                ),
              ),
            Positioned(
              top: 36,
              child: _BrandPill(),
            ),
            Positioned.fill(
              top: 96,
              child: Column(
                children: [
                  UiV2CapySign(
                    sign: data.copy.sign,
                    gold: rare,
                    height: 300,
                  ),
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Text(
                      data.copy.headline,
                      textAlign: TextAlign.center,
                      style: (data.english ? AppTheme.latin : AppTheme.thai)(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: UiV2Colors.ink,
                        height: 1.25,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '${data.correct}/${data.total} · ${data.gameName}',
                      style: AppTheme.latin(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF8A6A3A),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              bottom: 34,
              child: Text(
                data.english
                    ? 'Speak English every day'
                    : 'ฝึกพูดภาษาอังกฤษทุกวัน',
                style: (data.english ? AppTheme.latin : AppTheme.thai)(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF8A6A3A),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandPill extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 5, 14, 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset('assets/images/ui_v2/banana_icon.webp', width: 20),
          const SizedBox(width: 6),
          Text(
            'Banana English',
            style: AppTheme.latin(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF5A4636),
            ),
          ),
        ],
      ),
    );
  }
}

/// Renders the card, shows a preview, then shares or saves it.
Future<void> shareUiV2GameResult({
  required BuildContext context,
  required UiV2GameShareData data,
  required ContentLocale locale,
  Rect? sharePositionOrigin,
}) async {
  final en = ContentLocaleResolver.isEnglish(locale);
  final textStyle = en ? AppTheme.latin : AppTheme.thai;
  Uint8List? png;
  try {
    png = await captureUiV2GameSharePng(context: context, data: data);
  } catch (e) {
    debugPrint('Game share capture failed: $e');
  }
  if (!context.mounted) return;
  if (png == null || png.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ContentLocaleResolver.streakShareFailed(locale))),
    );
    return;
  }
  final bytes = png;
  await showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: UiV2Colors.page,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE2D7CB),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.memory(
                bytes,
                key: const ValueKey('ui_v2_game_share_preview'),
                height: 300,
                fit: BoxFit.fitHeight,
              ),
            ),
            const SizedBox(height: 16),
            UiV2PrimaryButton(
              label: ContentLocaleResolver.streakShareAction(locale),
              textStyle: textStyle,
              onPressed: () {
                Navigator.pop(sheetContext);
                unawaited(_openShareSheet(
                  bytes: bytes,
                  data: data,
                  en: en,
                  origin: sharePositionOrigin,
                ));
              },
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(sheetContext);
                unawaited(_save(context, bytes, data, locale));
              },
              child: Text(
                ContentLocaleResolver.streakSaveImage(locale),
                style: textStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: UiV2Colors.muted,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Paints [UiV2GameShareCard] off screen and returns a PNG.
Future<Uint8List> captureUiV2GameSharePng({
  required BuildContext context,
  required UiV2GameShareData data,
}) async {
  await Future.wait([
    for (final asset in UiV2GameShareCard.assets)
      precacheImage(AssetImage(asset), context),
  ]);
  if (!context.mounted) throw StateError('Share context unmounted');

  final theme = Theme.of(context);
  final overlay = Overlay.of(context, rootOverlay: true);
  final boundaryKey = GlobalKey();
  final entry = OverlayEntry(
    builder: (overlayContext) => Positioned(
      left: -_cardSize.width - 80,
      top: 0,
      width: _cardSize.width,
      height: _cardSize.height,
      child: MediaQuery(
        data: MediaQuery.of(overlayContext).copyWith(
          size: _cardSize,
          devicePixelRatio: _pixelRatio,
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
                child: UiV2GameShareCard(data: data),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  overlay.insert(entry);
  await WidgetsBinding.instance.endOfFrame;
  await WidgetsBinding.instance.endOfFrame;
  await Future<void>.delayed(const Duration(milliseconds: 80));
  try {
    final boundary = boundaryKey.currentContext?.findRenderObject()
        as RenderRepaintBoundary?;
    if (boundary == null) throw StateError('Share card was not painted');
    final image = await boundary.toImage(pixelRatio: _pixelRatio);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    if (bytes == null) throw StateError('Share card encode failed');
    return bytes.buffer.asUint8List();
  } finally {
    entry.remove();
  }
}

Future<void> _openShareSheet({
  required Uint8List bytes,
  required UiV2GameShareData data,
  required bool en,
  Rect? origin,
}) async {
  final name = data.fileName;
  final file = kIsWeb
      ? XFile.fromData(bytes, mimeType: 'image/png', name: name)
      : XFile(await _writeTemp(bytes, name), mimeType: 'image/png', name: name);
  final text = en
      ? 'Capy gave me a "${data.copy.sign}" sign 😎 ${data.correct}/${data.total} in ${data.gameName} · Banana English'
      : 'Capy ให้ป้าย "${data.copy.sign}" 😎 ${data.correct}/${data.total} ใน ${data.gameName} · Banana English';
  await SharePlus.instance.share(
    ShareParams(
      files: [file],
      fileNameOverrides: [name],
      text: text,
      title: 'Banana English',
      sharePositionOrigin: origin,
    ),
  );
}

Future<String> _writeTemp(Uint8List bytes, String name) async {
  final dir = await getTemporaryDirectory();
  final path = '${dir.path}/$name';
  await XFile.fromData(bytes, mimeType: 'image/png', name: name).saveTo(path);
  return path;
}

Future<void> _save(
  BuildContext context,
  Uint8List bytes,
  UiV2GameShareData data,
  ContentLocale locale,
) async {
  try {
    await saveStreakPng(bytes, data.fileName);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ContentLocaleResolver.streakSaveImageDone(locale))),
    );
  } catch (e) {
    debugPrint('Game share save failed: $e');
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ContentLocaleResolver.streakSaveImageFailed(locale)),
      ),
    );
  }
}
