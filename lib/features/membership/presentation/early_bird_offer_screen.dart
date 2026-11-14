import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/app_providers.dart';
import '../membership_providers.dart';
import 'membership_routes.dart';
import 'membership_theme.dart';
import 'widgets/early_bird_layout.dart';

/// Screen 01 — Early Bird reserve offer, shown after the daily lessons.
class EarlyBirdOfferScreen extends ConsumerStatefulWidget {
  const EarlyBirdOfferScreen({super.key, required this.source});

  /// `offer_day_<n>` or `settings`.
  final String source;

  @override
  ConsumerState<EarlyBirdOfferScreen> createState() =>
      _EarlyBirdOfferScreenState();
}

class _EarlyBirdOfferScreenState extends ConsumerState<EarlyBirdOfferScreen> {
  bool _busy = false;
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    unawaited(ref
        .read(analyticsServiceProvider)
        .log('presale_offer_shown', {'source': widget.source}));
  }

  void _logDismissed() {
    if (_closed) return;
    _closed = true;
    unawaited(ref
        .read(analyticsServiceProvider)
        .log('presale_offer_dismissed', {'source': widget.source}));
  }

  void _dismiss() {
    _logDismissed();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/train');
    }
  }

  Future<void> _claim() async {
    if (_busy) return;
    if (ref.read(earlyBirdReservationProvider).reserved) {
      _closed = true;
      context.pushReplacement(MembershipRoutes.reserved);
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(membershipActionsProvider).reserve(source: widget.source);
      if (!mounted) return;
      _closed = true;
      context.pushReplacement(MembershipRoutes.reserved);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('จองสิทธิ์ไม่สำเร็จ ลองใหม่อีกครั้งนะ'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(presaleConfigProvider);
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _logDismissed();
      },
      child: EarlyBirdLayout(
        config: config,
        invite: '✦ EARLY BIRD INVITATION ✦',
        title: 'ยินดีด้วย! คุณได้รับสิทธิ์จอง',
        subtitle: 'จองล่วงหน้าในราคาพิเศษ ก่อนเปิดขายจริง',
        onClose: _dismiss,
        footer: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('สิทธิ์มีจำนวนจำกัด',
                textAlign: TextAlign.center,
                style: membershipText(11,
                    weight: FontWeight.w700,
                    color: MembershipColors.earlyLimited)),
          ),
          MembershipPrimaryButton(
            label: 'จองสิทธิ์ฟรี',
            loading: _busy,
            onPressed: _claim,
          ),
          const MembershipFine('ยังไม่ต้องชำระเงิน • ไม่มีข้อผูกมัด', top: 10),
        ],
        hideWhenScrolled:
            MembershipSecondaryButton(label: 'ไว้คราวหน้า', onTap: _dismiss),
      ),
    );
  }
}
