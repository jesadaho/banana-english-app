import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../say_it_in_english/domain/say_it_item.dart';

class SkipQuizStartResult {
  const SkipQuizStartResult({
    required this.attemptId,
    required this.items,
    required this.totalCount,
    required this.bananaCost,
  });

  final String attemptId;
  final List<SayItItem> items;
  final int totalCount;
  final int bananaCost;

  factory SkipQuizStartResult.fromJson(Map<String, dynamic> json) {
    final raw = json['items'] as List<dynamic>? ?? const [];
    return SkipQuizStartResult(
      attemptId: json['attemptId'] as String,
      items: raw
          .whereType<Map<String, dynamic>>()
          .map(SayItItem.fromJson)
          .toList(growable: false),
      totalCount: json['totalCount'] as int? ?? raw.length,
      bananaCost: json['bananaCost'] as int? ?? 1,
    );
  }
}

class SkipQuizCompleteResult {
  const SkipQuizCompleteResult({
    required this.passed,
    required this.correctCount,
    required this.totalCount,
    this.skippedChapterId,
    this.skippedChapterIds = const [],
    this.skippedNodeIds = const [],
  });

  final bool passed;
  final int correctCount;
  final int totalCount;
  final String? skippedChapterId;
  final List<String> skippedChapterIds;
  final List<String> skippedNodeIds;

  factory SkipQuizCompleteResult.fromJson(Map<String, dynamic> json) {
    return SkipQuizCompleteResult(
      passed: json['passed'] as bool? ?? false,
      correctCount: json['correctCount'] as int? ?? 0,
      totalCount: json['totalCount'] as int? ?? 0,
      skippedChapterId: json['skippedChapterId'] as String?,
      skippedChapterIds:
          (json['skippedChapterIds'] as List<dynamic>? ?? const [])
              .map((e) => e.toString())
              .toList(growable: false),
      skippedNodeIds: (json['skippedNodeIds'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(growable: false),
    );
  }
}

class SkipQuizSessionArgs {
  const SkipQuizSessionArgs({
    required this.chapterId,
    required this.attemptId,
    required this.items,
  });

  final String chapterId;
  final String attemptId;
  final List<SayItItem> items;
}

class SkipQuizResultArgs {
  const SkipQuizResultArgs({
    required this.chapterId,
    required this.attemptId,
    required this.correctCount,
    required this.totalCount,
    this.complete,
  });

  final String chapterId;
  final String attemptId;
  final int correctCount;
  final int totalCount;
  final SkipQuizCompleteResult? complete;
}

abstract class SkipQuizRepository {
  Future<SkipQuizStartResult> start({
    required String chapterId,
    required String idempotencyKey,
  });

  Future<SkipQuizCompleteResult> complete({
    required String chapterId,
    required String attemptId,
    required int correctCount,
  });
}

class ApiSkipQuizRepository implements SkipQuizRepository {
  ApiSkipQuizRepository(this._dio);

  final Dio _dio;

  @override
  Future<SkipQuizStartResult> start({
    required String chapterId,
    required String idempotencyKey,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/learn-path/${_courseSlugForChapter(chapterId)}/chapters/$chapterId/skip-quiz/start',
      data: {'idempotencyKey': idempotencyKey},
    );
    final data = response.data;
    if (data == null) throw StateError('Empty skip quiz start response');
    return SkipQuizStartResult.fromJson(data);
  }

  @override
  Future<SkipQuizCompleteResult> complete({
    required String chapterId,
    required String attemptId,
    required int correctCount,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/learn-path/${_courseSlugForChapter(chapterId)}/chapters/$chapterId/skip-quiz/complete',
      data: {
        'attemptId': attemptId,
        'correctCount': correctCount,
      },
    );
    final data = response.data;
    if (data == null) throw StateError('Empty skip quiz complete response');
    return SkipQuizCompleteResult.fromJson(data);
  }
}

final skipQuizRepositoryProvider = Provider<SkipQuizRepository>((ref) {
  return ApiSkipQuizRepository(ref.watch(dioProvider));
});

/// Adventure A2 chapters are `a2_cNN`; everything else is Foundation V7.
String _courseSlugForChapter(String chapterId) =>
    chapterId.startsWith('a2_') ? 'adventure-a2' : 'foundation-v7';
