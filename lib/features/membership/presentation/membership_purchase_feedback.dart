import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_constants.dart';

import '../../../domain/entities/entities.dart';
import '../membership_providers.dart';
import 'membership_theme.dart';

void _snack(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

void showMembershipStoreUnavailable(BuildContext context) =>
    _snack(context, 'ร้านค้ายังไม่พร้อม ลองใหม่อีกครั้งในอีกสักครู่นะ');

void showMembershipPurchaseFailed(BuildContext context) =>
    _snack(context, 'ชำระเงินไม่สำเร็จ ยังไม่มีการตัดเงิน ลองใหม่อีกครั้งนะ');

void showMembershipPurchaseResult(
    BuildContext context, SubscriptionStatus status) {
  final text = switch (status.tier) {
    SubscriptionTier.proMax => 'ยินดีต้อนรับสู่ Pro Max 👑',
    SubscriptionTier.pro => 'ยินดีต้อนรับสู่ Pro 🍌',
    SubscriptionTier.free => 'ชำระเงินแล้ว กำลังเปิดสิทธิ์ให้ภายในไม่กี่นาที',
  };
  _snack(context, text);
}

/// "กู้คืนการซื้อ" link required by the stores on subscription screens.
class MembershipRestoreLink extends ConsumerStatefulWidget {
  const MembershipRestoreLink({super.key, this.busy = false});

  final bool busy;

  @override
  ConsumerState<MembershipRestoreLink> createState() =>
      _MembershipRestoreLinkState();
}

class _MembershipRestoreLinkState extends ConsumerState<MembershipRestoreLink> {
  bool _restoring = false;

  Future<void> _restore() async {
    setState(() => _restoring = true);
    try {
      final status = await ref.read(membershipActionsProvider).restore();
      if (!mounted) return;
      _snack(
        context,
        status.tier == SubscriptionTier.free
            ? 'ไม่พบการสมัครสมาชิกในบัญชีสโตร์นี้'
            : 'กู้คืนสิทธิ์เรียบร้อยแล้ว',
      );
    } catch (_) {
      if (mounted) _snack(context, 'กู้คืนไม่สำเร็จ ลองใหม่อีกครั้งนะ');
    } finally {
      if (mounted) setState(() => _restoring = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TextButton(
        onPressed: widget.busy || _restoring ? null : _restore,
        child: Text(
          _restoring ? 'กำลังกู้คืน…' : 'กู้คืนการซื้อ',
          style: membershipText(10, color: MembershipColors.muted).copyWith(
              decoration: TextDecoration.underline,
              decorationColor: MembershipColors.muted),
        ),
      ),
    );
  }
}

/// Terms of Use + Privacy Policy under every subscription buy button
/// (App Review Guideline 3.1.2).
class MembershipLegalLinks extends StatelessWidget {
  const MembershipLegalLinks({super.key});

  Future<void> _open(String url) async {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final style = membershipText(10, color: MembershipColors.muted).copyWith(
        decoration: TextDecoration.underline,
        decorationColor: MembershipColors.muted);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        TextButton(
          onPressed: () => _open(AppConstants.termsOfUseUrl),
          child: Text('เงื่อนไขการใช้งาน (EULA)', style: style),
        ),
        Text('·', style: membershipText(10, color: MembershipColors.muted)),
        TextButton(
          onPressed: () => _open(AppConstants.privacyPolicyUrl),
          child: Text('นโยบายความเป็นส่วนตัว', style: style),
        ),
      ],
    );
  }
}
