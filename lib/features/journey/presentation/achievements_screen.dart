import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../../domain/achievement_rewards.dart';
import '../../../domain/entities/entities.dart';
import 'widgets/achievement_badge.dart';
import 'widgets/achievement_tile_metrics.dart';

void showAchievementDetailSheet(
  BuildContext context,
  Achievement item,
  ContentLocale locale,
) {
  final textStyle =
      ContentLocaleResolver.isEnglish(locale) ? AppTheme.latin : AppTheme.thai;
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _AchievementDetailSheet(
      item: item,
      locale: locale,
      textStyle: textStyle,
    ),
  );
}

class AchievementsScreen extends ConsumerWidget {
  const AchievementsScreen({super.key});

  static const _categoryOrder = [
    AchievementCategory.gettingStarted,
    AchievementCategory.learning,
    AchievementCategory.speaking,
    AchievementCategory.consistency,
    AchievementCategory.skill,
    // explorer: hidden for now (see hiddenAchievementCategories).
  ];

  static String _categoryKey(AchievementCategory category) {
    switch (category) {
      case AchievementCategory.gettingStarted:
        return 'getting_started';
      case AchievementCategory.learning:
        return 'learning';
      case AchievementCategory.speaking:
        return 'speaking';
      case AchievementCategory.consistency:
        return 'consistency';
      case AchievementCategory.skill:
        return 'skill';
      case AchievementCategory.explorer:
        return 'explorer';
      case AchievementCategory.unknown:
        return 'other';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final async = ref.watch(achievementsProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      appBar: AppBar(
        backgroundColor: AppColors.creamBackground,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.charcoal),
          onPressed: () => context.pop(),
        ),
        title: Text(
          ContentLocaleResolver.achievementsTitle(locale),
          style: textStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.charcoal,
          ),
        ),
        centerTitle: true,
      ),
      body: async.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: LoadingShimmer(height: 240),
        ),
        error: (_, __) => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(achievementsProvider),
            child: Text(ContentLocaleResolver.retryLabel(locale)),
          ),
        ),
        data: (summary) {
          return RefreshIndicator(
            color: AppColors.bananaYellow,
            onRefresh: () async {
              ref.invalidate(achievementsProvider);
              await ref.read(achievementsProvider.future);
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.xxl,
              ),
              children: [
                Text(
                  ContentLocaleResolver.achievementsUnlockedCount(
                    locale,
                    unlocked: summary.unlockedCount,
                    total: summary.totalCount,
                  ),
                  style: textStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.mutedGray,
                  ),
                ),
                if (summary.claimableCount > 0) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.card_giftcard_rounded,
                        size: 16,
                        color: AppColors.achievementConsistency,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        ContentLocaleResolver.achievementPendingRewards(
                          locale,
                          summary.claimableCount,
                        ),
                        style: textStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.achievementConsistency,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                for (final category in _categoryOrder) ...[
                  _CategorySection(
                    categoryKey: _categoryKey(category),
                    items: summary.items
                        .where((a) => a.category == category)
                        .toList(),
                    locale: locale,
                    textStyle: textStyle,
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CategorySection extends StatelessWidget {
  const _CategorySection({
    required this.categoryKey,
    required this.items,
    required this.locale,
    required this.textStyle,
  });

  static const _gridSpacing = 12.0;

  final String categoryKey;
  final List<Achievement> items;
  final ContentLocale locale;
  final TextStyle Function({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
  }) textStyle;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final unlocked = items.where((a) => a.isUnlocked).length;
    final metrics = AchievementTileMetrics.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ContentLocaleResolver.achievementCategoryTitle(
                    locale,
                    categoryKey,
                  ),
                  style: textStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.charcoal,
                  ),
                ),
              ),
              Text(
                '$unlocked/${items.length}',
                style: textStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.mutedGray,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          LayoutBuilder(
            builder: (context, constraints) => GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: metrics.columnsFor(
                  constraints.maxWidth,
                  spacing: _gridSpacing,
                ),
                mainAxisSpacing: _gridSpacing,
                crossAxisSpacing: _gridSpacing,
                mainAxisExtent: metrics.height,
              ),
              itemBuilder: (context, index) {
                final item = items[index];
                return Column(
                  children: [
                    AchievementBadge(
                      achievement: item,
                      size: AchievementTileMetrics.badgeSize,
                      showRewardDot: true,
                      onTap: () =>
                          showAchievementDetailSheet(context, item, locale),
                    ),
                    SizedBox(
                      height: metrics.titleHeight,
                      child: Center(
                        child: Text(
                          ContentLocaleResolver.isEnglish(locale)
                              ? item.titleEn
                              : item.titleTh,
                          maxLines: AchievementTileMetrics.titleMaxLines,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: textStyle(
                            fontSize: AchievementTileMetrics.titleFontSize,
                            fontWeight: FontWeight.w600,
                            color: item.isUnlocked || item.progress > 0
                                ? AppColors.charcoal
                                : AppColors.mutedGray,
                            height: AchievementTileMetrics.lineHeight,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AchievementTileMetrics.gap),
                    SizedBox(
                      height: metrics.footerHeight,
                      child: Center(
                        child: item.isUnlocked
                            ? const Icon(
                                Icons.check_circle_rounded,
                                size: 14,
                                color: AppColors.mutedGray,
                              )
                            : Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: '${item.progress}',
                                      style: textStyle(
                                        fontSize: AchievementTileMetrics
                                            .footerFontSize,
                                        fontWeight: FontWeight.w800,
                                        height:
                                            AchievementTileMetrics.lineHeight,
                                        color: item.progress > 0
                                            ? AchievementBadge.colorForCategory(
                                                item.category,
                                              )
                                            : AppColors.mutedGray,
                                      ),
                                    ),
                                    TextSpan(
                                      text: ' / ${item.target}',
                                      style: textStyle(
                                        fontSize: AchievementTileMetrics
                                            .footerFontSize,
                                        fontWeight: FontWeight.w600,
                                        height:
                                            AchievementTileMetrics.lineHeight,
                                        color: AppColors.mutedGray,
                                      ),
                                    ),
                                  ],
                                ),
                                textAlign: TextAlign.center,
                              ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

String _formatAchievementDate(DateTime date, bool en) {
  const monthsEn = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  const monthsTh = [
    'ม.ค.',
    'ก.พ.',
    'มี.ค.',
    'เม.ย.',
    'พ.ค.',
    'มิ.ย.',
    'ก.ค.',
    'ส.ค.',
    'ก.ย.',
    'ต.ค.',
    'พ.ย.',
    'ธ.ค.',
  ];
  if (en) {
    return '${monthsEn[date.month - 1]} ${date.day}, ${date.year}';
  }
  return '${date.day} ${monthsTh[date.month - 1]} ${date.year}';
}

class _AchievementDetailSheet extends ConsumerStatefulWidget {
  const _AchievementDetailSheet({
    required this.item,
    required this.locale,
    required this.textStyle,
  });

  final Achievement item;
  final ContentLocale locale;
  final TextStyle Function({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
  }) textStyle;

  @override
  ConsumerState<_AchievementDetailSheet> createState() =>
      _AchievementDetailSheetState();
}

class _AchievementDetailSheetState
    extends ConsumerState<_AchievementDetailSheet> {
  late bool _claimed = widget.item.isClaimed;
  bool _claiming = false;
  bool _showConfetti = false;
  final AudioPlayer _sfxPlayer = AudioPlayer();

  @override
  void dispose() {
    unawaited(_sfxPlayer.dispose());
    super.dispose();
  }

  Future<void> _playClaimSfx() async {
    try {
      await _sfxPlayer.setReleaseMode(ReleaseMode.release);
      await _sfxPlayer.play(
        AssetSource('audio/vocab_drill_success.mp3'),
        volume: 0.9,
      );
    } catch (e) {
      debugPrint('Claim reward SFX failed: $e');
    }
  }

  Future<void> _claim() async {
    setState(() => _claiming = true);
    try {
      final result = await ref
          .read(achievementRepositoryProvider)
          .claimReward(widget.item.achievementId);
      ref.invalidate(achievementsProvider);
      ref.invalidate(outfitsProvider);
      ref.invalidate(userProfileProvider);
      if (!mounted) return;
      setState(() {
        _claiming = false;
        _claimed = true;
        _showConfetti = result.outfit != null;
      });
      unawaited(_playClaimSfx());
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ContentLocaleResolver.achievementClaimSuccess(widget.locale),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _claiming = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ContentLocaleResolver.achievementClaimFailed(widget.locale),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final locale = widget.locale;
    final textStyle = widget.textStyle;
    final en = ContentLocaleResolver.isEnglish(locale);
    final title = en ? item.titleEn : item.titleTh;
    final description = en ? item.descriptionEn : item.descriptionTh;
    final dateText = item.unlockedAt == null
        ? null
        : _formatAchievementDate(item.unlockedAt!, en);
    final reward = item.reward;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.cardBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 20),
                  AchievementBadge(
                    achievement: item,
                    size: AchievementBadge.boxFor(78),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: textStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.charcoal,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    description,
                    textAlign: TextAlign.center,
                    style: textStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.mutedGray,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (reward != null) ...[
                    _RewardRow(
                      reward: reward,
                      locale: locale,
                      textStyle: textStyle,
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (item.isUnlocked && dateText != null)
                    Text(
                      ContentLocaleResolver.achievementUnlockedOn(
                          locale, dateText),
                      style: textStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.missionCompletedGreen,
                      ),
                    )
                  else ...[
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: ContentLocaleResolver.isEnglish(locale)
                                ? 'Progress '
                                : 'ความคืบหน้า ',
                          ),
                          TextSpan(
                            text: '${item.progress}',
                            style: TextStyle(
                              color: item.progress > 0
                                  ? AchievementBadge.colorForCategory(
                                      item.category,
                                    )
                                  : AppColors.mutedGray,
                            ),
                          ),
                          TextSpan(text: ' / ${item.target}'),
                        ],
                      ),
                      style: textStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.mutedGray,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: item.progressFraction,
                        minHeight: 8,
                        backgroundColor: AppColors.skillTrack,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AchievementBadge.colorForCategory(item.category),
                        ),
                      ),
                    ),
                  ],
                  if (reward != null) ...[
                    const SizedBox(height: 14),
                    _ClaimButton(
                      locale: locale,
                      textStyle: textStyle,
                      claimed: _claimed,
                      claiming: _claiming,
                      enabled: item.isUnlocked && !_claimed,
                      onPressed: _claim,
                    ),
                  ],
                ],
              ),
            ),
            if (_showConfetti)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 240,
                child: IgnorePointer(
                  child: Lottie.asset(
                    'assets/lottie/intro_result_confetti.lottie',
                    repeat: false,
                    fit: BoxFit.fitWidth,
                    alignment: Alignment.topCenter,
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox.shrink(),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RewardRow extends StatelessWidget {
  const _RewardRow({
    required this.reward,
    required this.locale,
    required this.textStyle,
  });

  final AchievementReward reward;
  final ContentLocale locale;
  final TextStyle Function({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
  }) textStyle;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final cards = <Widget>[
      if (reward.seeds > 0)
        _RewardCard(
          asset: 'assets/images/home/gem_icon.webp',
          label: '+${reward.seeds}',
          accent: AppColors.achievementSkill,
          textStyle: textStyle,
        ),
      if (reward.bananas > 0)
        _RewardCard(
          asset: 'assets/images/home/banana_icon.webp',
          label: '+${reward.bananas}',
          accent: AppColors.bananaYellow,
          textStyle: textStyle,
        ),
      if (reward.hasOutfit)
        _RewardCard(
          asset: outfitAssetFor(reward.outfitIconKey),
          icon: Icons.checkroom_rounded,
          accent: AppColors.achievementSpeaking,
          label: (en ? reward.outfitNameEn : reward.outfitNameTh) ?? '',
          textStyle: textStyle,
        ),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.creamBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            ContentLocaleResolver.achievementRewardLabel(locale),
            style: textStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.mutedGray,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 12, runSpacing: 12, children: cards),
        ],
      ),
    );
  }
}

/// Small inventory-style reward card (icon on top, amount or name below).
class _RewardCard extends StatelessWidget {
  const _RewardCard({
    this.icon,
    this.asset,
    required this.accent,
    required this.label,
    required this.textStyle,
  });

  final IconData? icon;
  final String? asset;
  final Color accent;
  final String label;
  final TextStyle Function({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
  }) textStyle;

  static const _border = Color(0xFFEAEAEA);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 88,
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: asset != null
                ? Image.asset(asset!, fit: BoxFit.contain)
                : Icon(icon ?? Icons.card_giftcard_rounded,
                    size: 28, color: accent),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.charcoal,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}

class _ClaimButton extends StatelessWidget {
  const _ClaimButton({
    required this.locale,
    required this.textStyle,
    required this.claimed,
    required this.claiming,
    required this.enabled,
    required this.onPressed,
  });

  final ContentLocale locale;
  final TextStyle Function({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
  }) textStyle;
  final bool claimed;
  final bool claiming;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    if (claimed) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.check_circle_rounded,
            size: 18,
            color: AppColors.missionCompletedGreen,
          ),
          const SizedBox(width: 6),
          Text(
            ContentLocaleResolver.achievementClaimedLabel(locale),
            style: textStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.missionCompletedGreen,
            ),
          ),
        ],
      );
    }

    if (!enabled) {
      return Text(
        ContentLocaleResolver.achievementClaimLockedLabel(locale),
        textAlign: TextAlign.center,
        style: textStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.mutedGray,
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: claiming ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.bananaYellow,
          disabledBackgroundColor: AppColors.bananaYellow.withValues(
            alpha: 0.6,
          ),
          foregroundColor: AppColors.charcoal,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: claiming
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.charcoal,
                ),
              )
            : Text(
                ContentLocaleResolver.achievementClaimLabel(locale),
                style: textStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.charcoal,
                ),
              ),
      ),
    );
  }
}
