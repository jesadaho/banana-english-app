import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/pro_pill.dart';
import '../../../domain/entities/entities.dart';
import '../../membership/presentation/membership_routes.dart';
import '../domain/live_talk_room.dart';

/// This process already learned the one Official speak try is gone.
/// The profile is the durable copy; this covers the reload gap.
final liveTalkSpeakTrialUsedLocalProvider = StateProvider<bool>((ref) => false);

bool watchOfficialSpeakTrialUsed(WidgetRef ref) {
  return ref.watch(liveTalkSpeakTrialUsedLocalProvider) ||
      (ref.watch(userProfileProvider).valueOrNull?.liveTalkOfficialSpeakTrialUsed ??
          false);
}

void noteOfficialSpeakTrialUsed(WidgetRef ref) {
  ref.read(liveTalkSpeakTrialUsedLocalProvider.notifier).state = true;
  ref.invalidate(userProfileProvider);
}

class OfficialSpeakGate {
  const OfficialSpeakGate({required this.show, required this.trialUsed});

  /// Free user in someone else's Official Host room.
  final bool show;
  final bool trialUsed;

  static const hidden = OfficialSpeakGate(show: false, trialUsed: false);
}

OfficialSpeakGate officialSpeakGate({
  required LiveTalkHostLevel hostLevel,
  required String hostUserId,
  required SubscriptionTier tier,
  required bool trialUsed,
  required String? selfId,
  int trials = 1,
}) {
  final isHost = selfId != null && selfId.isNotEmpty && selfId == hostUserId;
  final show = hostLevel == LiveTalkHostLevel.official &&
      tier == SubscriptionTier.free &&
      !isHost;
  // `0` in Remote Config spends the trial before anyone speaks.
  final exhausted = trials <= 0 || trialUsed;
  return OfficialSpeakGate(show: show, trialUsed: exhausted);
}

String officialSpeakTrialLabel({
  required bool english,
  required bool trialUsed,
  int trials = 1,
}) {
  if (trials <= 0 || trialUsed) return english ? 'Pro' : 'สำหรับ Pro';
  if (english) return trials == 1 ? 'Free trial' : '$trials free trials';
  return 'ทดลองพูด $trials ครั้ง';
}

String? liveTalkApiCode(Object error) {
  if (error is ApiException) return error.message;
  if (error is DioException) {
    final nested = error.error;
    if (nested is ApiException) return nested.message;
    final data = error.response?.data;
    if (data is Map && data['message'] != null) {
      return data['message'].toString();
    }
  }
  return null;
}

/// Silver Pro mark. Compact sits on the in-room mic icon.
class LiveTalkProPill extends StatelessWidget {
  const LiveTalkProPill({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 4 : 6,
        vertical: compact ? 1 : 2,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFF5F8FC),
            Color(0xFFB7C6D6),
            Color(0xFF3E5670),
          ],
        ),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: const Color(0xFF1C2C3C), width: 0.6),
      ),
      child: Text(
        'PRO',
        style: AppTheme.latin(
          fontSize: compact ? 8 : 10,
          fontWeight: FontWeight.w900,
          color: const Color(0xFF1C2C3C),
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

/// The free Official speak is gone. Listen stays available on the sheet behind.
Future<void> showLiveTalkSpeakProSheet({
  required BuildContext context,
  required bool english,
}) {
  final style = english ? AppTheme.latin : AppTheme.thai;
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ProPill(),
            const SizedBox(height: 12),
            Text(
              english ? 'You’ve used your free speak' : 'ใช้สิทธิ์พูดฟรีแล้ว',
              textAlign: TextAlign.center,
              style: style(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF231B00),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              english
                  ? 'Speaking in an Official Host room is a Pro feature.'
                  : 'ห้อง Official Host พูดได้ด้วย Pro',
              textAlign: TextAlign.center,
              style: style(
                fontSize: 13,
                color: const Color(0xFF6B7280),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: TextButton(
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  context.push(
                    MembershipRoutes.plansFor(
                      source: 'live_talk_official_speak',
                    ),
                  );
                },
                style: TextButton.styleFrom(
                  backgroundColor: const Color(0xFFFFD84D),
                  foregroundColor: const Color(0xFF231B00),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  english ? 'Get Pro' : 'อัปเป็น Pro',
                  style: style(fontSize: 15, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
