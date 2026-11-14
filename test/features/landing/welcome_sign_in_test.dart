import 'package:banana_english/core/config/content_locale.dart';
import 'package:banana_english/core/services/auth_service.dart';
import 'package:banana_english/features/landing/presentation/widgets/welcome_sign_in.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('welcome sign-in link matches the mock copy', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WelcomeSignInLink(onPressed: () => tapped = true),
        ),
      ),
    );

    expect(find.textContaining('มีบัญชีอยู่แล้ว?'), findsOneWidget);
    expect(find.textContaining('เข้าสู่ระบบ'), findsOneWidget);

    await tester.tap(find.byType(WelcomeSignInLink));
    expect(tapped, isTrue);
  });

  testWidgets('welcome sign-in link uses English copy', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WelcomeSignInLink(
            locale: ContentLocale.en,
            onPressed: () {},
          ),
        ),
      ),
    );

    expect(find.textContaining('Already have an account?'), findsOneWidget);
    expect(find.textContaining('Sign in'), findsOneWidget);
  });

  test('isUserCanceledSignIn matches Google cancel copy', () {
    expect(isUserCanceledSignIn(Exception('Sign-in canceled')), isTrue);
    expect(isUserCanceledSignIn(Exception('network failed')), isFalse);
  });
}
