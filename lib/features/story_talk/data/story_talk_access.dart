import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';

final storyTalkAccessProvider = Provider<StoryTalkAccessRepository>((ref) {
  return StoryTalkAccessRepository(
    ref.watch(useMockProvider) ? null : ref.watch(dioProvider),
  );
});

class StoryTalkAccessRepository {
  const StoryTalkAccessRepository(this._dio);

  final Dio? _dio;

  Future<int> bananaCost(String storyId) async {
    final dio = _dio;
    if (dio == null) return 0;
    final response = await dio.get<Map<String, dynamic>>(
      '/mini-games/story-talk/$storyId/access',
    );
    return _readCost(response.data);
  }

  Future<int> start(String storyId, {required int maxBananaCost}) async {
    final dio = _dio;
    if (dio == null) return 0;
    final response = await dio.post<Map<String, dynamic>>(
      '/mini-games/story-talk/$storyId/start',
      data: {'maxBananaCost': maxBananaCost},
    );
    return _readCost(response.data);
  }

  int _readCost(Map<String, dynamic>? data) {
    final cost = data?['bananaCost'];
    if (cost is int && (cost == 0 || cost == 1)) return cost;
    throw const FormatException('Invalid Story Talk banana cost');
  }
}
