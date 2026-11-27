import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/feedback/app_haptics.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page_header.dart';
import '../../main_shell/presentation/main_tab_currency.dart';
import '../../subscription/subscription_access.dart';
import '../../membership/presentation/membership_routes.dart';
import '../../../domain/entities/entities.dart';
import '../../events/data/events_repository.dart';
import '../../events/domain/event_models.dart';
import '../../events/presentation/event_banner.dart';
import '../domain/game_catalog.dart';
import '../domain/seen_new_games.dart';
import 'games_above_course_card.dart';

/// Main-shell Games tab: 2-column grid of speak mini-games.
class GamesScreen extends ConsumerWidget {
  const GamesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final profile = ref.watch(homeProfileProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final games = GameCatalog.all;
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final hPad = AppPageHeaderMetrics.horizontalPaddingOf(context);
    // Remote Config `games_grid_columns`: 2 (big) or 3 (compact, default).
    final columns =
        ref.watch(featureFlagsProvider).valueOrNull?.gamesGridColumns ?? 3;
    final compact = columns == 3;
    final newBadges = ref.watch(seenNewGamesProvider);
    final newShown = [
      for (final game in games)
        if (game.isNew && game.enabled && newBadges.shows(game.id)) game.id,
    ];
    if (newShown.isNotEmpty) {
      // Start each badge's 3-day clock after the frame (no state change in build).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(seenNewGamesProvider.notifier).markShown(newShown);
      });
    }
    // Gold PRO styling is an upsell cue: only free users see it.
    final isFree =
        ref.watch(effectiveSubscriptionProvider).tier == SubscriptionTier.free;
    final eventKeys = {
      for (final event in ref.watch(activeEventsProvider).valueOrNull ??
          const <ActiveEvent>[])
        if (catalogIdForEventGame(event.gameKey) != null)
          catalogIdForEventGame(event.gameKey)!,
    };

    return ColoredBox(
      color: AppColors.creamBackground,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: AppPageHeaderMetrics.pagePaddingOf(
                context,
              ).copyWith(bottom: AppSpacing.sm),
              child: AppPageHeader.title(
                locale: locale,
                title: ContentLocaleResolver.navGames(locale),
                subtitle: ContentLocaleResolver.gamesSubtitle(locale),
                bananaBalance: profile.bananaBalance,
                bananaSeedBalance: profile.bananaSeedBalance,
                subscription: ref.watch(effectiveSubscriptionProvider),
                onBananaTap: () => openMainTabBananaSheet(context),
                onSeedTap: () => openMainTabSeedSheet(context),
              ),
            ),
            // Course card, event banner and grid share one scroll view so the
            // banner scrolls away instead of pinning a third of the screen.
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: hPad),
                    sliver: SliverToBoxAdapter(
                      // A2 / B1 Level Test results land here: say why, once.
                      child: GamesAboveCourseCard(english: en),
                    ),
                  ),
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(hPad, AppSpacing.sm, hPad, 0),
                    sliver: const SliverToBoxAdapter(
                      child: ActiveEventBanners(),
                    ),
                  ),
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      hPad,
                      AppSpacing.sm,
                      hPad,
                      AppSpacing.xxl,
                    ),
                    sliver: SliverGrid.builder(
                      // Icon, name, difficulty (no blurb): details live in
                      // each game's intro.
                      gridDelegate: compact
                          // 3 across: app-grid feel, icons in scale with the
                          // rest of the app. Name ≤ 2 lines, stars only.
                          ? const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 10,
                              // Icon + 2-line title + difficulty stars.
                              mainAxisExtent: 156,
                            )
                          // 2 across: big icons, name + difficulty pill.
                          // Extra gap so card shadows aren't cropped.
                          : const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: 16,
                              crossAxisSpacing: 14,
                              mainAxisExtent: 200,
                            ),
                      itemCount: games.length,
                      itemBuilder: (context, index) {
                        final game = games[index];
                        return _GameGridTile(
                          game: game,
                          english: en,
                          textStyle: textStyle,
                          compact: compact,
                          proLocked: isFree && game.requiresPro,
                          hasEvent: eventKeys.contains(game.id),
                          showNew: newShown.contains(game.id),
                          onTap: () async {
                            if (!game.enabled) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ContentLocaleResolver.settingsComingSoon(
                                      locale,
                                    ),
                                  ),
                                  behavior: SnackBarBehavior.floating,
                                  duration: const Duration(seconds: 1),
                                ),
                              );
                              return;
                            }
                            if (game.requiresPro) {
                              if (ref.read(subscriptionDebugOverrideProvider) ==
                                  null) {
                                try {
                                  await ref.read(userProfileProvider.future);
                                } catch (_) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(en
                                            ? 'Could not check your plan. Please try again.'
                                            : 'ตรวจสอบแพ็กเกจไม่ได้ ลองอีกครั้งนะ'),
                                      ),
                                    );
                                  }
                                  return;
                                }
                                if (!context.mounted) return;
                              }
                              if (ref
                                      .read(effectiveSubscriptionProvider)
                                      .tier ==
                                  SubscriptionTier.free) {
                                context.push(
                                  MembershipRoutes.plansFor(proMax: false),
                                );
                                return;
                              }
                            }
                            ref
                                .read(seenNewGamesProvider.notifier)
                                .markTapped(game.id);
                            context.push(game.route);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Two-column tile: icon, title, short blurb, difficulty.
