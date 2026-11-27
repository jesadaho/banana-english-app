import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../domain/presale_config.dart';
import 'membership_routes.dart';
import 'widgets/settings_membership_entry.dart';

/// Debug: every Settings membership card (04, 05, 07) with sample dates.
class DebugMembershipCardsScreen extends StatelessWidget {
  const DebugMembershipCardsScreen({super.key});

  PresaleConfig _config({required Duration opensIn, bool countdown = true}) {
    final opens = DateTime.now().add(opensIn).toUtc();
    final closes = opens.add(const Duration(days: 7));
    return PresaleConfig.parse(
      '{"offerEnabled":true,"earlySaleEnabled":true,'
      '"saleOpensAt":"${opens.toIso8601String()}",'
      '"saleClosesAt":"${closes.toIso8601String()}",'
      '"priceThb":780,"showCountdown":$countdown}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final reserve = _config(opensIn: const Duration(days: 3, hours: 5));
    final open = _config(opensIn: const Duration(days: -1));
    final openNoCountdown =
        _config(opensIn: const Duration(days: -1), countdown: false);
    final sections = <(String, Widget)>[
      ('04 · จองแล้ว (ก่อนเปิดขาย)', EarlyBirdReservationCard(config: reserve)),
      ('ยังไม่จอง (ก่อนเปิดขาย)', EarlyBirdReserveEntry(config: reserve)),
      (
        '05 · เปิดขาย · จองแล้ว',
        EarlyBirdLaunchBanner(config: open, reserved: true),
      ),
      (
        '05 · เปิดขาย · ไม่ได้จอง',
        EarlyBirdLaunchBanner(config: open, reserved: false),
      ),
      (
        '05 · showCountdown:false',
        EarlyBirdLaunchBanner(config: openNoCountdown, reserved: true),
      ),
      ('07 · เมนูอัปเกรด', const MembershipUpgradeMenuButton()),
    ];
    return Scaffold(
      backgroundColor: const Color(0xFFFFFCF8),
      appBar: AppBar(title: const Text('Membership cards (debug)')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        children: [
          FilledButton(
            onPressed: () => context.push(MembershipRoutes.proLaunch),
            child: const Text('08 · Open Banana Pro Launch Offer'),
          ),
          for (final (label, card) in sections) ...[
            Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 8),
              child: Text(label, style: Theme.of(context).textTheme.labelLarge),
            ),
            card,
          ],
        ],
      ),
    );
  }
}
