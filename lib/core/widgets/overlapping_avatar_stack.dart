import 'package:flutter/material.dart';

import 'package:banana_english/core/widgets/catalog_avatar.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Overlapping circular avatars for intro social proof.
///
/// Shows up to [maxFaces] faces, then a `+N` pill for the remainder.
/// Adjacent circles overlap by ~33% of [size].
class OverlappingAvatarStack extends StatelessWidget {
  const OverlappingAvatarStack({
    super.key,
    required this.avatarIds,
    required this.total,
    this.size = 36,
    this.maxFaces = 5,
    this.overlapFraction = 0.33,
  });

  final List<String> avatarIds;
  final int total;
  final double size;
  final int maxFaces;

  /// 0.30–0.35 ≈ adjacent circles share ~1/3 of diameter.
  final double overlapFraction;

  @override
  Widget build(BuildContext context) {
    if (total <= 0 && avatarIds.isEmpty) {
      return const SizedBox.shrink();
    }

    final faces = avatarIds.take(maxFaces).toList(growable: false);
    final shown = faces.length;
    final extra = (total - shown).clamp(0, 9999);
    if (shown == 0 && extra <= 0) {
      return const SizedBox.shrink();
    }

    final step = size * (1 - overlapFraction);
    final faceCount = shown + (extra > 0 ? 1 : 0);
    final width = faceCount <= 1 ? size : size + step * (faceCount - 1);

    return SizedBox(
      height: size,
      width: width,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < shown; i++)
            Positioned(
              left: i * step,
              child: _FaceAvatar(avatarId: faces[i], size: size),
            ),
          if (extra > 0)
            Positioned(
              left: shown * step,
              child: _PlusChip(count: extra, size: size),
            ),
        ],
      ),
    );
  }
}

class _FaceAvatar extends StatelessWidget {
  const _FaceAvatar({required this.avatarId, required this.size});

  final String avatarId;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CatalogAvatar(avatarId: avatarId, size: size);
  }
}

class _PlusChip extends StatelessWidget {
  const _PlusChip({required this.count, required this.size});

  final int count;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.landingCream,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.10),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Text(
        '+$count',
        style: AppTheme.latin(
          fontSize: size * 0.32,
          fontWeight: FontWeight.w800,
          color: AppColors.landingBrown,
        ),
      ),
    );
  }
}
