import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../domain/clip_access.dart';
import '../domain/clip_models.dart';

export '../domain/clip_access.dart';

class ClipsRepository {
  ClipsRepository(this._dio);

  final Dio _dio;

  Future<ClipsHome> home() async {
    final res = await _dio.get<Map<String, dynamic>>('/clips');
    return ClipsHome.fromJson(res.data ?? const {});
  }

  Future<ClipDetail> detail(String clipId) async {
    final res = await _dio.get<Map<String, dynamic>>('/clips/$clipId');
    return ClipDetail.fromJson(res.data ?? const {});
  }

  /// Practice-lock tokens per clip (set by ClipAccessGate while the clip
  /// page is open); sent with word-meaning requests.
  final Map<String, String> unlockTokens = {};

  /// Practice lock: `spend: false` = check (free / Pro Max / lock off unlock
  /// right away), `spend: true` = pay the banana cost.
  Future<ClipAccess> unlock(
    String clipId, {
    bool spend = false,
    String? token,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/clips/$clipId/unlock',
      data: {'spend': spend, if (token != null) 'token': token},
    );
    return ClipAccess.fromJson(res.data ?? const {});
  }

  /// Tap a word → Thai meaning in that line (made once, cached on the server).
  Future<ClipWordGloss> wordGloss(String clipId, int idx, int wordIdx) async {
    final token = unlockTokens[clipId];
    final res = await _dio.get<Map<String, dynamic>>(
      '/clips/$clipId/sentences/$idx/words/$wordIdx',
      queryParameters: {if (token != null) 'unlock': token},
    );
    return ClipWordGloss.fromJson(res.data ?? const {});
  }

  /// A mode opened on the clip page (admin session counts). Best effort.
  Future<void> logSession(String clipId, ClipMode mode) async {
    try {
      await _dio.post<void>('/clips/$clipId/session', data: {'mode': mode.name});
    } catch (_) {}
  }

  /// That mode was played to the end (admin "played to the end"). Best effort.
  Future<void> completeSession(String clipId, ClipMode mode) async {
    try {
      await _dio.post<void>(
        '/clips/$clipId/session/complete',
        data: {'mode': mode.name},
      );
    } catch (_) {}
  }

  /// One sentence done. Best effort: progress must never block practice.
  Future<void> saveProgress(
    String clipId, {
    required ClipMode mode,
    required int idx,
    bool? correct,
    int? score,
    bool completed = false,
  }) async {
    try {
      await _dio.post<void>('/clips/$clipId/progress', data: {
        'mode': mode.name,
        'idx': idx,
        if (correct != null) 'correct': correct,
        if (score != null) 'score': score,
        if (completed) 'completed': true,
      });
    } catch (_) {}
  }
}

final clipsRepositoryProvider = Provider<ClipsRepository>((ref) {
  return ClipsRepository(ref.watch(dioProvider));
});

final clipsHomeProvider = FutureProvider<ClipsHome>((ref) {
  return ref.watch(clipsRepositoryProvider).home();
});

final clipDetailProvider =
    FutureProvider.autoDispose.family<ClipDetail, String>((ref, id) {
  return ref.watch(clipsRepositoryProvider).detail(id);
});

/// Session memo so re-tapping a word doesn't refetch.
final clipWordGlossProvider = FutureProvider.autoDispose
    .family<ClipWordGloss, ({String clipId, int idx, int wordIdx})>((ref, k) {
  ref.keepAlive();
  return ref.watch(clipsRepositoryProvider).wordGloss(k.clipId, k.idx, k.wordIdx);
});
