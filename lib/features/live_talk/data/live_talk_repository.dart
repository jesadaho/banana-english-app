import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../domain/live_talk_room.dart';

class LiveTalkRepository {
  LiveTalkRepository(this._dio);

  final Dio _dio;

  Future<LiveTalkRoom> getRoom(String roomId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/live-talk/rooms/$roomId',
    );
    return LiveTalkRoom.fromJson(
      Map<String, dynamic>.from(response.data?['room'] as Map? ?? const {}),
    );
  }

  /// Room + my pending invite (trainee scout / co-host), if any, + whether
  /// my level lets me step up to speak myself (null = API didn't say).
  Future<(LiveTalkRoom, LiveTalkInvite?, bool?)> getRoomWithInvite(
    String roomId,
  ) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/live-talk/rooms/$roomId',
    );
    final room = LiveTalkRoom.fromJson(
      Map<String, dynamic>.from(response.data?['room'] as Map? ?? const {}),
    );
    return (
      room,
      LiveTalkInvite.fromJson(response.data?['myInvite']),
      response.data?['myCanSpeak'] as bool?,
    );
  }

  /// Room host names (on) or removes (off) a co-host.
  Future<LiveTalkRoom> setCohost({
    required String roomId,
    required String userId,
    required bool on,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/live-talk/rooms/$roomId/cohost',
      data: {'userId': userId, 'on': on},
    );
    return LiveTalkRoom.fromJson(
      Map<String, dynamic>.from(response.data?['room'] as Map? ?? const {}),
    );
  }

  /// Host / co-host calls someone up to speak (on) or back to listen (off).
  Future<LiveTalkRoom> setSpeaker({
    required String roomId,
    required String userId,
    required bool on,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/live-talk/rooms/$roomId/speaker',
      data: {'userId': userId, 'on': on},
    );
    return LiveTalkRoom.fromJson(
      Map<String, dynamic>.from(response.data?['room'] as Map? ?? const {}),
    );
  }

  /// Official Host invites someone in the room to become a Host Trainee.
  Future<void> scoutTrainee({
    required String roomId,
    required String userId,
  }) async {
    await _dio.post<void>(
      '/live-talk/rooms/$roomId/scout',
      data: {'userId': userId},
    );
  }

  /// Accept → a fresh token (as co-host) to reconnect with; decline → null.
  Future<LiveTalkJoinResult?> respondInvite({
    required String inviteId,
    required bool accept,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/live-talk/invites/$inviteId/respond',
      data: {'accept': accept},
    );
    final data = response.data ?? const {};
    if (data['accepted'] != true || data['room'] is! Map) return null;
    return LiveTalkJoinResult.fromJson(data);
  }

  Future<List<LiveTalkRoom>> listRooms() async {
    final response = await _dio.get<Map<String, dynamic>>('/live-talk/rooms');
    final raw = response.data?['rooms'] as List<dynamic>? ?? const [];
    return raw
        .whereType<Map>()
        .map((e) => LiveTalkRoom.fromJson(Map<String, dynamic>.from(e)))
        .toList(growable: false);
  }

  /// Short answers to the host's question (cached per room on the server).
  Future<List<LiveTalkAnswerIdea>> answerIdeas(
    String roomId, {
    required String question,
    List<String> context = const [],
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/live-talk/rooms/$roomId/answer-ideas',
      data: {'question': question, 'context': context},
    );
    final raw = response.data?['ideas'] as List<dynamic>? ?? const [];
    return raw
        .whereType<Map>()
        .map((e) => LiveTalkAnswerIdea.fromJson(Map<String, dynamic>.from(e)))
        .where((idea) => idea.sentenceEn.isNotEmpty)
        .toList(growable: false);
  }

  /// Booked sessions that haven't ended (soonest first).
  Future<List<LiveTalkScheduledSession>> upcomingSessions() async {
    final response =
        await _dio.get<Map<String, dynamic>>('/live-talk/sessions/upcoming');
    final raw = response.data?['sessions'] as List<dynamic>? ?? const [];
    return raw
        .whereType<Map>()
        .map((e) =>
            LiveTalkScheduledSession.tryParse(Map<String, dynamic>.from(e)))
        .whereType<LiveTalkScheduledSession>()
        .toList(growable: false);
  }

  /// "สนใจ" on / off for an upcoming session; returns the new numbers.
  Future<LiveTalkSessionInterest> setSessionInterest(
    String sessionId, {
    required bool on,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/live-talk/sessions/$sessionId/interest',
      data: {'on': on},
    );
    return LiveTalkSessionInterest.fromJson(response.data?['interest']);
  }

  Future<LiveTalkJoinResult> createRoom({
    required String title,
    String description = '',
    String minSpeakLevel = 'a1',
    int speakerCap = 8,
    DateTime? startsAt,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/live-talk/rooms',
      data: {
        'title': title,
        'description': description,
        'minSpeakLevel': minSpeakLevel,
        'speakerCap': speakerCap,
        if (startsAt != null) 'startsAt': startsAt.toUtc().toIso8601String(),
      },
    );
    final result = LiveTalkJoinResult.fromJson(response.data ?? const {});
    // The host never gets their own "room is live" banner.
    liveTalkOwnRoomIds.add(result.room.id);
    return result;
  }

  Future<LiveTalkRoom> startRoom(String roomId) async {
    final response = await _dio.post<Map<String, dynamic>>('/live-talk/rooms/$roomId/start');
    return LiveTalkRoom.fromJson(
      Map<String, dynamic>.from(response.data?['room'] as Map? ?? const {}),
    );
  }

  Future<LiveTalkJoinResult> joinRoom({
    required String roomId,
    required String role,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/live-talk/rooms/$roomId/join',
      data: {
        'role': role,
        // Older servers ignore this. Older apps never send it, so they
        // keep joining Official rooms the way they do today.
        if (role == 'speaker') 'speakPro': true,
      },
    );
    return LiveTalkJoinResult.fromJson(response.data ?? const {});
  }

  Future<LiveTalkJoinResult> changeRole({
    required String roomId,
    required String role,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/live-talk/rooms/$roomId/role',
      data: {
        'role': role,
        if (role == 'speaker') 'speakPro': true,
      },
    );
    return LiveTalkJoinResult.fromJson(response.data ?? const {});
  }

  Future<void> submitLeaveRating({
    required String roomId,
    required String rating,
    String? feedback,
    int? listenedSeconds,
  }) async {
    await _dio.post<void>(
      '/live-talk/rooms/$roomId/rating',
      data: {
        'rating': rating,
        if (feedback != null && feedback.isNotEmpty) 'feedback': feedback,
        if (listenedSeconds != null) 'listenedSeconds': listenedSeconds,
      },
    );
  }

  Future<void> leaveRoom(String roomId) async {
    await _dio.post<void>('/live-talk/rooms/$roomId/leave');
  }

  Future<void> endRoom(String roomId) async {
    await _dio.post<void>('/live-talk/rooms/$roomId/end');
  }

  Future<LiveTalkRoom> kickParticipant({
    required String roomId,
    required String userId,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/live-talk/rooms/$roomId/kick',
      data: {'userId': userId},
    );
    return LiveTalkRoom.fromJson(
      Map<String, dynamic>.from(response.data?['room'] as Map? ?? const {}),
    );
  }

  Future<LiveTalkRoom> muteParticipant({
    required String roomId,
    required String userId,
    required bool muted,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/live-talk/rooms/$roomId/mute',
      data: {'userId': userId, 'muted': muted},
    );
    return LiveTalkRoom.fromJson(
      Map<String, dynamic>.from(response.data?['room'] as Map? ?? const {}),
    );
  }
}

/// Rooms this device created this run (skip their in-app announcement).
final Set<String> liveTalkOwnRoomIds = <String>{};

final liveTalkRepositoryProvider = Provider<LiveTalkRepository>((ref) {
  return LiveTalkRepository(ref.watch(dioProvider));
});

final liveTalkRoomsProvider =
    FutureProvider<List<LiveTalkRoom>>((ref) {
  return ref.watch(liveTalkRepositoryProvider).listRooms();
});

/// Next booked sessions; empty on error (an old API without the endpoint).
final liveTalkUpcomingSessionsProvider =
    FutureProvider<List<LiveTalkScheduledSession>>((ref) async {
  try {
    return await ref.watch(liveTalkRepositoryProvider).upcomingSessions();
  } catch (_) {
    return const [];
  }
});

