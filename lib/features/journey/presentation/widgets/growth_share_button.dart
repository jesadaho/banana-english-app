import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../streak/presentation/widgets/streak_share.dart';

/// Header pill (same footprint as the currency chips) that shares the
/// Growth hero card painted under [captureKey] as a PNG.
class GrowthShareButton extends StatefulWidget {
  const GrowthShareButton({
    super.key,
    required this.captureKey,
    required this.locale,
    this.band,
  });

  final GlobalKey captureKey;
  final ContentLocale locale;
  final String? band;

  @override
  State<GrowthShareButton> createState() => _GrowthShareButtonState();
}

class _GrowthShareButtonState extends State<GrowthShareButton> {
  bool _busy = false;

  Future<void> _share() async {
    if (_busy) return;
    AppHaptics.selection();
    setState(() => _busy = true);
    final box = context.findRenderObject() as RenderBox?;
    final origin =
        box == null ? null : box.localToGlobal(Offset.zero) & box.size;
    try {
      final boundary = widget.captureKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) throw StateError('Hero card not painted');
      final image = await boundary.toImage(pixelRatio: 3);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('PNG encode failed');
      final bytes = data.buffer.asUint8List();

      const filename = 'banana-english-growth.png';
      final file = kIsWeb
          ? XFile.fromData(bytes, mimeType: 'image/png', name: filename)
          : XFile(
              await _writeTemp(bytes, filename),
              mimeType: 'image/png',
              name: filename,
            );
      await SharePlus.instance.share(
        ShareParams(
          files: [file],
          fileNameOverrides: [filename],
          text: ContentLocaleResolver.growthShareCaption(
            widget.locale,
            widget.band,
          ),
          title: 'Banana English',
          sharePositionOrigin: origin,
        ),
      );
    } catch (e) {
      debugPrint('Growth share failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ContentLocaleResolver.growthShareFailed(widget.locale),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static Future<String> _writeTemp(Uint8List bytes, String filename) async {
    final dir = await getTemporaryDirectory();
    final path = '${dir.path}/$filename';
    await XFile.fromData(bytes, mimeType: 'image/png', name: filename)
        .saveTo(path);
    return path;
  }

  @override
  Widget build(BuildContext context) {
    // Same pill as the Settings button next to it (cream, thin border,
    // icon + label) so the two header actions read as one set.
    final textStyle = ContentLocaleResolver.isEnglish(widget.locale)
        ? AppTheme.latin
        : AppTheme.thai;
    return Material(
      color: AppColors.creamBackground,
      shape: const StadiumBorder(side: BorderSide(color: Color(0xFFE6DED3))),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: _busy ? null : _share,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox.square(
                  dimension: 16,
                  child: _busy
                      ? const CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.headingBrown,
                        )
                      : Icon(
                          streakShareIcon(),
                          size: 16,
                          color: AppColors.headingBrown,
                        ),
                ),
                const SizedBox(width: 5),
                Text(
                  ContentLocaleResolver.growthShareLabel(widget.locale),
                  style: textStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.headingBrown,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
