/// Web serves the studio files from Flutter assets, so there is no loopback server.
class UiV2FilmServer {
  UiV2FilmServer._();

  static Future<int> port() async => 0;

  static Future<String> rootPath() async => '';

  static Future<void> writeCastParams({
    required String level,
    required int turn,
  }) async {}
}
