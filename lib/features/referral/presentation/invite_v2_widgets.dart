import 'package:flutter/material.dart';

import '../../../core/config/content_locale.dart';
import '../data/referral_repository.dart';

// Invite V2 palette — outputs/invite-v2-ui mock (:root vars).
const inviteNavy = Color(0xFF101827);
const inviteSurface = Color(0xFF152238);
const inviteMuted = Color(0xFFAFBED1);
const inviteGold = Color(0xFFFFDB55);
const inviteLine = Color(0xFF344965);
const _friendGold = Color(0xFFFFDF70);
const _youBlue = Color(0xFF92D0FF);

bool _english(ContentLocale locale) => ContentLocaleResolver.isEnglish(locale);

class InviteV2Hero extends StatelessWidget {
  const InviteV2Hero({super.key, required this.overview, required this.locale});
  final ReferralOverview overview;
  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    final en = _english(locale);
    final days = overview.referrerRewardDays;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 174,
          child: Image.asset(
            'assets/images/referral/pro_reward_card.png',
            fit: BoxFit.contain,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'INVITE A FRIEND',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Color(0xFF92C5FF),
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 3,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          en ? 'Invite a friend to learn' : 'ชวนเพื่อนมาเรียน',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFFF8FBFF),
            fontSize: 25,
            height: 1.29,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
          ),
        ),
        Text(
          en ? 'Get Pro free for $days days' : 'รับ Pro ฟรี $days วัน',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: inviteGold,
            fontSize: 32,
            height: 1.29,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 290),
            child: Text(
              en
                  ? 'When your friend confirms your code and buys Pro or Pro Max'
                  : 'เมื่อเพื่อนยืนยันโค้ดของคุณ แล้วซื้อ Pro หรือ Pro Max สำเร็จ',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: inviteMuted,
                fontSize: 12,
                height: 1.55,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class InviteV2Rewards extends StatelessWidget {
  const InviteV2Rewards(
      {super.key, required this.overview, required this.locale});
  final ReferralOverview overview;
  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    final en = _english(locale);
    final pct = overview.inviteeCouponPercent;
    final days = overview.referrerRewardDays;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _RewardTile(
              label: en ? 'Your friend' : 'เพื่อนของคุณ',
              value: en ? '$pct% coupon' : 'คูปอง $pct%',
              note: en ? 'Right after confirming the code' : 'ได้ทันทีหลังยืนยันโค้ด',
              color: _friendGold,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: _RewardTile(
              label: en ? 'You receive' : 'คุณได้รับ',
              value: en ? 'Pro $days days' : 'Pro $days วัน',
              note: en ? 'After your friend buys' : 'หลังเพื่อนซื้อสำเร็จ',
              color: _youBlue,
            ),
          ),
        ],
      ),
    );
  }
}

class _RewardTile extends StatelessWidget {
  const _RewardTile({
    required this.label,
    required this.value,
    required this.note,
    required this.color,
  });
  final String label, value, note;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: 94),
        padding: const EdgeInsets.fromLTRB(11, 12, 9, 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF233D60), Color(0xFF172940)],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF41628B)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(color: Color(0xFFB4C7DF), fontSize: 11)),
            const SizedBox(height: 5),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 19,
                height: 1.2,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              note,
              style: const TextStyle(
                color: Color(0xFFB5C5D9),
                fontSize: 10,
                height: 1.3,
              ),
            ),
          ],
        ),
      );
}

/// "ชวนสำเร็จ · Pro ที่ได้รับรวม · ดูประวัติ ›" — [onHistory] scrolls to the
/// friends list further down the page.
class InviteV2Stats extends StatelessWidget {
  const InviteV2Stats({
    super.key,
    required this.overview,
    required this.locale,
    this.onHistory,
  });
  final ReferralOverview overview;
  final ContentLocale locale;
  final VoidCallback? onHistory;

  @override
  Widget build(BuildContext context) {
    final en = _english(locale);
    final rewarded =
        overview.friends.where((friend) => friend.isRewarded).length;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0x0EFFFFFF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x26FFFFFF)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _Stat(
              label: en ? 'Successful invites' : 'ชวนสำเร็จ',
              value: '$rewarded ${en ? 'friends' : 'คน'}',
            ),
          ),
          Expanded(
            child: _Stat(
              label: en ? 'Total Pro earned' : 'Pro ที่ได้รับรวม',
              value:
                  '${rewarded * overview.referrerRewardDays} ${en ? 'days' : 'วัน'}',
            ),
          ),
          if (onHistory != null)
            InkWell(
              onTap: onHistory,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                child: Text(
                  en ? 'History ›' : 'ดูประวัติ ›',
                  style: const TextStyle(
                    color: Color(0xFFFFDF69),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label, value;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(color: Color(0xFFB9C8DB), fontSize: 11)),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 19,
              height: 1.2,
            ),
          ),
        ],
      );
}

