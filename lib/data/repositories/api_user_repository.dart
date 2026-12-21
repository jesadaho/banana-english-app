import 'package:dio/dio.dart';

import '../../domain/entities/entities.dart';
import '../../domain/repositories/repositories.dart';
import '../../features/bug_report/domain/bug_ticket.dart';

class ApiUserRepository implements UserRepository {
  ApiUserRepository(this._dio);

  final Dio _dio;

  @override
  Future<UserProfile> syncProfile({
    String? displayName,
    String? timezone,
    String? fcmToken,
    String? platform,
    String? lessonTeachingLanguage,
    String? contentLocale,
    String? reminderSlot,
    String? placementEntryPathId,
    String? placementEntryNodeId,
  }) async {
    await _dio.put<Map<String, dynamic>>(
      '/users/me',
      data: {
        if (displayName != null) 'displayName': displayName,
        if (timezone != null) 'timezone': timezone,
        if (fcmToken != null) 'fcmToken': fcmToken,
        if (platform != null) 'platform': platform,
        if (lessonTeachingLanguage != null)
          'lessonTeachingLanguage': lessonTeachingLanguage,
        if (contentLocale != null) 'contentLocale': contentLocale,
        if (reminderSlot != null) 'reminderSlot': reminderSlot,
        if (placementEntryPathId != null)
          'placementEntryPathId': placementEntryPathId,
        if (placementEntryNodeId != null)
          'placementEntryNodeId': placementEntryNodeId,
      },
    );

    final response = await _dio.get<Map<String, dynamic>>('/users/me');
    return UserProfile.fromJson(response.data!);
  }

  @override
  Future<UserProfile> claimRewardedAd() async {
    final response = await _dio.post<Map<String, dynamic>>('/users/me/rewarded-ad');
    return UserProfile.fromJson(response.data!);
  }

