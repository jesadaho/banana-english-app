import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page_header.dart';
import '../../../domain/entities/entities.dart';
import '../domain/user_level.dart';
import 'widgets/achievements_section.dart';
import 'widgets/growth_share_button.dart';
import 'widgets/journey_profile_card.dart';
import 'widgets/placement_rank_chip.dart';
import '../../gem_shop/presentation/streak_entitlements.dart';
import '../../home/presentation/widgets/streak_status_bottom_sheet.dart';
import '../../main_shell/presentation/main_tab_currency.dart';
import '../../subscription/subscription_access.dart';
import '../../clips/clips_access.dart';
import '../../membership/presentation/widgets/settings_membership_entry.dart';
import '../../referral/data/referral_repository.dart';
import '../../settings/presentation/edit_profile_screen.dart';
import 'me_stats_screen.dart';
import 'widgets/me_community_row.dart';
import 'widgets/me_live_talk_host_row.dart';
import '../../year_recap/year_recap.dart';

class JourneyScreen extends ConsumerStatefulWidget {
  const JourneyScreen({super.key});

  @override
  ConsumerState<JourneyScreen> createState() => _JourneyScreenState();
}

class _JourneyScreenState extends ConsumerState<JourneyScreen> {
  final _heroCaptureKey = GlobalKey(debugLabel: 'growthHeroCard');

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(homeProfileProvider);
    final locale = ref.watch(contentLocaleProvider);
    final levelProgress = UserLevelProgress.fromTotalXp(profile.xpBalance);