class InviteV2Link extends StatelessWidget {
  const InviteV2Link({super.key, required this.link, required this.onCopy});
  final String link;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) => Material(
        color: const Color(0x0BFFFFFF),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0xFF3C506E)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onCopy,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
            child: Row(
              children: [
                const Icon(Icons.link_rounded,
                    color: Color(0xFF8BC9FF), size: 16),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    link.replaceFirst(RegExp(r'^https?://'), ''),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Color(0xFFC9D8EA), fontSize: 11),
                  ),
                ),
                const SizedBox(width: 9),
                Semantics(
                  button: true,
                  label: 'คัดลอกลิงก์เชิญ',
                  child: const Icon(Icons.copy_rounded,
                      color: Colors.white, size: 17),
                ),
              ],
            ),
          ),
        ),
      );
}

class InviteV2Steps extends StatelessWidget {
  const InviteV2Steps(
      {super.key, required this.overview, required this.locale});
  final ReferralOverview overview;
  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    final en = _english(locale);
    final pct = overview.inviteeCouponPercent;
    final days = overview.referrerRewardDays;
    final steps = en
        ? [
            ('Send your link to a friend',
                'Their code is kept while they sign up and onboard'),
            ('They confirm the code and get a coupon',
                '$pct% coupon for Pro or Pro Max'),
            ('They buy, you get $days days of Pro',
                'Added after their payment goes through'),
          ]
        : [
            ('ส่งลิงก์ให้เพื่อน', 'ระบบเก็บโค้ดไว้ระหว่างเพื่อนสมัครและ onboard'),
            ('เพื่อนยืนยันโค้ด รับคูปองทันที',
                'คูปอง $pct% พร้อมใช้กับ Pro หรือ Pro Max'),
            ('เพื่อนซื้อ คุณได้รับ Pro $days วัน',
                'เพิ่มให้หลังการชำระเงินสำเร็จ'),
          ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          en ? 'Three simple steps' : 'รับรางวัลง่าย ๆ',
          style: const TextStyle(
            color: Color(0xFFF8FBFF),
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 11),
        for (var i = 0; i < steps.length; i++)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Color(0x17FFFFFF))),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 25,
                  height: 25,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: Color(0xFF233C5E),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                      color: _friendGold,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        steps[i].$1,
                        style: const TextStyle(
                          color: Color(0xFFF8FBFF),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        steps[i].$2,
                        style: const TextStyle(
                          color: Color(0xFFAEBDD0),
                          fontSize: 11,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Main "ชวนเพื่อนเลย" button: yellow gradient, hard bottom shadow that
/// presses down on tap (mock `.cta`).
class InviteV2Cta extends StatefulWidget {
  const InviteV2Cta({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = Icons.share_rounded,
  });
  final String label;
  final VoidCallback onPressed;
  final IconData icon;

  @override
  State<InviteV2Cta> createState() => _InviteV2CtaState();
}

class _InviteV2CtaState extends State<InviteV2Cta> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    const depth = 5.0;
    final drop = _down ? 3.0 : 0.0;
    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onPressed,
        child: SizedBox(
          height: 56 + depth,
          child: Stack(
            children: [
              // Hard shadow (the "depth").
              Positioned(
                left: 0,
                right: 0,
                top: depth,
                height: 56,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xFFA97013),
                    borderRadius: BorderRadius.circular(17),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x27FFD647),
                        blurRadius: 20,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                ),
              ),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 70),
                left: 0,
                right: 0,
                top: drop,
                height: 56,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(17),
                    gradient: const LinearGradient(
                      begin: Alignment(-1, -0.4),
                      end: Alignment(1, 0.4),
                      colors: [
                        Color(0xFFFFF1A1),
                        Color(0xFFFFD943),
                        Color(0xFFFFCA29),
                      ],
                      stops: [0, 0.63, 1],
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(widget.icon, size: 22, color: const Color(0xFF1B1C25)),
                      const SizedBox(width: 10),
                      Text(
                        widget.label,
                        style: const TextStyle(
                          color: Color(0xFF1B1C25),
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Light option button in the share dialog (mock `.share-box button`).
class InviteV2SheetOption extends StatelessWidget {
  const InviteV2SheetOption({
    super.key,
    required this.label,
    required this.onTap,
    this.primary = false,
  });
  final String label;
  final VoidCallback onTap;

  /// Navy "close" / "got it" button.
  final bool primary;

  @override
  Widget build(BuildContext context) => Material(
        color: primary ? const Color(0xFF182F52) : const Color(0xFFF5F9FF),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: primary ? const Color(0xFF182F52) : const Color(0xFFDBE4EE),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 46),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            alignment: primary ? Alignment.center : Alignment.centerLeft,
            child: Text(
              label,
              style: TextStyle(
                color: primary ? Colors.white : const Color(0xFF1D2B40),
                fontSize: 14,
                fontWeight: primary ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      );
}
