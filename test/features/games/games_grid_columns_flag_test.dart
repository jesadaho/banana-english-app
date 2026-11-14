import 'package:banana_english/core/services/feature_flags_remote_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('games_grid_columns accepts 2 or 3, anything else is 3', () {
    expect(FeatureFlags.parseGamesGridColumns(2), 2);
    expect(FeatureFlags.parseGamesGridColumns(3), 3);
    expect(FeatureFlags.parseGamesGridColumns(0), 3);
    expect(FeatureFlags.parseGamesGridColumns(4), 3);
    expect(FeatureFlags.defaults.gamesGridColumns, 3);
  });
}
