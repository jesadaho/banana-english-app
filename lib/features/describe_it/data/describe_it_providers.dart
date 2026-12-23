import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../domain/entities/entities.dart';
import '../../../features/ui_v2/presentation/ui_v2_game_celebration.dart';
import '../domain/describe_it_item.dart';
import '../domain/describe_it_topics.dart';
import 'describe_it_repository.dart';

class ApiDescribeItRepository implements DescribeItRepository {
  ApiDescribeItRepository(this._dio);

  final Dio _dio;

  @override
  Future<List<DescribeItTopic>> fetchPools() async {
    final response = await _dio.get<Map<String, dynamic>>('/describe-it/pools');
    final raw = response.data?['pools'] as List<dynamic>? ?? const [];
    return raw
        .map((e) => DescribeItTopic.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
  }

  @override
  Future<List<DescribeItItem>> fetchDeal(String poolId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/describe-it/pools/$poolId/deal',
    );
    final raw = response.data?['items'] as List<dynamic>? ?? const [];
    return raw
        .map((e) => DescribeItItem.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
  }

  @override
  Future<void> startPool(String poolId, {bool fromHub = false}) async {
    await _dio.post<void>(
      '/describe-it/pools/$poolId/start',
      queryParameters: fromHub ? const {'from': 'hub'} : null,
    );
  }

  @override
  Future<MiniGameRewardResult?> completePool(
    String poolId, {
    int? correctCount,
    int? totalCount,
    int? hintsUsed,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/describe-it/pools/$poolId/complete',
      data: {
        if (correctCount != null) 'correctCount': correctCount,
        if (totalCount != null) 'totalCount': totalCount,
        if (hintsUsed != null) 'hintsUsed': hintsUsed,
      },
    );
    return miniGameRewardFromJson(response.data);
  }
}

final describeItRepositoryProvider = Provider<DescribeItRepository>((ref) {
  return ApiDescribeItRepository(ref.watch(dioProvider));
});

final describeItPoolsProvider =
    FutureProvider.autoDispose<List<DescribeItTopic>>((ref) async {
  try {
    return await ref.watch(describeItRepositoryProvider).fetchPools();
  } catch (_) {
    return DescribeItTopics.all;
  }
});
