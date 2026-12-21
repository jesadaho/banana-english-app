import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/mission_banner.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../../domain/entities/entities.dart' show SubscriptionTier;
import '../../membership/presentation/membership_routes.dart';
import '../domain/free_talk_options.dart';
import '../free_talk_start.dart';
import '../../home/presentation/widgets/out_of_bananas_sheet.dart';
import '../../home/presentation/widgets/rewarded_banana_card.dart';
import '../../referral/presentation/invite_friends_card.dart';
import '../../subscription/subscription_access.dart';

class FreeTalkIntroScreen extends ConsumerStatefulWidget {
  const FreeTalkIntroScreen({super.key});

  @override
  ConsumerState<FreeTalkIntroScreen> createState() =>
      _FreeTalkIntroScreenState();
}

class _FreeTalkIntroScreenState extends ConsumerState<FreeTalkIntroScreen> {
  FreeTalkLanguageLevel get _selectedLevel =>
      ref.watch(freeTalkLanguageLevelProvider);

  FreeTalkDuration get _duration => ref.watch(freeTalkDurationProvider);

  int get _bananaCost => _duration.bananaCost;

  String get _playedKey =>
      'free_talk_played_${ref.read(anonymousUserIdProvider)}';

  /// Free users get one Free Talk; from the 2nd one it needs Pro or Pro Max.
  bool _needsPaidUpgrade({bool watch = true}) {
    final sub = watch
        ? ref.watch(effectiveSubscriptionProvider)
        : ref.read(effectiveSubscriptionProvider);
    if (sub.tier == SubscriptionTier.pro ||
        sub.tier == SubscriptionTier.proMax) {
      return false;
    }
    return ref.read(sharedPreferencesProvider).getBool(_playedKey) ?? false;
  }

  void _openUpgrade() {
    unawaited(ref.read(analyticsServiceProvider).log(
      'free_talk_upgrade_hint_tap',
      {'screen': 'free_talk_intro'},
    ));
    // Free Talk is on Pro (and Pro Max); open the Pro tab.
    unawaited(context.push(MembershipRoutes.plansFor(proMax: false)));
  }

  Future<void> _setLevel(FreeTalkLanguageLevel value) async {
    await ref.read(freeTalkLanguageLevelProvider.notifier).setLevel(value);
  }

