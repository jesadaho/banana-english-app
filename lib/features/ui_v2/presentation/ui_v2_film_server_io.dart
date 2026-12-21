import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// Serves the studio celebration films from a loopback port so the original
/// canvas modules can load with the same relative paths as the website.
class UiV2FilmServer {
  UiV2FilmServer._();

  static const _stamp = 'studio-teacher-pose-4';
  static Future<int>? _starting;
  static HttpServer? _server;
  static Directory? _root;

  static Future<int> port() => _starting ??= _start();

  static Future<String> rootPath() async {
    await port();
    return _root!.path;
  }

  static Future<void> writeCastParams({
    required String level,
    required int turn,
  }) async {
    final root = await rootPath();
    await File('$root/studio/celebrate-cast/cast-params.js').writeAsString(
      "window.UI_V2_LEVEL='$level';window.UI_V2_TURN=$turn;",
      flush: true,
    );
  }

  static Future<int> _start() async {
    final support = await getApplicationSupportDirectory();
    final root = Directory('${support.path}/ui_v2_web');
    final stamp = File('${root.path}/.stamp');
    if (!stamp.existsSync() || stamp.readAsStringSync() != _stamp) {
      if (root.existsSync()) root.deleteSync(recursive: true);
      root.createSync(recursive: true);
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      for (final key in manifest.listAssets()) {
        if (!key.startsWith('assets/ui_v2_web/')) continue;
        final relative = key.substring('assets/ui_v2_web/'.length);
        final out = File('${root.path}/$relative');
        out.parent.createSync(recursive: true);
        final data = await rootBundle.load(key);
        await out.writeAsBytes(data.buffer.asUint8List(), flush: true);
      }
      await stamp.writeAsString(_stamp, flush: true);
    }
    _root = root;
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server = server;
    server.listen(_serve);
    return _server!.port;
  }

  static Future<void> _serve(HttpRequest request) async {
    final root = _root;
    if (root == null) {
      request.response.statusCode = HttpStatus.serviceUnavailable;
      await request.response.close();
      return;
    }
    final relative = Uri.decodeComponent(request.uri.path);
    if (relative.contains('..')) {
      request.response.statusCode = HttpStatus.forbidden;
      await request.response.close();
      return;
    }
    final file = File('${root.path}$relative');
    if (!file.existsSync()) {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
      return;
    }
    request.response.headers.contentType = _typeFor(file.path);
    request.response.headers.set('Cache-Control', 'no-store');
    await request.response.addStream(file.openRead());
    await request.response.close();
  }

  static ContentType _typeFor(String path) {
    if (path.endsWith('.html')) return ContentType.html;
    if (path.endsWith('.js')) {
      return ContentType('text', 'javascript', charset: 'utf-8');
    }
    if (path.endsWith('.css')) {
      return ContentType('text', 'css', charset: 'utf-8');
    }
    if (path.endsWith('.json')) return ContentType.json;
    if (path.endsWith('.wav')) return ContentType('audio', 'wav');
    if (path.endsWith('.ttf')) return ContentType('font', 'ttf');
    if (path.endsWith('.png')) return ContentType('image', 'png');
    if (path.endsWith('.webp')) return ContentType('image', 'webp');
    if (path.endsWith('.mp3')) return ContentType('audio', 'mpeg');
    return ContentType.binary;
  }
}
