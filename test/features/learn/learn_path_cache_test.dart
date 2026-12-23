import 'dart:convert';
import 'dart:typed_data';

import 'package:banana_english/features/learn/data/foundation_path_providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Server implements HttpClientAdapter {
  int calls = 0;
  bool down = false;

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    calls++;
    if (down) throw const FormatException('offline');
    return ResponseBody.fromString(
      jsonEncode({'pathId': 'adventure_a2', 'chapters': <Object>[]}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('off production the path is fetched again, and kept for offline',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final server = _Server();
    final dio = Dio(BaseOptions(baseUrl: 'http://test'))
      ..httpClientAdapter = server;
    ApiLearnPathRepository repo({required bool alwaysFetch}) =>
        ApiLearnPathRepository(dio, prefs,
            source: LearnPathSource.adventureA2, alwaysFetch: alwaysFetch);
    final dayKey = LearnPathSource.adventureA2.fetchedDayKey;

    await repo(alwaysFetch: false).getFoundationV2();
    // A build with other stories has another marker, so it asks the server.
    expect(prefs.getString(dayKey), contains('club_box'));

    await repo(alwaysFetch: true).getFoundationV2();
    await repo(alwaysFetch: true).getFoundationV2();
    expect(server.calls, 3);
    expect(prefs.getString(dayKey), isNull);

    server.down = true;
    expect((await repo(alwaysFetch: true).getFoundationV2()).chapters, isEmpty);
  });

  test('coming back to the map reuses the path until a node is finished',
      () async {
    SharedPreferences.setMockInitialValues({});
    final server = _Server();
    final repo = ApiLearnPathRepository(
      Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = server,
      await SharedPreferences.getInstance(),
      source: LearnPathSource.adventureA2,
      alwaysFetch: true,
    );
    await repo.getFoundationV2();
    await repo.getFoundationV2();
    expect(server.calls, 1);
    await repo.markCacheStale();
    await repo.getFoundationV2();
    expect(server.calls, 2);
  });
}
