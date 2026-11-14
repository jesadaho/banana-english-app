import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../membership_providers.dart';
import 'membership_theme.dart';

/// Screen 02 — reservation confirmed.
class EarlyBirdReservedScreen extends ConsumerWidget {
  const EarlyBirdReservedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final price = ref.watch(presaleConfigProvider).priceThb;
    const palette = MembershipPalette.proMax;
    void done() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/train');
      }
    }

    return Scaffold(
      backgroundColor: MembershipColors.background,
      body: DecoratedBox(
        decoration: membershipBackground(palette),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 36),
                const Spacer(),
                Container(
                  height: 155,
                  margin: const EdgeInsets.fromLTRB(0, 8, 0, 13),
                  decoration: BoxDecoration(
                    gradient: RadialGradient(colors: [
                      palette.glow.withValues(alpha: 0.15),
                      palette.glow.withValues(alpha: 0),
                    ], stops: const [
                      0,
                      0.66
                    ]),
                  ),
                  child: Image.asset(
                    'assets/images/membership/reserved_hero.webp',
                    fit: BoxFit.contain,
                    semanticLabel: 'จองสิทธิ์สำเร็จ',
                  ),
                ),
                Center(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [
                        Color(0x18FFB84D),
                        Color(0x12FFF09B),
                      ]),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0x42FFDC63)),
                    ),
                    child: Text('✓ EARLY BIRD RESERVED',
                        style: membershipText(10,
                            weight: FontWeight.w700,
                            color: const Color(0xFFFFE28B))),
                  ),
                ),
                const SizedBox(height: 12),
                Text('จองสิทธิ์สำเร็จแล้ว!',
                    textAlign: TextAlign.center,
                    style: membershipText(27,
                        weight: FontWeight.w700,
                        height: 1.35,
                        letterSpacing: -0.5)),
                const SizedBox(height: 10),
                Text(
                  'เราบันทึกสิทธิ์ Pro Max ราคา ฿$price/ปี\nไว้ให้คุณเรียบร้อยแล้ว',
                  textAlign: TextAlign.center,
                  style: membershipText(12,
                      color: MembershipColors.muted, height: 1.65),
                ),
                const Spacer(),
                MembershipPrimaryButton(label: 'ตกลง', onPressed: done),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
