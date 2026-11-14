import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/entities.dart';
import '../../features/events/data/events_repository.dart';
import '../../features/settings/domain/default_avatars.dart';

/// Shared layers: catalog background, transparent portrait, membership frame.
/// Membership describes the person, never the rarity of the chosen character.
class CatalogAvatar extends ConsumerWidget {
  const CatalogAvatar(
      {super.key,
      required this.avatarId,
      this.size = 48,
      this.membership = SubscriptionTier.free,
      this.circular = true,
      this.backgroundOverride,
      this.imageUrl,
      this.imageBgColor});
  final String? avatarId;
  final double size;
  final SubscriptionTier membership;
  final bool circular;

  /// Replaces the character's catalog color (e.g. white on the Learn path,
  /// so the avatar never clashes with colored path nodes).
  final Color? backgroundOverride;

  /// Event avatars skip the catalog and load this URL (or the profile map).
  final String? imageUrl;

  /// Circle color (#RRGGBB) for an event avatar passed via [imageUrl].
  final String? imageBgColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final granted = ref.watch(eventAvatarsProvider)[avatarId ?? ''];
    final eventUrl = imageUrl ?? granted?.imageUrl;
    if (eventUrl != null && eventUrl.isNotEmpty) {
      final bg = backgroundOverride ??
          parseHexColor(imageUrl != null ? imageBgColor : granted?.bgColor);
      return _eventPortrait(eventUrl, bg);
    }
    final avatar = DefaultAvatars.byId(avatarId);
    final colors = backgroundOverride != null
        ? [backgroundOverride!]
        : avatar.backgroundColors;
    final portrait = Image.asset(avatar.assetPath,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => const Icon(Icons.person_rounded));
    // Profile-card artwork sits directly on the card, without a tile or ring.
    // Move the transparent lower margin below the slot so the bust meets its base.
    if (!circular) {
      return SizedBox(
        width: size,
        height: size,
        child: ClipRect(
          child: avatar.layered
              ? Transform.translate(
                  offset: Offset(0, size * .06),
                  child: Transform.scale(scale: 1.05, child: portrait),
                )
              : portrait,
        ),
      );
    }
    return SizedBox(
        width: size,
        height: size,
        child: Stack(fit: StackFit.expand, children: [
          Container(
            decoration: BoxDecoration(
              shape: circular ? BoxShape.circle : BoxShape.rectangle,
              borderRadius: circular ? null : BorderRadius.circular(size * .16),
              color: colors.length == 1 ? colors.first : null,
              gradient: colors.length > 1
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: colors)
                  : null,
            ),
            clipBehavior: Clip.antiAlias,
            child: avatar.layered
                ? (circular
                    // Fill the transparent bottom margin with the bust while
                    // keeping headroom. Only the portrait moves, not its frame.
                    // Small chips (leaderboards, Live Talk listeners) zoom in
                    // on the face so the character still reads at 30–40px.
                    ? Transform.translate(
                        offset: Offset(0, size * (size <= 44 ? .10 : .045)),
                        child: Transform.scale(
                            scale: size <= 44 ? 1.32 : 1.10, child: portrait))
                    : portrait)
                : Transform.translate(
                    offset: Offset(0, size * .1),
                    child: Transform.scale(scale: 1.22, child: portrait)),
          ),
          // Frame = the person's membership (Pro / Pro Max) only. Callers pass
          // [membership] just where others see you: Live Talk, leaderboards.
          if (circular && membership != SubscriptionTier.free)
            IgnorePointer(
                child: CustomPaint(painter: _AvatarFrame(membership))),
        ]));
  }

  Widget _eventPortrait(String url, Color? background) {
    final portrait = Image(
      image: CachedNetworkImageProvider(url),
      fit: BoxFit.cover,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => Image.asset(
        DefaultAvatars.fallbackAsset,
        fit: BoxFit.contain,
      ),
    );
    if (!circular) {
      return SizedBox(width: size, height: size, child: ClipRect(child: portrait));
    }
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            decoration: BoxDecoration(shape: BoxShape.circle, color: background),
            clipBehavior: Clip.antiAlias,
            child: portrait,
          ),
          if (membership != SubscriptionTier.free)
            IgnorePointer(child: CustomPaint(painter: _AvatarFrame(membership))),
        ],
      ),
    );
  }
}

class _AvatarFrame extends CustomPainter {
  const _AvatarFrame(this.membership);
  final SubscriptionTier membership;
  @override
  void paint(Canvas canvas, Size size) {
    final width = (size.width * .025).clamp(1.0, 4.0);
    final rect = (Offset.zero & size).deflate(width);
    // Pro = silver, Pro Max = gold (+ sparkle): silver < gold reads at a glance.
    final colors = membership == SubscriptionTier.proMax
        ? const [Color(0xFFFFEBA1), Color(0xFFBC8B30), Color(0xFFFFE6A0)]
        : const [Color(0xFFF4F6F9), Color(0xFF9AA3B2), Color(0xFFE6EAF0)];
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..shader = LinearGradient(colors: colors).createShader(rect);
    canvas.drawOval(rect, paint);
    if (membership == SubscriptionTier.proMax) {
      final center = Offset(size.width * .84, size.height * .16);
      final r = size.width * .07;
      final path = Path()
        ..moveTo(center.dx, center.dy - r)
        ..lineTo(center.dx + r * .3, center.dy - r * .3)
        ..lineTo(center.dx + r, center.dy)
        ..lineTo(center.dx + r * .3, center.dy + r * .3)
        ..lineTo(center.dx, center.dy + r)
        ..lineTo(center.dx - r * .3, center.dy + r * .3)
        ..lineTo(center.dx - r, center.dy)
        ..lineTo(center.dx - r * .3, center.dy - r * .3)
        ..close();
      canvas.drawPath(path, Paint()..color = const Color(0xFFFFEBA1));
    }
  }

  @override
  bool shouldRepaint(_AvatarFrame oldDelegate) =>
      oldDelegate.membership != membership;
}

/// Parses `#RRGGBB` (or `RRGGBB`) from the API; null when missing or invalid.
Color? parseHexColor(String? hex) {
  final raw = hex?.trim().replaceFirst('#', '') ?? '';
  if (raw.length != 6) return null;
  final value = int.tryParse(raw, radix: 16);
  return value == null ? null : Color(0xFF000000 | value);
}
