/// Speak Card routes (Games tab).
abstract final class SpeakCardRoutes {
  static const hub = '/games/speak-card';
  static String classic(String packId) => '/games/speak-card/play/$packId';
  static const endless = '/games/speak-card/endless';
  static const result = '/games/speak-card/result';

  /// Learning-path chapter review (Word Cards node).
  static String review(String poolId) => '/learn/word-cards/$poolId';

  /// SharedPreferences key for the Endless best score.
  static const endlessBestKey = 'speak_card_endless_best';

  /// SharedPreferences key for a pack's best classic round, e.g. `6/7`.
  static String packBestKey(String packId) => 'speak_card_best_$packId';
}
