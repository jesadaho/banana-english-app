import 'package:banana_english/core/services/feature_flags_remote_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('sales hero defaults to the design card and only idle rolls back', () {
    expect(FeatureFlags.defaults.membershipSalesHero, 'card');
    expect(FeatureFlags.membershipSalesUsesCard(null), isTrue);
    expect(FeatureFlags.membershipSalesUsesCard(''), isTrue);
    expect(FeatureFlags.membershipSalesUsesCard('card'), isTrue);
    expect(FeatureFlags.membershipSalesUsesCard('CARD'), isTrue);
    expect(FeatureFlags.membershipSalesUsesCard('idle'), isFalse);
    expect(FeatureFlags.membershipSalesUsesCard(' Idle '), isFalse);
  });
}
