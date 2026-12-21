import 'package:banana_english/core/config/content_locale.dart';
import 'package:banana_english/features/membership/presentation/purchase_sign_in_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('purchase sign-in shows Apple, Google, and a clear skip', (
    tester,
  ) async {
    var skipped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: PurchaseSignInBody(
          locale: ContentLocale.th,
          showApple: true,
          available: true,
          busyApple: false,
          busyGoogle: false,
          onApple: () {},
          onGoogle: () {},
          onSkip: () => skipped = true,
          onClose: () {},
        ),
      ),
    );

    expect(find.text('เก็บสิทธิ์ไว้กับบัญชี'), findsOneWidget);
    expect(find.text('Continue with Apple'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('ข้าม ซื้อต่อเลย'), findsOneWidget);

    await tester.tap(find.text('ข้าม ซื้อต่อเลย'));
    expect(skipped, isTrue);
  });

  testWidgets('purchase sign-in uses English skip copy', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PurchaseSignInBody(
          locale: ContentLocale.en,
          showApple: false,
          available: true,
          busyApple: false,
          busyGoogle: false,
          onApple: () {},
          onGoogle: () {},
          onSkip: () {},
          onClose: () {},
        ),
      ),
    );

    expect(find.text('Save this purchase'), findsOneWidget);
    expect(find.text('Skip and buy'), findsOneWidget);
    expect(find.text('Continue with Apple'), findsNothing);
    expect(find.text('Continue with Google'), findsOneWidget);
  });
}
