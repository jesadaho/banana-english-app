import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';

/// "ชวนเพื่อน รับ Pro ฟรี" entry shown in the banana wallet sheet.
///
/// [soft] is the cream, borderless variant used in the out-of-bananas sheet.
/// Hidden when Remote Config `referral_enabled` is false.
class InviteFriendsCard extends ConsumerWidget {
  const InviteFriendsCard({super.key, this.soft = false});

  final bool soft;

  void _open(BuildContext context) {
    final router = GoRouter.of(context);
    Navigator.of(context).maybePop();
    unawaited(router.push('/invite'));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled =
        ref.watch(featureFlagsProvider).valueOrNull?.referralEnabled ?? true;
    if (!enabled) return const SizedBox.shrink();
    final locale = ref.watch(contentLocaleProvider);
    final english = ContentLocaleResolver.isEnglish(locale);
    // Soft variant matches MembershipUpgradeMenuButton (66 × r17) in banana sheets.
    final radius = BorderRadius.circular(soft ? 17 : 16);
    return Material(
      color: soft ? AppColors.landingCream : AppColors.white,
      borderRadius: radius,
      child: InkWell(
        onTap: () => _open(context),
        borderRadius: radius,
        child: Container(
          height: soft ? 66 : null,
          padding: soft
              ? const EdgeInsets.symmetric(horizontal: 20)
              : const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: soft
              ? null
              : BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(color: AppColors.bananaYellow, width: 2),
                ),
          alignment: soft ? Alignment.centerLeft : null,
          child: Row(
            children: [
              if (soft)
                SparkleIcon(
                  child: Text('🎁', style: AppTheme.emoji(28)),
                )
              else
                Text('🎁', style: AppTheme.emoji(28)),
              SizedBox(width: soft ? 16 : 12),
              Expanded(
                child: Text(
                  ContentLocaleResolver.referralInviteCardTitle(locale),
                  style: english
                      ? AppTheme.latin(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.landingBrown,
                        )
                      : AppTheme.thai(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.landingBrown,
                        ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.landingBrown,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Wraps an icon with short yellow "shine" strokes at its top-left.
class SparkleIcon extends StatelessWidget {
  const SparkleIcon({super.key, required this.child, this.strokes = 3});

  final Widget child;
  final int strokes;

  @override
  Widget build(BuildContext context) {
    Widget stroke(double angle, double length) => Transform.rotate(
          angle: angle,
          child: Container(
            width: length,
            height: 3.5,
            decoration: BoxDecoration(
              color: AppColors.bananaYellow,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        if (strokes >= 3)
          Positioned(left: -14, top: 16, child: stroke(0.35, 10)),
        Positioned(left: -10, top: 2, child: stroke(0.8, 11)),
        Positioned(left: 3, top: -8, child: stroke(1.3, 11)),
      ],
    );
  }
}
