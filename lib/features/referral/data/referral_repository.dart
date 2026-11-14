import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';

class ReferralFriend {
  const ReferralFriend({
    required this.id,
    required this.displayName,
    required this.avatarId,
    required this.status,
    required this.purchased,
    this.purchasedAt,
    this.rewardedAt,
  });

  factory ReferralFriend.fromJson(Map<String, dynamic> json) {
    return ReferralFriend(
      id: json['id'] as String? ?? '',
      displayName: json['displayName'] as String? ?? '',
      avatarId: json['avatarId'] as String?,
      status: json['status'] as String? ?? 'pending',
      purchased: json['purchased'] as bool? ?? false,
      purchasedAt: json['purchasedAt'] as String?,
      rewardedAt: json['rewardedAt'] as String?,
    );
  }

  final String id;
  final String displayName;
  final String? avatarId;

  /// `pending` | `rewarded` | `capped`
  final String status;
  final bool purchased;
  final String? purchasedAt;
  final String? rewardedAt;

  bool get isRewarded => status == 'rewarded';
  bool get isCapped => status == 'capped';
  bool get isWaitingPurchase => status == 'pending' && !purchased;
}

class ReferralUnseenReward {
  const ReferralUnseenReward({
    required this.referralId,
    required this.displayName,
    required this.avatarId,
    required this.proDays,
  });

  factory ReferralUnseenReward.fromJson(Map<String, dynamic> json) {
    return ReferralUnseenReward(
      referralId: json['referralId'] as String? ?? '',
      displayName: json['displayName'] as String? ?? '',
      avatarId: json['avatarId'] as String?,
      proDays: (json['proDays'] as num?)?.toInt() ?? 30,
    );
  }

  final String referralId;
  final String displayName;
  final String? avatarId;
  final int proDays;
}

class InviteCoupon {
  const InviteCoupon({
    required this.active,
    required this.percent,
    required this.offeringId,
    this.expiresAt,
    this.usedAt,
  });

  factory InviteCoupon.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const InviteCoupon(
        active: false,
        percent: 10,
        offeringId: 'invite_10',
      );
    }
    return InviteCoupon(
      active: json['active'] as bool? ?? false,
      percent: (json['percent'] as num?)?.toInt() ?? 10,
      offeringId: json['offeringId'] as String? ?? 'invite_10',
      expiresAt: json['expiresAt'] as String?,
      usedAt: json['usedAt'] as String?,
    );
  }

  final bool active;
  final int percent;
  final String offeringId;
  final String? expiresAt;
  final String? usedAt;
}

class ReferralOverview {
  const ReferralOverview({
    required this.code,
    required this.link,
    required this.referrerRewardDays,
    required this.inviteeCouponPercent,
    required this.offeringId,
    required this.referredByCode,
    required this.canClaim,
    required this.coupon,
    required this.friends,
    required this.unseenRewards,
  });

  factory ReferralOverview.fromJson(Map<String, dynamic> json) {
    List<Map<String, dynamic>> list(String key) =>
        (json[key] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .toList(growable: false);

    return ReferralOverview(
      code: json['code'] as String? ?? '',
      link: json['link'] as String? ?? '',
      referrerRewardDays: (json['referrerRewardDays'] as num?)?.toInt() ?? 30,
      inviteeCouponPercent:
          (json['inviteeCouponPercent'] as num?)?.toInt() ?? 10,
      offeringId: json['offeringId'] as String? ?? 'invite_10',
      referredByCode: json['referredByCode'] as String?,
      canClaim: json['canClaim'] as bool? ?? false,
      coupon: InviteCoupon.fromJson(
        json['coupon'] is Map<String, dynamic>
            ? json['coupon'] as Map<String, dynamic>
            : null,
      ),
      friends: list('friends').map(ReferralFriend.fromJson).toList(),
      unseenRewards:
          list('unseenRewards').map(ReferralUnseenReward.fromJson).toList(),
    );
  }

  final String code;
  final String link;
  final int referrerRewardDays;
  final int inviteeCouponPercent;
  final String offeringId;
  final String? referredByCode;
  final bool canClaim;
  final InviteCoupon coupon;
  final List<ReferralFriend> friends;
  final List<ReferralUnseenReward> unseenRewards;

  /// Legacy aliases used by a few call sites during the UI rewrite.
  int get referrerReward => referrerRewardDays;
  int get inviteeBonus => inviteeCouponPercent;
  int get requiredNodes => 0;
  int get monthEarned => 0;
  int get monthCap => 0;
}

class ReferralClaimResult {
  const ReferralClaimResult({
    required this.couponPercent,
    required this.couponExpiresAt,
    required this.offeringId,
  });

  final int couponPercent;
  final String? couponExpiresAt;
  final String offeringId;
}

/// API error codes from `POST /referrals/v2/claim`.
class ReferralClaimException implements Exception {
  const ReferralClaimException(this.code);

  /// `invalid_code` | `own_code` | `not_eligible` | `already_claimed` | `network`
  final String code;

  @override
  String toString() => 'ReferralClaimException($code)';
}

class ReferralRepository {
  ReferralRepository(this._dio);

  final Dio _dio;

  Future<ReferralOverview> fetchOverview() async {
    final response = await _dio.get<Map<String, dynamic>>('/referrals/v2/me');
    return ReferralOverview.fromJson(response.data ?? const {});
  }

  Future<ReferralClaimResult> claim({
    required String code,
    required String source,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/referrals/v2/claim',
        data: {'code': code, 'source': source},
      );
      final data = response.data ?? const {};
      return ReferralClaimResult(
        couponPercent: (data['couponPercent'] as num?)?.toInt() ?? 10,
        couponExpiresAt: data['couponExpiresAt'] as String?,
        offeringId: data['offeringId'] as String? ?? 'invite_10',
      );
    } on DioException catch (e) {
      throw ReferralClaimException(_claimErrorCode(e));
    }
  }

  Future<void> markRewardsSeen(List<String> referralIds) async {
    await _dio.post<void>(
      '/referrals/v2/rewards/seen',
      data: {'referralIds': referralIds},
    );
  }

  static String _claimErrorCode(DioException e) {
    final data = e.response?.data;
    if (data is Map) {
      final message = data['message'];
      if (message is String && message.isNotEmpty) return message;
      if (message is List && message.isNotEmpty) return '${message.first}';
    }
    return e.response == null ? 'network' : 'invalid_code';
  }
}

final referralRepositoryProvider = Provider<ReferralRepository>((ref) {
  return ReferralRepository(ref.watch(dioProvider));
});

final referralOverviewProvider =
    FutureProvider.autoDispose<ReferralOverview>((ref) {
  return ref.watch(referralRepositoryProvider).fetchOverview();
});

/// Debug Settings can force a coupon so Me / paywall badges preview without claim.
final inviteCouponDebugOverrideProvider =
    StateProvider<InviteCoupon?>((ref) => null);

/// Active invite coupon for paywall / Me badge.
final inviteCouponProvider = Provider<InviteCoupon>((ref) {
  final override = ref.watch(inviteCouponDebugOverrideProvider);
  if (override != null) return override;
  return ref.watch(referralOverviewProvider).valueOrNull?.coupon ??
      const InviteCoupon(
        active: false,
        percent: 10,
        offeringId: 'invite_10',
      );
});