  @override
  Future<UserProfile> completeOnboarding({String? displayName}) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/users/me/complete-onboarding',
      data: {
        if (displayName != null) 'displayName': displayName,
      },
    );
    return UserProfile.fromJson(response.data!);
  }

  @override
  Future<UserProfile> saveEnglishLevelSurvey(String level) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/users/me/english-level-survey',
      data: {'level': level},
    );
    return UserProfile.fromJson(response.data!);
  }

  @override
  Future<UserProfile> saveAcquisitionSourceSurvey(
    String source, {
    String? detail,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/users/me/acquisition-source-survey',
      data: {
        'source': source,
        if (detail != null && detail.isNotEmpty) 'detail': detail,
      },
    );
    return UserProfile.fromJson(response.data!);
  }

  @override
  Future<UserProfile> saveAboutYouSurvey({
    required String gender,
    required String ageRange,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/users/me/about-you-survey',
      data: {'gender': gender, 'ageRange': ageRange},
    );
    return UserProfile.fromJson(response.data!);
  }

  @override
  Future<UserProfile> refillBananasDebug() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/users/me/debug/refill-bananas',
    );
    return UserProfile.fromJson(response.data!);
  }

  @override
  Future<DebugRefillBananasResult> refillBananasDebugByDisplayName(
    String displayName,
  ) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/users/debug/refill-bananas-by-name',
      data: {'displayName': displayName.trim()},
    );
    return DebugRefillBananasResult.fromJson(response.data!);
  }

  @override
  Future<UserProfile> resetStreakDebug() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/users/me/debug/reset-streak',
    );
    return UserProfile.fromJson(response.data!);
  }

  @override
  Future<UserProfile> resetProgressDebug() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/users/me/debug/reset-progress',
    );
    return UserProfile.fromJson(response.data!);
  }

  @override
  Future<UserProfile> resetDailySpeakDebug() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/users/me/debug/reset-daily-speak',
    );
    return UserProfile.fromJson(response.data!);
  }

  @override
  Future<UserProfile> resetPlacementRetestDebug() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/users/me/debug/reset-placement-retest',
    );
    return UserProfile.fromJson(response.data!);
  }

  @override
  Future<void> recordSpokenTurn() async {
    await _dio.post<void>('/users/me/spoken');
  }

  @override
  Future<UserProfile> unlockAvatar(
    String avatarId, {
    int perfectMinigameStars = 0,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/users/me/avatars/unlock',
      data: {
        'avatarId': avatarId,
        'perfectMinigameStars': perfectMinigameStars,
      },
    );
    return UserProfile.fromJson(response.data!);
  }

  @override
  Future<UserProfile> purchaseGemShopSku(String sku) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/users/me/gem-shop/purchase',
      data: {'sku': sku},
    );
    return UserProfile.fromJson(response.data!);
  }

  @override
  Future<UserProfile> setAppIcon(String iconId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/users/me/app-icon',
      data: {'iconId': iconId},
    );
    return UserProfile.fromJson(response.data!);
  }

  @override
  Future<Set<String>> getPerfectStars() async {
    final response =
        await _dio.get<Map<String, dynamic>>('/users/me/perfect-stars');
    return _perfectStarKeys(response.data);
  }

  @override
  Future<Set<String>> addPerfectStars(Iterable<String> keys) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/users/me/perfect-stars',
      data: {'keys': keys.toList(growable: false)},
    );
    return _perfectStarKeys(response.data);
  }

  @override
  Future<int?> getPlacementBetterThanPercent() async {
    final response =
        await _dio.get<Map<String, dynamic>>('/users/me/placement-rank');
    final rank = response.data?['rank'] as Map<String, dynamic>?;
    return (rank?['betterThanPercent'] as num?)?.toInt();
  }

  static Set<String> _perfectStarKeys(Map<String, dynamic>? data) {
    final raw = data?['keys'] as List<dynamic>? ?? const [];
    return raw.map((e) => e.toString()).toSet();
  }

  @override
  Future<UserProfile> selectAvatar(String avatarId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/users/me/avatars/select',
      data: {'avatarId': avatarId},
    );
    return UserProfile.fromJson(response.data!);
  }

  @override
  Future<UserAuthStatus> getAuthStatus() async {
    final response = await _dio.get<Map<String, dynamic>>('/users/me/auth');
    return UserAuthStatus.fromJson(response.data!);
  }

  @override
  Future<UserProfile> linkAuth() async {
    final response =
        await _dio.post<Map<String, dynamic>>('/users/me/link-auth');
    return UserProfile.fromJson(response.data!);
  }

  @override
  Future<UserProfile> linkProvider() async {
    final response =
        await _dio.post<Map<String, dynamic>>('/users/me/link-provider');
    return UserProfile.fromJson(response.data!);
  }

  @override
  Future<void> deleteAccount() async {
    await _dio.delete<void>('/users/me');
  }

  @override
  Future<BugTicket> submitBugReport({
    required String message,
    String? screenshotPath,
    String? appVersion,
    String? buildNumber,
    String? platform,
    String? locale,
    String? route,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/bug-reports',
      data: {
        'message': message,
        if (screenshotPath != null && screenshotPath.isNotEmpty)
          'screenshotPath': screenshotPath,
        if (appVersion != null && appVersion.isNotEmpty)
          'appVersion': appVersion,
        if (buildNumber != null && buildNumber.isNotEmpty)
          'buildNumber': buildNumber,
        if (platform != null && platform.isNotEmpty) 'platform': platform,
        if (locale != null && locale.isNotEmpty) 'locale': locale,
        if (route != null && route.isNotEmpty) 'route': route,
      },
    );
    return BugTicket.fromJson(response.data ?? const {});
  }

  @override
  Future<List<BugTicketThread>> listMyBugTickets() async {
    final response = await _dio.get<Map<String, dynamic>>('/bug-reports/mine');
    final raw = response.data?['tickets'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(BugTicketThread.fromJson)
        .toList(growable: false);
  }

  @override
  Future<BugTicketThread> getBugTicket(String id) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/bug-reports/${Uri.encodeComponent(id)}',
    );
    return BugTicketThread.fromJson(response.data ?? const {});
  }

  @override
  Future<BugTicketThread> replyBugTicket(String id, String body) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/bug-reports/${Uri.encodeComponent(id)}/messages',
      data: {'body': body},
    );
    return BugTicketThread.fromJson(response.data ?? const {});
  }
}
