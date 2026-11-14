import 'package:banana_english/features/referral/domain/referral_attribution.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normalizeReferralCode accepts full, bare and clipboard forms', () {
    expect(normalizeReferralCode('BANANA-K7Q2'), 'BANANA-K7Q2');
    expect(normalizeReferralCode(' banana-k7q2 '), 'BANANA-K7Q2');
    expect(normalizeReferralCode('k7q2'), 'BANANA-K7Q2');
    expect(normalizeReferralCode('BANANA-REF:BANANA-K7Q2'), 'BANANA-K7Q2');
    expect(normalizeReferralCode('hello world!'), isNull);
    expect(normalizeReferralCode(''), isNull);
  });

  test('referralCodeFromUri reads /invite/CODE', () {
    expect(
      referralCodeFromUri(
        Uri.parse('https://bananaenglish.app/invite/BANANA-K7Q2'),
      ),
      'BANANA-K7Q2',
    );
    expect(referralCodeFromUri(Uri.parse('https://bananaenglish.app/')), isNull);
    expect(
      referralCodeFromUri(
        Uri.parse('bananaenglish://app/invite/BANANA-K7Q2'),
      ),
      'BANANA-K7Q2',
    );
  });

  test('referralCodeFromInstallReferrer parses ref=', () {
    expect(
      referralCodeFromInstallReferrer('ref=BANANA-K7Q2&utm_source=invite'),
      'BANANA-K7Q2',
    );
    expect(
      referralCodeFromInstallReferrer(
        'utm_source=google-play&utm_medium=organic',
      ),
      isNull,
    );
    expect(referralCodeFromInstallReferrer(null), isNull);
  });
}
