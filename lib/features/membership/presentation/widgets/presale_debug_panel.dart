import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers/app_providers.dart';
import '../../domain/presale_config.dart';
import '../../domain/presale_offer_schedule.dart';
import '../../membership_providers.dart';
import '../membership_routes.dart';

/// Settings debug: force the presale phase, reset the offer schedule and open
/// the membership screens directly.
class PresaleDebugPanel extends ConsumerStatefulWidget {
  const PresaleDebugPanel({super.key});

  @override
  ConsumerState<PresaleDebugPanel> createState() => _PresaleDebugPanelState();
}

class _PresaleDebugPanelState extends ConsumerState<PresaleDebugPanel> {
  @override
  Widget build(BuildContext context) {
    final override = ref.watch(presalePhaseDebugOverrideProvider);
    final phase = ref.watch(presalePhaseProvider);
    final reserved = ref.watch(earlyBirdReservationProvider).reserved;
    final store = PresaleOfferStore(ref.read(sharedPreferencesProvider));
    final today = presaleDayKey(DateTime.now());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Pro Max presale · phase: ${phase.name}'
          '${reserved ? ' · reserved' : ''}'
          '${ref.watch(specialOfferEligibleProvider) ? ' · special eligible' : ''}',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        Text(
          'nodes today ${store.nodesToday(today)} · '
          'first offer ${store.firstOfferDay ?? '-'} · '
          'last shown ${store.lastShownDay ?? '-'}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            ChoiceChip(
              label: const Text('RC'),
              selected: override == null,
              onSelected: (_) => ref
                  .read(presalePhaseDebugOverrideProvider.notifier)
                  .state = null,
            ),
            for (final p in PresalePhase.values)
              ChoiceChip(
                label: Text(p.name),
                selected: override == p,
                onSelected: (_) => ref
                    .read(presalePhaseDebugOverrideProvider.notifier)
                    .state = p,
              ),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            OutlinedButton(
              onPressed: () async {
                await store.reset();
                if (!mounted) return;
                setState(() {});
                ScaffoldMessenger.of(this.context).showSnackBar(
                  const SnackBar(content: Text('Reset presale offer schedule')),
                );
              },
              child: const Text('Reset offer schedule'),
            ),
            OutlinedButton(
              onPressed: () =>
                  context.push(MembershipRoutes.offerFor('debug')),
              child: const Text('01 Offer'),
            ),
            OutlinedButton(
              onPressed: () => context.push(MembershipRoutes.reserved),
              child: const Text('02 Reserved'),
            ),
            OutlinedButton(
              onPressed: () =>
                  context.push(MembershipRoutes.plansFor(proMax: false)),
              child: const Text('03A Pro'),
            ),
            OutlinedButton(
              onPressed: () => context.push(MembershipRoutes.plansFor()),
              child: const Text('03B Pro Max'),
            ),
            OutlinedButton(
              onPressed: () => context.push('/debug/membership-cards'),
              child: const Text('04 / 05 / 07 Settings cards'),
            ),
            OutlinedButton(
              onPressed: () => context.push(MembershipRoutes.buy),
              child: const Text('06 Special Offer buy'),
            ),
          ],
        ),
      ],
    );
  }
}
