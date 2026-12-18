import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/analytics/analytics_events.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/banana_bounce_loading.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../english_level_survey/domain/english_level_landing.dart';
import '../data/referral_repository.dart';
import 'referral_reward_sheet.dart';
import 'invite_v2_widgets.dart';

String referralShareMessage(
  ReferralOverview overview,
  ContentLocale locale,
) =>
    ContentLocaleResolver.referralShareMessage(
      code: overview.code,
      bonus: overview.inviteeBananas,
      link: overview.link,
      locale: locale,
    );

class InviteFriendsScreen extends ConsumerStatefulWidget {
  const InviteFriendsScreen({super.key});

  @override
  ConsumerState<InviteFriendsScreen> createState() =>
      _InviteFriendsScreenState();
}

class _InviteFriendsScreenState extends ConsumerState<InviteFriendsScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(
      ref.read(analyticsServiceProvider).log(
            AnalyticsEvents.referralInviteViewed,
          ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(presentUnseenReferralRewards(ref));
    });
  }

  final _friendsKey = GlobalKey();

  void _scrollToFriends() {
    final ctx = _friendsKey.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(postOnboardingHomeRoute(ref.read(sharedPreferencesProvider)));
    }
  }

  void _logShare(String channel) {
    unawaited(
      ref.read(analyticsServiceProvider).log(
        AnalyticsEvents.referralShare,
        {AnalyticsParams.channel: channel},
      ),
    );
  }

  Future<void> _copyLink(ReferralOverview overview) async {
    await Clipboard.setData(ClipboardData(text: overview.link));
    _logShare('copy_link');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('คัดลอกลิงก์เชิญแล้ว'),
    ));
  }

  void _showTerms(ReferralOverview overview) {
    final en = ContentLocaleResolver.isEnglish(ref.read(contentLocaleProvider));
    final days = overview.referrerRewardDays;
    final nodes = overview.requiredNodes;
    final points = en
        ? [
            'Your friend confirms your code and gets ${overview.inviteeBananas} bananas right away',
            'When they finish $nodes lessons you get ${overview.referrerBananas} bananas (up to ${overview.monthlyCapBananas} a month)',
            'When they buy Pro or Pro Max you get $days days of Pro. Already a member? You get ${overview.rewardGems} Gems instead',
            'A friend counts once, and only if they are new to Banana English',
          ]
        : [
            'เพื่อนยืนยันโค้ดของคุณ รับกล้วย ${overview.inviteeBananas} ลูกทันที',
            'เพื่อนเรียนครบ $nodes บท คุณได้กล้วย ${overview.referrerBananas} ลูก (สูงสุดเดือนละ ${overview.monthlyCapBananas} ลูก)',
            'เพื่อนซื้อ Pro หรือ Pro Max คุณได้ Pro $days วัน ถ้าคุณเป็นสมาชิกอยู่แล้ว จะได้ ${overview.rewardGems} Gems แทน',
            'นับเพื่อนแต่ละคนครั้งเดียว และต้องเป็นผู้ใช้ใหม่ของ Banana English',
          ];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFF9FBFF),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 10, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 18),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD5DDE7),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Text(
                en ? 'How do rewards work?' : 'รางวัลทำงานอย่างไร?',
                style: const TextStyle(
                  color: Color(0xFF1D2B40),
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                en
                    ? 'You and your friend get rewards at different steps'
                    : 'เพื่อนและคุณได้รับรางวัลคนละจังหวะ',
                style: const TextStyle(
                  color: Color(0xFF5D6E82),
                  fontSize: 12,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 15),
              for (final point in points)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: Color(0xFFE7EDF3))),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 1),
                        child: Icon(Icons.check_rounded,
                            size: 17, color: Color(0xFF2E84BD)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          point,
                          style: const TextStyle(
                            color: Color(0xFF1D2B40),
                            fontSize: 13,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              SizedBox(
                height: 46,
                child: FilledButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF173761),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: Text(en ? 'Got it' : 'เข้าใจแล้ว'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Centered white dialog (mock `.share-box`): LINE · other apps · copy · close.
  void _showShareOptions(ReferralOverview overview) {
    final en = ContentLocaleResolver.isEnglish(ref.read(contentLocaleProvider));
    showDialog<void>(
      context: context,
      barrierColor: const Color(0xB80A1428),
      builder: (dialogContext) {
        void then(VoidCallback action) {
          Navigator.of(dialogContext).pop();
          action();
        }

        return Dialog(
          backgroundColor: Colors.white,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Padding(
              padding: const EdgeInsets.all(21),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    en ? 'Send an invite' : 'ส่งคำเชิญให้เพื่อน',
                    style: const TextStyle(
                      color: Color(0xFF1D2B40),
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    en
                        ? 'Your friend gets ${overview.inviteeBananas} bananas with your code; you get bananas when they learn and ${overview.rewardIsGems ? '${overview.rewardGems} Gems' : '${overview.referrerRewardDays} days of Pro'} when they buy'
                        : 'เพื่อนใช้โค้ดรับกล้วย ${overview.inviteeBananas} ลูกทันที คุณได้กล้วยเมื่อเพื่อนเรียน และได้ ${overview.rewardIsGems ? '${overview.rewardGems} Gems' : 'Pro ${overview.referrerRewardDays} วัน'} เมื่อเพื่อนซื้อ',
                    style: const TextStyle(
                      color: Color(0xFF596B80),
                      fontSize: 12,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 15),
                  InviteV2SheetOption(
                    label: en ? 'Send via LINE' : 'ส่งผ่าน LINE',
                    onTap: () => then(() => _shareLine(overview)),
                  ),
                  const SizedBox(height: 8),
                  InviteV2SheetOption(
                    label: en ? 'Share another way' : 'แชร์ช่องทางอื่น',
                    onTap: () => then(() => _shareOther(overview)),
                  ),
                  const SizedBox(height: 8),
                  InviteV2SheetOption(
                    label: en ? 'Copy invite link' : 'คัดลอกลิงก์เชิญ',
                    onTap: () => then(() => _copyLink(overview)),
                  ),
                  const SizedBox(height: 8),
                  InviteV2SheetOption(
                    label: en ? 'Close' : 'ปิด',
                    primary: true,
                    onTap: () => Navigator.of(dialogContext).pop(),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _shareLine(ReferralOverview overview) async {
    _logShare('line');
    final locale = ref.read(contentLocaleProvider);
    final uri = Uri.parse(
      'https://line.me/R/share?text=${Uri.encodeComponent(referralShareMessage(overview, locale))}',
    );
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched) await _shareOther(overview, log: false);
  }

  Future<void> _shareOther(ReferralOverview overview, {bool log = true}) async {
    if (log) _logShare('system');
    final box = context.findRenderObject() as RenderBox?;
    await SharePlus.instance.share(
      ShareParams(
        text: referralShareMessage(
          overview,
          ref.read(contentLocaleProvider),
        ),
        title: 'Banana English',
        sharePositionOrigin:
            box == null ? null : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final overview = ref.watch(referralOverviewProvider);
    final locale = ref.watch(contentLocaleProvider);
    final english = ContentLocaleResolver.isEnglish(locale);
    return Scaffold(
      backgroundColor: inviteNavy,
      appBar: AppBar(
        backgroundColor: inviteNavy,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: _back,
          icon: const Icon(Icons.arrow_back_rounded),
          color: Colors.white,
        ),
        title: Text(
          ContentLocaleResolver.referralInviteTitle(locale),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'เงื่อนไขรางวัล',
            onPressed: overview.valueOrNull == null
                ? null
                : () => _showTerms(overview.valueOrNull!),
            icon: const Icon(Icons.info_outline_rounded, color: Colors.white),
          ),
        ],
      ),
      body: overview.when(
        loading: () => const Center(child: BananaBounceLoading(size: 96)),
        error: (_, __) => _ErrorState(
          locale: locale,
          onRetry: () => ref.invalidate(referralOverviewProvider),
        ),
        data: (data) => Column(children: [
          Expanded(
              child: RefreshIndicator(
            onRefresh: () => ref.refresh(referralOverviewProvider.future),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              children: [
                InviteV2Hero(overview: data, locale: locale),
                const SizedBox(height: 16),
                InviteV2Rewards(overview: data, locale: locale),
                const SizedBox(height: 13),
                InviteV2Stats(
                  overview: data,
                  locale: locale,
                  onHistory: _scrollToFriends,
                ),
                const SizedBox(height: 15),
                InviteV2Link(link: data.link, onCopy: () => _copyLink(data)),
                const SizedBox(height: 18),
                InviteV2Steps(overview: data, locale: locale),
                const _SectionDivider(),
                KeyedSubtree(
                  key: _friendsKey,
                  child: _FriendsSection(overview: data, locale: locale),
                ),
              ],
            ),
          )),
          DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xDF101827), inviteNavy],
              ),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 13, 20, 8),
                child: InviteV2Cta(
                  label: english ? 'Invite a friend' : 'ชวนเพื่อนเลย',
                  onPressed: () => _showShareOptions(data),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _SectionDivider extends StatelessWidget {
  const _SectionDivider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Divider(color: Color(0xFF3C5987), height: 1),
    );
  }
}

class _FriendsSection extends StatelessWidget {
  const _FriendsSection({required this.overview, required this.locale});

  final ReferralOverview overview;
  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    final rewarded = overview.friends.where((f) => f.isRewarded).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                ContentLocaleResolver.referralFriendsInvited(locale),
                style: AppTheme.h2(
                  english: ContentLocaleResolver.isEnglish(locale),
                  color: Colors.white,
                ),
              ),
            ),
            Text(
              '$rewarded / ${overview.friends.length}',
              style: AppTheme.caption(
                english: ContentLocaleResolver.isEnglish(locale),
                color: inviteMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (overview.friends.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
            decoration: BoxDecoration(
              color: inviteSurface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF3C5987)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.people_outline_rounded,
                  color: inviteMuted,
                  size: 26,
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    ContentLocaleResolver.referralInviteFirst(locale),
                    style: AppTheme.body(
                      english: ContentLocaleResolver.isEnglish(locale),
                      fontSize: 14,
                      color: inviteMuted,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          for (final friend in overview.friends) ...[
            _FriendRow(
              friend: friend,
              overview: overview,
              locale: locale,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
      ],
    );
  }
}

class _FriendRow extends StatelessWidget {
  const _FriendRow({
    required this.friend,
    required this.overview,
    required this.locale,
  });

  final ReferralFriend friend;
  final ReferralOverview overview;
  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    final english = ContentLocaleResolver.isEnglish(locale);
    final name = friend.displayName.trim().isEmpty
        ? ContentLocaleResolver.referralNewFriend(locale)
        : friend.displayName.trim();

    final String statusLabel;
    final Color statusColor;
    final reward = overview.rewardIsGems
        ? '${overview.rewardGems} Gems'
        : (english
            ? 'Pro ${overview.referrerRewardDays} days'
            : 'Pro ${overview.referrerRewardDays} วัน');
    if (friend.isRewarded || friend.purchased) {
      statusLabel = english
          ? 'Bought a plan · you got $reward'
          : 'ซื้อแล้ว · คุณได้ $reward';
      statusColor = AppColors.accentGreen;
    } else if (friend.isCapped) {
      statusLabel = ContentLocaleResolver.referralMonthCapReached(locale);
      statusColor = AppColors.mutedGray;
    } else if (friend.started) {
      statusLabel = english
          ? 'Finished ${overview.requiredNodes} lessons · waiting for purchase'
          : 'เรียนครบแล้ว · รอเพื่อนสมัครสมาชิก';
      statusColor = inviteGold;
    } else {
      statusLabel = english
          ? 'Not finished ${overview.requiredNodes} lessons yet'
          : 'ยังเรียนไม่ครบ ${overview.requiredNodes} บท';
      statusColor = inviteMuted;
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: inviteSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF3C5987)),
      ),
      child: Row(
        children: [
          ReferralAvatar(avatarId: friend.avatarId, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: english
                      ? AppTheme.latin(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        )
                      : AppTheme.thai(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                ),
                const SizedBox(height: 4),
                Text(
                  statusLabel,
                  style: english
                      ? AppTheme.latin(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        )
                      : AppTheme.thai(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.locale, required this.onRetry});

  final ContentLocale locale;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 48, color: AppColors.mutedGray),
            const SizedBox(height: AppSpacing.md),
            Text(
              ContentLocaleResolver.referralLoadFailed(locale),
              style: AppTheme.body(
                english: ContentLocaleResolver.isEnglish(locale),
                color: Colors.white,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            PrimaryButton(
              label: ContentLocaleResolver.referralTryAgain(locale),
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}