  Future<void> _setDuration(FreeTalkDuration value) async {
    await ref.read(freeTalkDurationProvider.notifier).setDuration(value);
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final profile = ref.watch(homeProfileProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final muted = AppColors.landingBrown.withValues(alpha: 0.55);
    // Already used the free Free Talk and not Pro/Pro Max: upgrade first.
    final locked = _needsPaidUpgrade();
    final canStart = !locked &&
        watchCanAffordBananas(ref, profile.bananaBalance, _bananaCost);
    final startLabel = locked
        ? (en ? 'Upgrade to Pro to talk again' : 'อัปเกรด Pro เพื่อคุยต่อ')
        : canStart
            ? ContentLocaleResolver.freeTalkStartLabel(locale)
            : ContentLocaleResolver.notEnoughBananasShortLabel(locale);

    Widget bananaCostLeading({required bool enabled}) {
      final costColor = enabled ? AppColors.charcoal : AppColors.mutedGray;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: enabled
                  ? AppColors.levelCardYellow
                  : AppColors.levelCardYellow.withValues(alpha: 0.6),
              shape: BoxShape.circle,
            ),
            child: Image.asset(
              'assets/images/home/banana_icon.webp',
              width: 20,
              height: 20,
              errorBuilder: (_, __, ___) => Text(
                '🍌',
                style: AppTheme.emoji(16),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$_bananaCost',
            style: AppTheme.latin(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: costColor,
            ),
          ),
        ],
      );
    }

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      body: SafeArea(
        child: Column(
          children: [
            Stack(
              children: [
                MissionBanner(
                  assetPath: AppConstants.freeTalkCoverAsset,
                  height: 200,
                  borderRadius: 0,
                  fallbackEmoji: '🍌',
                  missionLabel:
                      ContentLocaleResolver.freeTalkCoverEyebrow(locale),
                  missionLabelIcon: Icons.chat_bubble_rounded,
                  title: ContentLocaleResolver.freeTalkCoverHeadline(locale),
                ),
                Positioned(
                  top: AppSpacing.md,
                  left: AppSpacing.md,
                  child: IconButton(
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/train');
                      }
                    },
                    icon: const Icon(Icons.arrow_back),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.92),
                    ),
                  ),
                ),
              ],
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                child: FlatCard(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        ContentLocaleResolver.freeTalkLevelSectionTitle(locale),
                        style: textStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.charcoal,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        ContentLocaleResolver.freeTalkLevelSectionSubtitle(
                          locale,
                        ),
                        style: textStyle(
                          fontSize: 13,
                          height: 1.35,
                          color: muted,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _LevelCard(
                        locale: locale,
                        selected: _selectedLevel,
                        onChanged: _setLevel,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        ContentLocaleResolver.freeTalkDurationSectionTitle(
                          locale,
                        ),
                        style: textStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.charcoal,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        ContentLocaleResolver.freeTalkDurationSectionSubtitle(
                          locale,
                        ),
                        style: textStyle(
                          fontSize: 13,
                          height: 1.35,
                          color: muted,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _DurationOptionGrid(
                        locale: locale,
                        selected: _duration,
                        onChanged: _setDuration,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: Column(
                children: [
                  if (!canStart && !locked) ...[
                    const RewardedBananaCard(),
                    const InviteFriendsCard(),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  if (locked) ...[
                    _UpgradeHint(english: en, onTap: _openUpgrade),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  PrimaryButton(
                    label: startLabel,
                    enabled: locked || canStart,
                    leading: locked ? null : bananaCostLeading(enabled: canStart),
                    onPressed: locked
                        ? _openUpgrade
                        : canStart
                            ? () => _handleStart(locale)
                            : null,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.lock_rounded,
                        size: 14,
                        color: muted,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          ContentLocaleResolver.freeTalkPrivacyNote(locale),
                          textAlign: TextAlign.center,
                          style: textStyle(
                            fontSize: 12,
                            color: muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleStart(ContentLocale locale) async {
    if (_needsPaidUpgrade(watch: false)) {
      _openUpgrade();
      return;
    }
    final profile = ref.read(homeProfileProvider);
    if (!canAffordBananas(ref, profile.bananaBalance, _bananaCost)) {
      unawaited(showOutOfBananasSheet(context, cost: _bananaCost));
      return;
    }

    ref.read(pendingFreeTalkOptionsProvider.notifier).state =
        FreeTalkLaunchOptions(
      languageLevel: _selectedLevel,
      duration: _duration,
    );
    // Belt-and-suspenders: persist again right before launch.
    await ref
        .read(freeTalkLanguageLevelProvider.notifier)
        .setLevel(_selectedLevel);
    await ref.read(freeTalkDurationProvider.notifier).setDuration(_duration);
    await ref.read(sharedPreferencesProvider).setBool(_playedKey, true);
    if (!mounted) return;

    await enterFreeTalk(context: context, ref: ref);
  }
}

class _UpgradeHint extends StatelessWidget {
  const _UpgradeHint({required this.english, required this.onTap});

  final bool english;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textStyle = english ? AppTheme.latin : AppTheme.thai;
    return Semantics(
      button: true,
      label: english
          ? 'Pro: talk with Teacher B every day'
          : 'Pro คุยกับครูพี่บีได้ทุกวัน',
      child: Material(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFFFC107), width: 1.5),
            ),
            child: Row(
              children: [
                Container(
                  height: 24,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFFFD54F), Color(0xFFFFB300)],
                    ),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.workspace_premium_rounded,
                        size: 14,
                        color: Color(0xFF5D4037),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        'PRO',
                        style: AppTheme.latin(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                          color: const Color(0xFF5D4037),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    english
                        ? 'Free try used · talk with Teacher B every day'
                        : 'ใช้สิทธิ์ทดลองฟรีแล้ว · คุยกับครูพี่บีได้ทุกวัน',
                    style: textStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.headingBrown,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: AppColors.headingBrown,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({
    required this.locale,
    required this.selected,
    required this.onChanged,
  });

  final ContentLocale locale;
  final FreeTalkLanguageLevel selected;
  final ValueChanged<FreeTalkLanguageLevel> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _LevelRow(
          locale: locale,
          level: FreeTalkLanguageLevel.easy,
          selected: selected == FreeTalkLanguageLevel.easy,
          icon: Icons.eco_rounded,
          iconBg: const Color(0xFFD9F0D8),
          iconColor: AppColors.accentGreen,
          title: ContentLocaleResolver.freeTalkLevelEasyTitle(locale),
          subtitle: ContentLocaleResolver.freeTalkLevelEasySubtitle(locale),
          onTap: () => onChanged(FreeTalkLanguageLevel.easy),
        ),
        const SizedBox(height: 10),
        _LevelRow(
          locale: locale,
          level: FreeTalkLanguageLevel.balanced,
          selected: selected == FreeTalkLanguageLevel.balanced,
          icon: Icons.star_rounded,
          iconBg: AppColors.levelCardYellow,
          iconColor: const Color(0xFFE0A800),
          title: ContentLocaleResolver.freeTalkLevelBalancedTitle(locale),
          subtitle: ContentLocaleResolver.freeTalkLevelBalancedSubtitle(locale),
          showRecommended: true,
          onTap: () => onChanged(FreeTalkLanguageLevel.balanced),
        ),
        const SizedBox(height: 10),
        _LevelRow(
          locale: locale,
          level: FreeTalkLanguageLevel.englishOnly,
          selected: selected == FreeTalkLanguageLevel.englishOnly,
          icon: Icons.flag_rounded,
          iconBg: AppColors.categoryPurple,
          iconColor: AppColors.categoryPurpleAccent,
          title: ContentLocaleResolver.freeTalkLevelEnglishOnlyTitle(locale),
          subtitle: ContentLocaleResolver.freeTalkLevelEnglishOnlySubtitle(
            locale,
          ),
          onTap: () => onChanged(FreeTalkLanguageLevel.englishOnly),
        ),
      ],
    );
  }
}

class _LevelRow extends StatelessWidget {
  const _LevelRow({
    required this.locale,
    required this.level,
    required this.selected,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.showRecommended = false,
  });

  final ContentLocale locale;
  final FreeTalkLanguageLevel level;
  final bool selected;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool showRecommended;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final muted = AppColors.landingBrown.withValues(alpha: 0.55);

    return Material(
      color: selected ? AppColors.journeyProfileCard : AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.bananaYellow : AppColors.cardBorder,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            style: AppTheme.latin(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.charcoal,
                            ),
                          ),
                        ),
                        if (showRecommended) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.bananaYellow,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              ContentLocaleResolver.freeTalkLevelRecommended(
                                locale,
                              ),
                              style: textStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.charcoal,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: textStyle(
                        fontSize: 12,
                        height: 1.3,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _SelectionMark(selected: selected),
            ],
          ),
        ),
      ),
    );
  }
}

class _DurationOptionGrid extends StatelessWidget {
  const _DurationOptionGrid({
    required this.locale,
    required this.selected,
    required this.onChanged,
  });

  final ContentLocale locale;
  final FreeTalkDuration selected;
  final ValueChanged<FreeTalkDuration> onChanged;

  static const _rows = [
    [
      (FreeTalkDuration.fiveMinutes, AppColors.levelCardYellow),
      (FreeTalkDuration.tenMinutes, AppColors.categoryPurple),
    ],
    [
      (FreeTalkDuration.fifteenMinutes, AppColors.categoryGreen),
      (FreeTalkDuration.twentyMinutes, AppColors.categoryBlue),
    ],
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var r = 0; r < _rows.length; r++) ...[
          if (r > 0) const SizedBox(height: 12),
          Row(
            children: [
              for (var c = 0; c < _rows[r].length; c++) ...[
                if (c > 0) const SizedBox(width: 12),
                Expanded(
                  child: _DurationOption(
                    locale: locale,
                    duration: _rows[r][c].$1,
                    selected: selected == _rows[r][c].$1,
                    iconBg: _rows[r][c].$2,
                    onTap: () => onChanged(_rows[r][c].$1),
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _DurationOption extends StatelessWidget {
  const _DurationOption({
    required this.locale,
    required this.duration,
    required this.selected,
    required this.iconBg,
    required this.onTap,
  });

  final ContentLocale locale;
  final FreeTalkDuration duration;
  final bool selected;
  final Color iconBg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;

    return Material(
      color: selected ? AppColors.journeyProfileCard : AppColors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppColors.bananaYellow : AppColors.cardBorder,
              width: selected ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.charcoal.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Image.asset(
                        'assets/images/learn/lessons/telling_time.webp',
                        width: 40,
                        height: 40,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => Container(
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color:
                                selected ? AppColors.levelCardYellow : iconBg,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.schedule_rounded,
                            size: 22,
                            color: selected
                                ? AppColors.landingBrown
                                : AppColors.mutedGray,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        ContentLocaleResolver.freeTalkDurationMinutes(
                          duration.minutes,
                          locale,
                        ),
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.visible,
                        textAlign: TextAlign.center,
                        style: textStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                          color: AppColors.charcoal,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(
                            'assets/images/home/banana_icon.webp',
                            width: 16,
                            height: 16,
                            errorBuilder: (_, __, ___) =>
                                Text('🍌', style: AppTheme.emoji(13)),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${duration.bananaCost}',
                            style: AppTheme.latin(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              height: 1.1,
                              color: AppColors.charcoal,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 0,
                right: 0,
                child: _SelectionMark(selected: selected, compact: true),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectionMark extends StatelessWidget {
  const _SelectionMark({
    required this.selected,
    this.compact = false,
  });

  final bool selected;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 22.0 : 24.0;
    if (selected) {
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: AppColors.bananaYellow,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.check_rounded,
          size: compact ? 14 : 16,
          color: AppColors.charcoal,
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.cardBorder, width: 1.5),
      ),
    );
  }
}
