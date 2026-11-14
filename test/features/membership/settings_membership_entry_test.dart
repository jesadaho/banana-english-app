import 'package:banana_english/features/membership/domain/presale_config.dart';
import 'package:banana_english/features/membership/presentation/widgets/settings_membership_entry.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.now();
  final config = PresaleConfig.parse(
    '{"offerEnabled":true,"earlySaleEnabled":true,'
    '"saleOpensAt":"${now.subtract(const Duration(days: 1)).toUtc().toIso8601String()}",'
    '"saleClosesAt":"${now.add(const Duration(days: 6)).toUtc().toIso8601String()}",'
    '"priceThb":780,"showCountdown":true}',
  );

  Future<void> pump(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(350, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: child,
        ),
      ),
    ));
  }

  testWidgets('cards render at phone width', (tester) async {
    await pump(tester, EarlyBirdReservationCard(config: config));
    expect(find.text('สิทธิ์ที่จองไว้'), findsOneWidget);
    await pump(tester, EarlyBirdReserveEntry(config: config));
    expect(find.text('จองสิทธิ์ฟรี'), findsOneWidget);
    await pump(tester, EarlyBirdLaunchBanner(config: config, reserved: true));
    expect(find.text('เวลาใช้สิทธิ์ที่เหลือ'), findsOneWidget);
    await pump(tester, const MembershipUpgradeMenuButton());
    expect(find.text('อัปเกรดเป็น Pro Max'), findsOneWidget);
  });

  test('formatters', () {
    expect(
      formatThaiDateTime(DateTime.parse('2026-11-01T10:00:00+07:00')),
      '1 พ.ย. 2569 เวลา 10:00 น.',
    );
    expect(
      formatPresaleCountdown(const Duration(days: 2, hours: 3, seconds: 5)),
      '2 วัน 03:00:05',
    );
  });
}
