import 'package:banana_english/core/services/app_icon_switcher.dart';
import 'package:banana_english/features/gem_shop/domain/gem_shop_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final classic = GemShopCatalog.appIconClassic.sku;
  final sensei = GemShopCatalog.appIconSenseiB.sku;
  final start = DateTime.parse('2026-12-15T00:00:00+07:00');
  final end = DateTime.parse('2026-12-27T00:00:00+07:00');

  test('Classic switches and restores at midnight Thailand time', () {
    expect(
      AppIconSwitcher.osIconNameForSku(
        classic,
        now: start.subtract(const Duration(milliseconds: 1)),
      ),
      isNull,
    );
    expect(AppIconSwitcher.osIconNameForSku(classic, now: start),
        AppIconSwitcher.christmas);
    expect(
      AppIconSwitcher.osIconNameForSku(
        null,
        now: end.subtract(const Duration(milliseconds: 1)),
      ),
      AppIconSwitcher.christmas,
    );
    expect(AppIconSwitcher.osIconNameForSku(classic, now: end), isNull);
  });

  test('Sensei B remains selected through the holiday campaign', () {
    for (final when in [start, start.add(const Duration(days: 5)), end]) {
      expect(AppIconSwitcher.osIconNameForSku(sensei, now: when),
          AppIconSwitcher.senseiB);
    }
  });

  test('the campaign does not repeat in another year', () {
    expect(
      AppIconSwitcher.osIconNameForSku(
        classic,
        now: DateTime.parse('2027-12-25T12:00:00+07:00'),
      ),
      isNull,
    );
  });
}