class _GameGridTile extends StatefulWidget {
  const _GameGridTile({
    required this.game,
    required this.english,
    required this.textStyle,
    required this.onTap,
    this.compact = true,
    this.proLocked = false,
    this.hasEvent = false,
    this.showNew = false,
  });

  /// 3-column tile (small icon, 2-line name, stars only).
  final bool compact;

  /// Pro game seen by a free user: gold frame + PRO pill.
  final bool proLocked;
  final GameCatalogItem game;
  final bool english;
  final TextStyle Function({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
  }) textStyle;
  final VoidCallback onTap;
  final bool hasEvent;

  /// Catalog NEW, until this user first taps the game.
  final bool showNew;

  @override
  State<_GameGridTile> createState() => _GameGridTileState();
}

class _GameGridTileState extends State<_GameGridTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final textStyle = widget.textStyle;
    final english = widget.english;
    final showNew = widget.showNew;
    final hasEvent = widget.hasEvent;
    final enabled = game.enabled;
    final compact = widget.compact;
    final proLocked = widget.proLocked;
    final titleColor = enabled
        ? AppColors.headingBrown
        : AppColors.headingBrown.withValues(alpha: 0.45);

    // Padding keeps the soft shadow inside the grid cell (SliverGrid clips
    // children to the cell; Material also used to clip the same shadow).
    return Padding(
      padding: const EdgeInsets.fromLTRB(1, 0, 1, 6),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 100),
        curve: Curves.easeOut,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppColors.landingBrown.withValues(alpha: 0.06),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onHighlightChanged: (pressed) =>
                  setState(() => _pressed = pressed),
              onTap: () {
                AppHaptics.selection();
                widget.onTap();
              },
              splashColor: AppColors.headingBrown.withValues(alpha: 0.08),
              highlightColor: AppColors.headingBrown.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(20),
              child: Ink(
                decoration: BoxDecoration(
                  color: proLocked
                      ? const Color(0xFFFFFBEB)
                      : AppColors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: proLocked
                        ? const Color(0xFFFFC107)
                        : AppColors.cardBorder,
                    width: proLocked ? (compact ? 2 : 2.5) : 1,
                  ),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Padding(
                      padding: compact
                          ? const EdgeInsets.fromLTRB(6, 12, 6, 8)
                          : const EdgeInsets.fromLTRB(12, 14, 12, 12),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Opacity(
                            opacity: enabled ? 1 : 0.5,
                            child: _GameIcon(
                              iconAsset: game.iconAsset,
                              iconZoom: game.iconZoom,
                              emoji: game.emoji,
                              locked: !enabled,
                              size: compact ? 64 : 100,
                            ),
                          ),
                          if (compact) ...[
                            const SizedBox(height: 6),
                            // Fixed 2-line box so one- and two-line names
                            // keep the stars on the same row.
                            SizedBox(
                              height: 32,
                              child: Center(
                                child: Text(
                                  game.titleFor(english: english),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: textStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: titleColor,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            _DifficultyLevelPill(
                              stars: game.difficultyStars,
                              english: english,
                              textStyle: textStyle,
                              muted: !enabled,
                            ),
                          ] else ...[
                            const SizedBox(height: 10),
                            Text(
                              game.titleFor(english: english),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: textStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: titleColor,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 6),
                            _DifficultyPill(
                              stars: game.difficultyStars,
                              label: game.difficultyLabelFor(english: english),
                              textStyle: textStyle,
                              muted: !enabled,
                            ),
                          ],
                        ],
                      ),
                    ),
                    if ((showNew || hasEvent) && enabled)
                      Positioned(
                        top: compact ? 6 : 10,
                        left: compact ? 6 : 10,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: compact ? 5 : 7,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: hasEvent
                                ? const Color(0xFFE67E22)
                                : const Color(0xFF2ECC71),
                            borderRadius:
                                BorderRadius.circular(compact ? 7 : 8),
                          ),
                          child: Text(
                            hasEvent ? 'EVENT' : 'NEW',
                            style: textStyle(
                              fontSize: compact ? 9 : 11,
                              fontWeight: FontWeight.w800,
                              color: AppColors.white,
                            ),
                          ),
                        ),
                      ),
                    if (!enabled)
                      Positioned(
                        top: compact ? 8 : 10,
                        right: compact ? 8 : 10,
                        child: Icon(
                          Icons.lock_rounded,
                          size: compact ? 14 : 16,
                          color: AppColors.mutedGray,
                        ),
                      ),
                    if (enabled && proLocked)
                      Positioned(
                        top: compact ? 6 : 10,
                        right: compact ? 6 : 10,
                        child: Semantics(
                          label: english ? 'Pro game' : 'เกมสำหรับ Pro',
                          child: Container(
                            height: compact ? 20 : 24,
                            padding: EdgeInsets.symmetric(
                              horizontal: compact ? 6 : 9,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFFFFD54F), Color(0xFFFFB300)],
                              ),
                              borderRadius: BorderRadius.circular(99),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x26000000),
                                  blurRadius: 6,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CustomPaint(
                                  size: Size(compact ? 11 : 13, compact ? 11 : 13),
                                  painter: _ProCrownPainter(),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'PRO',
                                  style: AppTheme.latin(
                                    fontSize: compact ? 10 : 11,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.5,
                                    color: const Color(0xFF5D4037),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProCrownPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 17, size.height / 16);
    final paint = Paint()
      ..color = const Color(0xFF5D4037)
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(1.8, 5.5)
      ..quadraticBezierTo(1.6, 4.6, 2.5, 4.9)
      ..lineTo(5, 7.5)
      ..lineTo(7.7, 2.6)
      ..quadraticBezierTo(8.5, 1.2, 9.3, 2.6)
      ..lineTo(12, 7.5)
      ..lineTo(14.5, 4.9)
      ..quadraticBezierTo(15.4, 4.6, 15.2, 5.5)
      ..lineTo(14, 12.3)
      ..quadraticBezierTo(13.9, 13, 13.3, 13)
      ..lineTo(3.7, 13)
      ..quadraticBezierTo(3.1, 13, 3, 12.3)
      ..close();
    canvas.drawPath(path, paint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(3, 14, 11, 1.5),
        const Radius.circular(0.75),
      ),
      paint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GameIcon extends StatelessWidget {
  const _GameIcon({
    required this.iconAsset,
    required this.emoji,
    required this.locked,
    this.iconZoom = 1.08,
    this.size = 72,
  });

  final String? iconAsset;
  final double iconZoom;
  final String? emoji;
  final bool locked;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: AppColors.landingBrown.withValues(alpha: 0.10),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Opaque fill kills any residual edge fringe from assets.
              const ColoredBox(color: AppColors.white),
              if (iconAsset != null)
                // Zoom > 1 crops past a dark squircle rim so ClipRRect
                // edge is solid icon-fill. Edge-to-edge assets stay at 1.0.
                Transform.scale(
                  scale: iconZoom,
                  child: Image.asset(
                    iconAsset!,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    filterQuality: FilterQuality.medium,
                    gaplessPlayback: true,
                    errorBuilder: (_, __, ___) => ColoredBox(
                      color: AppColors.introResultBg,
                      child: Center(
                        child: Text(emoji ?? '🎮', style: AppTheme.emoji(32)),
                      ),
                    ),
                  ),
                )
              else
                ColoredBox(
                  color: AppColors.introResultBg,
                  child: Center(
                    child: Text(emoji ?? '🎮', style: AppTheme.emoji(32)),
                  ),
                ),
              if (locked) const ColoredBox(color: Color(0x55000000)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small cream pill: ★ count + label (ง่ายมาก / ง่าย / ปานกลาง / ท้าทาย).
class _DifficultyPill extends StatelessWidget {
  const _DifficultyPill({
    required this.stars,
    required this.label,
    required this.textStyle,
    this.muted = false,
  });

  final int stars;
  final String label;
  final TextStyle Function({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
  }) textStyle;
  final bool muted;

  static const _star = Color(0xFFFFC107);

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: muted ? 0.5 : 1,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8E1),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '★' * stars.clamp(1, 3),
              style: const TextStyle(fontSize: 11, color: _star, height: 1.2),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: textStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.mutedGray,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 3-column tiles: one short coloured word instead of ★★☆, so the level
/// reads at a glance (stars alone looked like a rating).
class _DifficultyLevelPill extends StatelessWidget {
  const _DifficultyLevelPill({
    required this.stars,
    required this.english,
    required this.textStyle,
    this.muted = false,
  });

  final int stars;
  final bool english;
  final TextStyle Function({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
  }) textStyle;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final n = stars.clamp(1, 3);
    final (label, bg, fg) = switch (n) {
      1 => (english ? 'Easy' : 'ง่าย', const Color(0xFFE8F5E9), const Color(0xFF2E7D32)),
      2 => (english ? 'Medium' : 'กลาง', const Color(0xFFFFF3E0), const Color(0xFFE65100)),
      _ => (english ? 'Hard' : 'ท้าทาย', const Color(0xFFFCE4EC), const Color(0xFFC2185B)),
    };
    return Opacity(
      opacity: muted ? 0.5 : 1,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          label,
          maxLines: 1,
          style: textStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: fg,
            height: 1.3,
          ),
        ),
      ),
    );
  }
}
