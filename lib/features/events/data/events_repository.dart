import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../domain/entities/entities.dart';
import '../domain/event_models.dart';

class EventsRepository {
  EventsRepository(this._dio);

  final Dio _dio;

  Future<List<ActiveEvent>> fetchActive() async {
    final response = await _dio.get<Map<String, dynamic>>('/events/active');
    final raw = response.data?['events'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((row) => ActiveEvent.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  Future<EventLeaderboard> fetchLeaderboard(String eventId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/events/${Uri.encodeComponent(eventId)}/leaderboard',
    );
    return EventLeaderboard.fromJson(response.data ?? const {});
  }

  Future<List<EventUnseenReward>> fetchUnseenRewards() async {
    final response =
        await _dio.get<Map<String, dynamic>>('/events/rewards/unseen');
    final raw = response.data?['grants'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map(
          (row) => EventUnseenReward.fromJson(Map<String, dynamic>.from(row)),
        )
        .toList(growable: false);
  }

  Future<void> markRewardSeen(String grantId) async {
    await _dio.post<void>(
      '/events/rewards/${Uri.encodeComponent(grantId)}/seen',
    );
  }
}

final eventsRepositoryProvider = Provider<EventsRepository>((ref) {
  return EventsRepository(ref.watch(dioProvider));
});

final activeEventsProvider =
    FutureProvider.autoDispose<List<ActiveEvent>>((ref) {
  return ref.watch(eventsRepositoryProvider).fetchActive();
});

final eventForGameProvider =
    Provider.autoDispose.family<ActiveEvent?, String>((ref, gameKey) {
  final events = ref.watch(activeEventsProvider).valueOrNull ?? const [];
  for (final event in events) {
    if (event.gameKey == gameKey) return event;
  }
  return null;
});

final eventLeaderboardProvider = FutureProvider.autoDispose
    .family<EventLeaderboard, String>((ref, eventId) {
  return ref.watch(eventsRepositoryProvider).fetchLeaderboard(eventId);
});

final eventAvatarsProvider = Provider<Map<String, EventAvatarInfo>>((ref) {
  final profile = ref.watch(userProfileProvider).valueOrNull;
  final map = <String, EventAvatarInfo>{};
  if (profile == null) return map;
  for (final avatar in profile.eventAvatars) {
    map[avatar.id] = avatar;
  }
  return map;
});
