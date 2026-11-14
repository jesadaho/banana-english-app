import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../domain/user_level.dart';
import 'level_test_confirm_sheet.dart';
import 'perfect_stars_card.dart';
import 'placement_rank_chip.dart';
import 'rewards_collection_section.dart';

class JourneyProfileCard extends ConsumerWidget {
  const JourneyProfileCard({
    super.key,
    required this.levelProgress,
    required this.locale,
  });

  final UserLevelProgress levelProgress;
  final ContentLocale locale;

  /// Height of the avatar area at the top of the card (Me overlays its
  /// "edit profile" chip at the bottom of it).
  static double heroHeightOf(BuildContext context) =>
      AppBreakpoints.isCompact(context) ? 132.0 : 146.0;

  static const _cardCream = Color(0xFFFFF6E0);
  static const _trackCream = Color(0xFFE8D7A8);
  static const _inkBrown = Color(0xFF5D4037);

  static String _formatXp(int value) {
    final s = value.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final compact = AppBreakpoints.isCompact(context);
    final en = ContentLocaleResolver.isEnglish(locale);
    final xpIn = _formatXp(levelProgress.xpInLevel);
    final xpReq = _formatXp(levelProgress.xpRequired);
    final band =
        ref.watch(userProfileProvider).valueOrNull?.placementPublicResult;
    final heroHeight = heroHeightOf(context);
    final hexSize = compact ? 106.0 : 118.0;
    const radius = 24.0;

    return Container(
      decoration: BoxDecoration(
        color: _cardCream,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.10),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: Image.asset(
                'assets/images/journey_hero_bg.webp',
                fit: BoxFit.cover,
                alignment: Alignment.center,
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: heroHeight,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(radius),
              ),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: UserAvatar(
                  size: compact ? 124 : 139,
                  circular: false,
                  borderWidth: 0,
                  showShadow: false,
                  backgroundColor: Colors.transparent,
                ),
              ),
            ),
          ),
          Column(
            children: [
              SizedBox(height: heroHeight),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  compact ? 10 : 12,
                  0,
                  compact ? 10 : 12,
                  compact ? 10 : 12,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                    child: ColoredBox(
                      color: Colors.white.withValues(alpha: 0.48),
                      child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      compact ? 12 : 14,
                      compact ? 14 : 16,
                      compact ? 12 : 14,
                      compact ? 12 : 14,
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Text(
                              'Lv. ${levelProgress.level}',
                              style: AppTheme.latin(
                                fontSize: compact ? 14 : 15,
                                fontWeight: FontWeight.w800,
                                color: _inkBrown,
                              ),
                            ),
                            const Spacer(),
                            Text.rich(
                              TextSpan(
                                style: AppTheme.latin(
                                  fontSize: compact ? 13 : 14,
                                  fontWeight: FontWeight.w700,
                                  color: _inkBrown,
                                ),
                                children: [
                                  TextSpan(text: xpIn),
                                  TextSpan(
                                    text: ' / $xpReq XP',
                                    style: AppTheme.latin(
                                      fontSize: compact ? 13 : 14,
                                      fontWeight: FontWeight.w600,
                                      color: _inkBrown.withValues(alpha: 0.7),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: levelProgress.progressFraction,
                            minHeight: 8,
                            backgroundColor: _trackCream,
                            valueColor: const AlwaysStoppedAnimation(
                              AppColors.journeyProgress,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _HeroAction(
                                filled: true,
                                icon: Icons.school_rounded,
                                label: ContentLocaleResolver.takeTestCta(locale),
                                english: en,
                                compact: compact,
                                onTap: () {
                                  AppHaptics.selection();
                                  showLevelTestConfirmSheet(context, ref);
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _HeroAction(
                                filled: false,
                                icon: Icons.card_giftcard_rounded,
                                label:
                                    ContentLocaleResolver.collectiblesCta(locale),
                                english: en,
                                compact: compact,
                                onTap: () {
                                  AppHaptics.selection();
                                  showRewardsCollectionSheet(context, locale);
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            left: compact ? 8 : 10,
            top: compact ? 6 : 8,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _LevelBadge(
                  label: band?.trim().isNotEmpty == true ? band! : '?',
                  size: hexSize,
                ),
                Transform.translate(
                  offset: const Offset(0, -12),
                  child: PlacementRankChip(locale: locale, compact: compact),
                ),
              ],
            ),
          ),
          Positioned(
            right: compact ? 10 : 12,
            top: compact ? 10 : 12,
            child: const PerfectStarsBadge(),
          ),
        ],
      ),
    );
  }
}

class _HeroAction extends StatelessWidget {
  const _HeroAction({
    required this.filled,
    required this.icon,
    required this.label,
    required this.english,
    required this.compact,
    required this.onTap,
  });

  final bool filled;
  final IconData icon;
  final String label;
  final bool english;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textStyle = english ? AppTheme.latin : AppTheme.thai;
    return Material(
      color: filled ? AppColors.bananaYellow : Colors.white,
      elevation: filled ? 0 : 2,
      shadowColor: AppColors.charcoal.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(99),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Container(
          height: compact ? 40 : 44,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: compact ? 18 : 20,
                color: JourneyProfileCard._inkBrown,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: textStyle(
                    fontSize: compact ? 13 : 14,
                    fontWeight: FontWeight.w800,
                    color: JourneyProfileCard._inkBrown,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: JourneyProfileCard._inkBrown,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LevelBadge extends StatelessWidget {
  const _LevelBadge({required this.label, required this.size});

  final String label;
  final double size;

  static const _assets = <String, String>{
    'Seed': 'assets/images/journey/level_badge_seed.webp',
    'Seed+': 'assets/images/journey/level_badge_seed_plus.webp',
    // Placement v3.0 splits Seed into Seed / Seed+ / Seed++.
    'Seed++': 'assets/images/journey/level_badge_seed_plus_plus.webp',
    'A1': 'assets/images/journey/level_badge_a1.webp',
    'A1+': 'assets/images/journey/level_badge_a1_plus.webp',
    'A2': 'assets/images/journey/level_badge_a2.webp',
    'A2+': 'assets/images/journey/level_badge_a2_plus.webp',
    'B1': 'assets/images/journey/level_badge_b1.webp',
  };

  @override
  Widget build(BuildContext context) {
    final asset = _assets[label] ?? _assets['Seed']!;
    return Image.asset(
      asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      isAntiAlias: true,
    );
  }
}
