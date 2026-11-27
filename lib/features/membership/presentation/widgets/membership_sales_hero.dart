import 'package:flutter/material.dart';

import '../../../../core/services/feature_flags_remote_config.dart';
import '../membership_theme.dart';
import 'membership_idle_hero.dart';

const _assetDir = 'assets/images/membership';

/// Sales-page hero. Default is the design card; Remote Config
/// `membership_sales_hero=idle` restores the Teacher B animation.
class MembershipSalesHero extends StatelessWidget {
  const MembershipSalesHero({super.key, required this.plan, required this.variant});

  final MembershipPlan plan;
  final String? variant;

  @override
  Widget build(BuildContext context) {
    if (!FeatureFlags.membershipSalesUsesCard(variant)) {
      return MembershipIdleHero(plan: plan);
    }
    return _DesignCardHero(plan: plan);
  }
}

class _DesignCardHero extends StatelessWidget {
  const _DesignCardHero({required this.plan});

  final MembershipPlan plan;

  @override
  Widget build(BuildContext context) {
    final isPro = plan == MembershipPlan.pro;
    final glow = isPro ? const Color(0xFF3191FF) : const Color(0xFFF7AF27);
    return SizedBox(
      height: 210,
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: DecoratedBox(
          decoration: BoxDecoration(
            boxShadow: [
              BoxShadow(
                color: glow.withValues(alpha: 0.28),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Image.asset(
            isPro
                ? '$_assetDir/pro_exclusive_access_card.webp'
                : '$_assetDir/early_bird_card.webp',
            fit: BoxFit.contain,
            semanticLabel: isPro
                ? 'การ์ด Banana Pro'
                : 'การ์ด Banana Pro Max',
          ),
        ),
      ),
    );
  }
}
