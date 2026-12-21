import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/services/purchase_service.dart';
import '../domain/membership_catalog.dart';
import '../domain/presale_config.dart';
import '../membership_providers.dart';
import 'membership_copy.dart';
import 'membership_purchase_feedback.dart';
import 'purchase_sign_in_page.dart';
import 'membership_theme.dart';
import 'widgets/early_bird_layout.dart';

/// Screen 06 — Special Offer / Early Bird purchase (same SKU).
class EarlyBirdPurchaseScreen extends ConsumerStatefulWidget {
  const EarlyBirdPurchaseScreen({super.key});

  @override
  ConsumerState<EarlyBirdPurchaseScreen> createState() =>
      _EarlyBirdPurchaseScreenState();
}

class _EarlyBirdPurchaseScreenState
    extends ConsumerState<EarlyBirdPurchaseScreen> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(ref.read(analyticsServiceProvider).log(
      'membership_paywall_viewed',
      {'screen': 'special_offer_purchase'},
    ));
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/settings');
    }
  }

  Future<void> _buy(MembershipStoreProduct? product) async {
    if (_busy) return;
    if (product == null) {
      showMembershipStoreUnavailable(context);
      return;
    }
    final proceed = await confirmPurchaseSignIn(context, ref);
    if (!proceed || !mounted) return;
    setState(() => _busy = true);
    try {
      final status = await ref
          .read(membershipActionsProvider)
          .purchase(product, screen: 'special_offer_purchase');
      if (!mounted) return;
      showMembershipPurchaseResult(context, status);
      _close();
    } on PurchaseCancelledException {
      if (mounted) setState(() => _busy = false);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      showMembershipPurchaseFailed(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(presaleConfigProvider);
    final phase = ref.watch(presalePhaseProvider);
    final reserved = ref.watch(earlyBirdReservationProvider).reserved;
    final special = phase == PresalePhase.specialOffer;
    final product = ref
        .watch(membershipStoreProductsProvider(MembershipOfferings.earlyBird))
        .valueOrNull?[earlyBirdProductId];
    final price = '฿${config.priceThb}';
    final invite = special
        ? '✦ SPECIAL OFFER ✦'
        : reserved
            ? '✦ YOUR EARLY BIRD IS READY ✦'
            : '✦ EARLY BIRD เปิดขายแล้ว ✦';
    final subtitle = special
        ? 'ราคาพิเศษสำหรับสมาชิกใหม่ — เริ่มฝึกพูดเต็มที่ได้เลย'
        : reserved
            ? 'ราคาที่คุณจองไว้ พร้อมให้เริ่มฝึกพูดเต็มที่'
            : 'ราคาพิเศษเฉพาะช่วงเปิดขาย Early Bird';
    return EarlyBirdLayout(
      config: config,
      invite: invite,
      title: 'ฝึกพูดอังกฤษได้ไม่จำกัด',
      subtitle: subtitle,
      footerHeight: 145,
      onClose: _close,
      trailing: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MembershipRestoreLink(busy: _busy),
          const MembershipLegalLinks(),
        ],
      ),
      footer: [
        MembershipPrimaryButton(
          label: special
              ? 'รับ Special Offer · $price/ปี'
              : 'ซื้อ Pro Max · $price/ปี',
          loading: _busy,
          onPressed: () => _buy(product),
        ),
        const MembershipFine(
            'ตรวจสอบรายละเอียดและยืนยันการชำระเงินในขั้นตอนถัดไป\n'
            '${MembershipCopy.earlyBirdRenewalNote}',
            top: 8),
      ],
    );
  }
}
