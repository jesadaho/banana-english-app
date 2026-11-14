import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/entities.dart' show SubscriptionTier;
import '../providers/app_providers.dart';
import '../theme/app_colors.dart';
import 'catalog_avatar.dart';
import '../../features/subscription/subscription_access.dart';

/// User avatar driven by [avatarIdProvider].
///
/// Home / Journey use [circular] (default). Settings profile uses
/// `circular: false` so the full character shows without a circle crop.
class UserAvatar extends ConsumerWidget {
  const UserAvatar({
    super.key,
    this.size = 48,
    this.borderWidth = 2,
    this.showShadow = true,
    this.circular = true,
    this.backgroundColor = AppColors.white,
    this.showMembershipFrame = false,
    this.plainBackground = false,
  });

  final double size;
  final double borderWidth;
  final bool showShadow;
  final bool circular;
  final Color backgroundColor;

  /// Pro / Pro Max frame. Off by default: frames show only where other
  /// learners see you (Live Talk, leaderboards), not on your own screens.
  final bool showMembershipFrame;

  /// White disc instead of the character color (Learn path header + pin).
  final bool plainBackground;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final avatarId = ref.watch(avatarIdProvider);
    final subscription = ref.watch(effectiveSubscriptionProvider);
    return Container(
        decoration: BoxDecoration(
          shape: circular ? BoxShape.circle : BoxShape.rectangle,
          border: circular && borderWidth > 0
              ? Border.all(color: backgroundColor, width: borderWidth)
              : null,
          boxShadow: showShadow
              ? [
                  BoxShadow(
                      color: AppColors.charcoal.withValues(alpha: .08),
                      blurRadius: 8,
                      offset: const Offset(0, 3))
                ]
              : null,
        ),
        child: CatalogAvatar(
            avatarId: avatarId,
            size: size,
            circular: circular,
            backgroundOverride: plainBackground ? AppColors.white : null,
            membership: showMembershipFrame
                ? subscription.tier
                : SubscriptionTier.free));
  }
}