    return SafeArea(
      child: RefreshIndicator(
        color: AppColors.bananaYellow,
        onRefresh: () async {
          ref.invalidate(streakProvider);
          ref.invalidate(yearRecapProvider);
          ref.invalidate(userProfileProvider);
          ref.invalidate(placementBetterThanPercentProvider);
          ref.invalidate(recentActivityProvider);
          ref.invalidate(achievementsProvider);
          ref.invalidate(learningStatsProvider);
          ref.invalidate(outfitsProvider);
          await Future.wait([
            ref.read(streakProvider.future).catchError((_) => 0),
            ref.read(userProfileProvider.future).catchError(
                  (_) => const UserProfile(
                    displayName: '',
                    bananaBalance: 0,
                    xpBalance: 0,
                    bananaSeedBalance: 0,
                    streakDays: 0,
                    dailyUsedToday: false,
                    onboardingCompleted: false,
                  ),
                ),
            ref
                .read(recentActivityProvider.future)
                .catchError((_) => <ActivityItem>[]),
            ref.read(achievementsProvider.future).catchError(
                  (_) => const AchievementsSummary(
                    unlockedCount: 0,
                    totalCount: 0,
                    items: [],
                  ),
                ),
            ref.read(learningStatsProvider.future).catchError(
                  (_) => const LearningStats(
                    lessonsCompleted: 0,
                    sentencesSpoken: 0,
                    minutesPracticed: 0,
                    longestStreakDays: 0,
                  ),
                ),
            ref.read(outfitsProvider.future).catchError(
                  (_) => const OutfitCollection(
                    ownedCount: 0,
                    totalCount: 0,
                    items: [],
                  ),
                ),
          ]);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppPageHeaderMetrics.pagePaddingWithBottomExtraOf(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppPageHeader.title(
                locale: locale,
                // Me: the learner's name is the page title ("ฉัน" for a guest
                // or before a name is set).
                title: _meTitle(profile.userName, locale),
                bananaBalance: profile.bananaBalance,
                bananaSeedBalance: profile.bananaSeedBalance,
                subscription: ref.watch(effectiveSubscriptionProvider),
                onBananaTap: () => openMainTabBananaSheet(context),
                onSeedTap: () => openMainTabSeedSheet(context),
                // Me shows no banana / gem chips (they're on the other tabs).
                showCurrency: false,
                trailingAction: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GrowthShareButton(
                      captureKey: _heroCaptureKey,
                      locale: locale,
                      band: ref
                          .watch(userProfileProvider)
                          .valueOrNull
                          ?.placementPublicResult,
                    ),
                    // Clips took the Settings tab: Settings opens from here.
                    if (clipsVisible(
                      ref.watch(featureFlagsProvider).valueOrNull,
                      environment: ref.watch(apiEnvironmentProvider),
                    ))
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: _MeSettingsPill(
                          locale: locale,
                          onTap: () => context.push('/me/settings'),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _ProfileCardWithEdit(
                captureKey: _heroCaptureKey,
                levelProgress: levelProgress,
                locale: locale,
              ),
              const SizedBox(height: AppSpacing.sm),
              const MeLiveTalkHostRow(),
              const YearRecapEntry(compact: true),
              StreakEntitlementSummary(
                onOpen: (days) => showStreakStatusBottomSheet(
                  context,
                  days: days,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              // Moved from Settings: upgrade (switches with the sale phase by
              // itself) and the LINE community.
              const SettingsMembershipEntry(gap: AppSpacing.sm),
              const MeCommunityRow(),
              const SizedBox(height: AppSpacing.xl),
              AchievementsSection(locale: locale),
              _MeLinks(locale: locale),
            ],
          ),
        ),
      ),
    );
  }
}

class _MeSettingsPill extends StatelessWidget {
  const _MeSettingsPill({required this.locale, required this.onTap});

  final ContentLocale locale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = ContentLocaleResolver.navSettings(locale);
    final textStyle = ContentLocaleResolver.isEnglish(locale)
        ? AppTheme.latin
        : AppTheme.thai;

    return Material(
      color: AppColors.creamBackground,
      shape: const StadiumBorder(
        side: BorderSide(color: Color(0xFFE6DED3)),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.settings_outlined,
                  size: 16,
                  color: AppColors.headingBrown,
                ),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: textStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.headingBrown,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _meTitle(String userName, ContentLocale locale) {
  final name = userName.trim();
  // 'เพื่อน' is the local placeholder before the profile loads / for guests.
  if (name.isEmpty || name == 'เพื่อน') {
    return ContentLocaleResolver.isEnglish(locale) ? 'Me' : 'ฉัน';
  }
  return name;
}

/// The Growth hero card plus an "edit profile" chip over the avatar.
/// The chip sits outside the RepaintBoundary so the shared image stays clean.
class _ProfileCardWithEdit extends StatelessWidget {
  const _ProfileCardWithEdit({
    required this.captureKey,
    required this.levelProgress,
    required this.locale,
  });

  final GlobalKey captureKey;
  final UserLevelProgress levelProgress;
  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    final heroHeight = JourneyProfileCard.heroHeightOf(context);
    final english = ContentLocaleResolver.isEnglish(locale);
    void openEdit() => context.push(EditProfileScreen.route);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        RepaintBoundary(
          key: captureKey,
          child: ColoredBox(
            color: AppColors.creamBackground,
            child: JourneyProfileCard(
              levelProgress: levelProgress,
              locale: locale,
            ),
          ),
        ),
        // Tapping the character opens Edit profile too.
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: heroHeight,
          child: Center(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: openEdit,
              child: SizedBox(width: 130, height: heroHeight),
            ),
          ),
        ),
        // Bottom-right of the avatar area, clear of the character.
        Positioned(
          right: 12,
          top: heroHeight - 34,
          child: Semantics(
            button: true,
            label: english ? 'Edit profile' : 'แก้ไขโปรไฟล์',
            child: Material(
              color: Colors.white.withValues(alpha: 0.94),
              shape: const StadiumBorder(
                side: BorderSide(color: Color(0xFFE9DDC5)),
              ),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: openEdit,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  child: Text(
                    english ? '✎ Edit profile' : '✎ แก้ไขโปรไฟล์',
                    style: (english ? AppTheme.latin : AppTheme.thai)(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF8C7657),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Bottom group on Me (design 01): stats & history · invite friends ·
/// enter a friend's code (only while the learner can still claim).
class _MeLinks extends ConsumerWidget {
  const _MeLinks({required this.locale});

  final ContentLocale locale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final english = ContentLocaleResolver.isEnglish(locale);
    final flags = ref.watch(featureFlagsProvider).valueOrNull;
    final referralOn = flags?.referralEnabled ?? true;
    final referral = ref.watch(referralOverviewProvider).valueOrNull;
    final canClaim = referralOn && (referral?.canClaim ?? false);
    final rows = <Widget>[
      _MeLinkRow(
        locale: locale,
        icon: Icons.bar_chart_rounded,
        title: MeStatsScreen.title(locale),
        subtitle: english
            ? 'Your progress and past activity'
            : 'ดูความก้าวหน้าและกิจกรรมที่ผ่านมา',
        onTap: () => context.push(MeStatsScreen.route),
      ),
      if (referralOn)
        _MeLinkRow(
          locale: locale,
          icon: Icons.person_add_alt_rounded,
          title: english ? 'Invite friends' : 'ชวนเพื่อนมาเรียน',
          value: english
              ? 'Get ${referral?.referrerRewardDays ?? 30} days of Pro'
              : 'รับ Pro ${referral?.referrerRewardDays ?? 30} วัน',
          valueColor: const Color(0xFF205B9B),
          valueBackground: const Color(0xFFE7F2FF),
          // Same destination as InviteFriendsCard.
          onTap: () => context.push('/invite'),
        ),
      if (canClaim)
        _MeLinkRow(
          locale: locale,
          icon: Icons.chat_bubble_outline_rounded,
          title: ContentLocaleResolver.referralEnterCode(locale),
          onTap: () => context.push(
            '/referral-code?next=${Uri.encodeComponent('/journey')}',
          ),
        ),
    ];
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              const Divider(
                  height: 1, thickness: 1, color: AppColors.cardBorder),
            rows[i],
          ],
        ],
      ),
    );
  }
}

class _MeLinkRow extends StatelessWidget {
  const _MeLinkRow({
    required this.locale,
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.value,
    this.valueColor,
    this.valueBackground,
  });

  final ContentLocale locale;
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? value;
  final Color? valueColor;
  final Color? valueBackground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textStyle = ContentLocaleResolver.isEnglish(locale)
        ? AppTheme.latin
        : AppTheme.thai;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFF3EEE8),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, size: 22, color: AppColors.landingBrown),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.landingBrown,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          textStyle(fontSize: 12, color: AppColors.mutedGray),
                    ),
                  ],
                  if (value != null) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: valueBackground == null
                          ? EdgeInsets.zero
                          : const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 3),
                      decoration: valueBackground == null
                          ? null
                          : BoxDecoration(
                              color: valueBackground,
                              borderRadius: BorderRadius.circular(20),
                            ),
                      child: Text(
                        value!,
                        style: textStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: valueColor ?? AppColors.mutedGray,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.mutedGray,
            ),
          ],
        ),
      ),
    );
  }
}
