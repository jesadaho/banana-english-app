import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/analytics/analytics_events.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../membership/domain/presale_config.dart';
import '../../../membership/membership_providers.dart';
import '../../../membership/presentation/membership_routes.dart';
import '../../../membership/presentation/widgets/settings_membership_entry.dart';
import '../../../referral/presentation/invite_friends_card.dart';
import 'rewarded_banana_card.dart';
import '../../../shop/presentation/banana_shop_sheet.dart';

/// Shown only when the learner taps start without enough bananas.
Future<void> showOutOfBananasSheet(BuildContext context, {required int cost}) {
  try {
    unawaited(
      ProviderScope.containerOf(context, listen: false)
          .read(analyticsServiceProvider)
          .log(AnalyticsEvents.outOfBananasViewed, {
        AnalyticsParams.bananaCost: cost,
        AnalyticsParams.from: GoRouterState.of(context).uri.path,
      }),
    );
  } catch (_) {}
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => OutOfBananasSheet(cost: cost),
  );
}

class OutOfBananasSheet extends ConsumerWidget {
  const OutOfBananasSheet({super.key, required this.cost});

  final int cost;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Normal sale replaces the coffee tip jar with the Pro Max upgrade.
    final showUpgrade = ref.watch(presalePhaseProvider) == PresalePhase.normal;
    final showShop = !showUpgrade &&
        (ref.watch(featureFlagsProvider).valueOrNull?.iapEnabled ?? true);
    final balance =
        ref.watch(userProfileProvider).valueOrNull?.bananaBalance ?? 0;

    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.cardBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Center(
            child: Image.asset(
              'assets/images/ui_v2/banana_basket_empty.webp',
              width: 132,
              height: 132,
              errorBuilder: (_, __, ___) =>
                  Text('🧺', style: AppTheme.emoji(72)),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            balance <= 0 ? 'กล้วยหมดแล้ว' : 'กล้วยไม่พอ',
            textAlign: TextAlign.center,
            style: AppTheme.thai(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: _ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'ต้องใช้ $cost กล้วย · ตอนนี้มี $balance',
            textAlign: TextAlign.center,
            style: AppTheme.thai(fontSize: 15, color: _muted),
          ),
          if (ref.watch(userProfileProvider).valueOrNull?.nextBananaRefillAt
              case final nextAt?) ...[
            const SizedBox(height: AppSpacing.md),
            Center(child: _NextFreeBananaLine(until: nextAt)),
          ],
          const SizedBox(height: AppSpacing.lg),
          Text(
            'รับกล้วยเพิ่ม',
            style: AppTheme.thai(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _muted,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          const RewardedBananaCard(soft: true),
          const InviteFriendsCard(soft: true),
          if (showUpgrade) ...[
            const SizedBox(height: AppSpacing.md),
            MembershipUpgradeMenuButton(
              onTap: () {
                final router = GoRouter.of(context);
                Navigator.of(context).pop();
                unawaited(router.push(MembershipRoutes.plansFor()));
              },
            ),
          ],
          if (showShop) ...[
            const SizedBox(height: AppSpacing.md),
            PrimaryButton(
              label: 'ซื้อกาแฟเลี้ยง Dev',
              leading: Text('☕', style: AppTheme.emoji(20)),
              onPressed: () {
                Navigator.of(context).pop();
                unawaited(showBananaShopSheet(context));
              },
            ),
          ],
          const SizedBox(height: AppSpacing.xs),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'ไว้ทีหลัง',
              style: AppTheme.body(
                english: false,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NextFreeBananaLine extends StatefulWidget {
  const _NextFreeBananaLine({required this.until});

  final DateTime until;

  @override
  State<_NextFreeBananaLine> createState() => _NextFreeBananaLineState();
}

class _NextFreeBananaLineState extends State<_NextFreeBananaLine> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.until.difference(DateTime.now());
    final seconds = left.isNegative ? 0 : left.inSeconds;
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final label = hours > 0
        ? '$hours:${minutes.toString().padLeft(2, '0')} ชม.'
        : '$minutes:${(seconds % 60).toString().padLeft(2, '0')} นาที';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7E8),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFFF3E6CF)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.schedule_rounded, size: 17, color: _muted),
          const SizedBox(width: 6),
          Text(
            'กล้วยฟรีลูกถัดไปใน ',
            style: AppTheme.thai(fontSize: 14, color: _muted),
          ),
          Text(
            label,
            style: AppTheme.thai(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: _ink,
            ),
          ),
        ],
      ),
    );
  }
}

const _ink = Color(0xFF2E211B);
const _muted = Color(0xFF8A7A6E);
