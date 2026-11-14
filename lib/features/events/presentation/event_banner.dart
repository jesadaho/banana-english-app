import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/catalog_avatar.dart';
import '../../games/domain/game_catalog.dart';
import '../data/events_repository.dart';
import '../domain/event_models.dart';

class EventBannerCard extends StatelessWidget {
  const EventBannerCard({
    super.key,
    required this.event,
    required this.english,
    this.compact = false,
  });

  final ActiveEvent event;
  final bool english;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final textStyle = english ? AppTheme.latin : AppTheme.thai;
    // `|` marks the highlighted line on the Games tab banner; plain here.
    final headline = event
        .headlineFor(english: english)
        .replaceAll(RegExp(r'\s*\|\s*'), ' ');
    final image = event.bannerImageUrl;
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          final route = event.ctaRoute;
          if (route != null && route.isNotEmpty) context.push(route);
        },
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (image != null && image.isNotEmpty)
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(18)),
                  child: AspectRatio(
                    aspectRatio: compact ? 3 : 2,
                    child: Image(
                      image: CachedNetworkImageProvider(image),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      english ? 'EVENT' : 'อีเวนต์',
                      style: AppTheme.latin(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFFE67E22),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      headline,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.headingBrown,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _rewardSummary(event, english),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textStyle(
                        fontSize: 12,
                        color: AppColors.mutedGray,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ActiveEventBanners extends ConsumerWidget {
  const ActiveEventBanners({
    super.key,
    this.gameKey,
    this.onOpenBoard,
    this.onPlay,
  });

  final String? gameKey;

  /// In-game hubs: opens that game's leaderboard on the Event tab.
  final VoidCallback? onOpenBoard;

  /// In-game hubs: starts the event's scored mode (used before a rank exists).
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final english = ContentLocaleResolver.isEnglish(locale);
    final async = ref.watch(activeEventsProvider);
    // Games tab: hold the banner's space with a skeleton on the first load,
    // so the grid doesn't jump down when the banner arrives.
    if (gameKey == null && async.isLoading && !async.hasValue) {
      return const Padding(
        padding: EdgeInsets.only(bottom: 10),
        child: EventBannerSkeleton(),
      );
    }
    final events = async.valueOrNull ?? const [];
    final visible = gameKey == null
        ? events
        : events.where((event) => event.gameKey == gameKey).toList();
    if (visible.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        for (final event in visible) ...[
          // Games tab: art banner with text on top. In-game hubs keep the card.
          if (gameKey == null)
            GamesEventBanner(event: event, english: english)
          else
            EventStrip(
              event: event,
              english: english,
              onOpenBoard: onOpenBoard,
              onPlay: onPlay,
            ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

String _rewardSummary(ActiveEvent event, bool english) {
  if (event.rewardTiers.isEmpty) {
    return english ? 'Limited-time event' : 'อีเวนต์มีกำหนดเวลา';
  }
  final top = event.rewardTiers.first;
  return english
      ? 'Rewards from ${top.rankLabel(english: true)}'
      : 'รางวัลตั้งแต่ ${top.rankLabel(english: false)}';
}


/// Games tab: placeholder in the banner's exact shape (3:1, radius 18) while
/// events load.
class EventBannerSkeleton extends StatefulWidget {
  const EventBannerSkeleton({super.key});

  @override
  State<EventBannerSkeleton> createState() => _EventBannerSkeletonState();
}

class _EventBannerSkeletonState extends State<EventBannerSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _c.stop();
      _c.value = 1;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _bar(double w, double h, {double r = 6}) => Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
          color: const Color(0xFFF7F1E8),
          borderRadius: BorderRadius.circular(r),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading event',
      child: ExcludeSemantics(
        child: FadeTransition(
          opacity: Tween(begin: 0.5, end: 1.0).animate(
            CurvedAnimation(parent: _c, curve: Curves.easeInOut),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: AspectRatio(
              aspectRatio: 3,
              child: ColoredBox(
                color: const Color(0xFFEFE7DC),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _bar(84, 14, r: 99),
                      const SizedBox(height: 10),
                      _bar(150, 13),
                      const SizedBox(height: 6),
                      _bar(110, 13),
                      const Spacer(),
                      _bar(72, 26, r: 99),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Over the banner's theme colour while the art downloads.
class _ArtLoadingPulse extends StatefulWidget {
  const _ArtLoadingPulse();

  @override
  State<_ArtLoadingPulse> createState() => _ArtLoadingPulseState();
}

class _ArtLoadingPulseState extends State<_ArtLoadingPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: Tween(begin: 0.0, end: 0.18).animate(_c),
        child: const ColoredBox(color: Colors.white),
      );
}

/// Games tab event banner (3:1 art, text laid over the left side).
///
/// Layout: event name + days-left chip · 2-line headline · Play button ·
/// game icon bottom-right. Text stays in the app (not baked into the art) so
/// it can be translated and edited without new artwork.
///
/// Headline: write `First line | Highlighted line` in the admin; the part
/// after `|` turns yellow.
class GamesEventBanner extends StatelessWidget {
  const GamesEventBanner({
    super.key,
    required this.event,
    required this.english,
  });

  final ActiveEvent event;
  final bool english;


  String? _gameRoute() {
    final id = catalogIdForEventGame(event.gameKey);
    if (id == null) return null;
    for (final g in GameCatalog.all) {
      if (g.id == id) return g.route;
    }
    return null;
  }

  String? _gameIcon() {
    final id = catalogIdForEventGame(event.gameKey);
    if (id == null) return null;
    for (final g in GameCatalog.all) {
      if (g.id == id) return g.iconAsset;
    }
    return null;
  }

  String _daysLeft() => eventDaysLeft(event, english);

  void _open(BuildContext context) {
    final route = (event.ctaRoute != null && event.ctaRoute!.isNotEmpty)
        ? event.ctaRoute
        : _gameRoute();
    if (route != null) context.push(route);
  }

  @override
  Widget build(BuildContext context) {
    final textStyle = english ? AppTheme.latin : AppTheme.thai;
    final headline = event.headlineFor(english: english);
    final parts = headline.split('|');
    final first = parts.first.trim();
    final second = parts.length > 1 ? parts.sublist(1).join('|').trim() : '';
    final image = event.bannerImageUrl;
    final icon = _gameIcon();
    final theme = EventTheme.of(event);
    final onShade = theme.onShade;

    return Semantics(
      button: true,
      label: '${event.name}. ${headline.replaceAll('|', ' ')}',
      child: GestureDetector(
        onTap: () => _open(context),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: theme.base.withValues(alpha: 0.18),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: AspectRatio(
              aspectRatio: 3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: theme.base),
                  if (image != null && image.isNotEmpty)
                    Image(
                      // Disk-cached: the banner shows instantly on reopen.
                      image: CachedNetworkImageProvider(image),
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                      // Art still downloading: soft pulse over the theme colour.
                      frameBuilder: (context, child, frame, sync) =>
                          frame == null && !sync
                              ? const _ArtLoadingPulse()
                              : child,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  // Readable text on any art: soft shade on the left only.
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          theme.shade.withValues(alpha: 0.78),
                          theme.shade.withValues(alpha: 0.45),
                          theme.shade.withValues(alpha: 0),
                        ],
                        stops: const [0, 0.45, 0.62],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 0, 10),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: 0.6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Row(
                              children: [
                                Text(
                                  event.name.toUpperCase(),
                                  style: AppTheme.latin(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: theme.accent,
                                  ).copyWith(letterSpacing: 0.4),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: onShade.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    _daysLeft(),
                                    style: textStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: onShade,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text.rich(
                            TextSpan(
                              text: first,
                              children: [
                                if (second.isNotEmpty) ...[
                                  const TextSpan(text: '\n'),
                                  TextSpan(
                                    text: second,
                                    style: TextStyle(color: theme.accent),
                                  ),
                                ],
                              ],
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: onShade,
                              height: 1.15,
                            ).copyWith(
                              shadows: theme.lightShade
                                  ? null
                                  : const [
                                      Shadow(
                                        color: Color(0x80000028),
                                        blurRadius: 6,
                                      ),
                                    ],
                            ),
                          ),
                          const SizedBox(height: 7),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: theme.accent,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              english ? 'Play →' : 'เล่นเลย →',
                              style: textStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: theme.onAccent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (icon != null)
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.white, width: 1.5),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x59000000),
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.asset(icon, fit: BoxFit.cover),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String eventDaysLeft(ActiveEvent event, bool english) {
  final left = event.endsAt.difference(DateTime.now());
  final days = (left.inHours / 24).ceil();
  if (left.isNegative) return english ? 'Ended' : 'จบแล้ว';
  if (days <= 1) {
    return english ? 'Last day' : 'วันสุดท้าย';
  }
  return english ? '$days days left' : 'เหลือ $days วัน';
}

/// Compact event row for a game's own intro screen: reward avatar, event
/// name + days left, headline, and the player's event rank. The art banner
/// already sold the event on the Games tab; here we only remind and rank.
class EventStrip extends ConsumerWidget {
  const EventStrip({
    super.key,
    required this.event,
    required this.english,
    this.onOpenBoard,
    this.onPlay,
  });

  final ActiveEvent event;
  final bool english;

  /// Ranked players: see where they stand.
  final VoidCallback? onOpenBoard;

  /// Not on the board yet: the pill says Play and starts a scored run.
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textStyle = english ? AppTheme.latin : AppTheme.thai;
    final headline = event
        .headlineFor(english: english)
        .replaceAll(RegExp(r'\s*\|\s*'), ' ');
    final tiers = [...event.rewardTiers]
      ..sort((a, b) => a.rankFrom.compareTo(b.rankFrom));
    final tier = tiers.isEmpty ? null : tiers.first;
    final rank =
        ref.watch(eventLeaderboardProvider(event.id)).valueOrNull?.me?.rank;
    final ranked = rank != null && rank > 0;
    final rankLabel = ranked ? '#$rank' : (english ? 'Play' : 'เล่นเลย');
    // Before a first score there's nothing to see on the board: play instead.
    final onTap = ranked ? onOpenBoard : (onPlay ?? onOpenBoard);

    final cover = event.bannerImageUrl;
    final theme = EventTheme.of(event);
    final onBase = theme.onBase;
    return Material(
      color: theme.base,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          image: cover != null && cover.isNotEmpty
              ? DecorationImage(
                  image: CachedNetworkImageProvider(cover),
                  fit: BoxFit.cover,
                  // Left of the art: lanterns and water, away from the hero
                  // character that the reward avatar already shows.
                  alignment: const Alignment(-0.7, 0),
                  colorFilter: ColorFilter.mode(
                    theme.base.withValues(alpha: 0.6),
                    BlendMode.srcOver,
                  ),
                  onError: (_, __) {},
                )
              : null,
        ),
        child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
          child: Row(
            children: [
              if (tier != null) ...[
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: onBase.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: CatalogAvatar(
                    avatarId: tier.avatarId,
                    size: 44,
                    imageUrl: tier.avatarImageUrl,
                    imageBgColor: tier.avatarBgColor,
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${event.name.toUpperCase()} · ${eventDaysLeft(event, english)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.latin(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: theme.accent,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      headline,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: onBase,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: theme.accent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      rankLabel,
                      style: textStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: theme.onAccent,
                      ),
                    ),
                    Icon(
                      ranked
                          ? Icons.chevron_right_rounded
                          : Icons.play_arrow_rounded,
                      size: 16,
                      color: theme.onAccent,
                    ),
                  ],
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

/// Per-event colors from admin, with the original navy/gold as defaults.
/// Text on each color flips between white and charcoal by luminance, so a
/// light theme (Songkran blue, Valentine pink) stays readable.
class EventTheme {
  const EventTheme({required this.base, required this.accent, required this.shade});

  factory EventTheme.of(ActiveEvent event) {
    final base = parseHexColor(event.themeColor);
    return EventTheme(
      base: base ?? const Color(0xFF1E2550),
      shade: base ?? const Color(0xFF0E143C),
      accent: parseHexColor(event.accentColor) ?? const Color(0xFFFFD84D),
    );
  }

  /// Strip background, banner fallback and shadow tint.
  final Color base;

  /// Left-side shade over the banner art (darker navy by default).
  final Color shade;

  final Color accent;

  Color get onBase => _onColor(base);
  Color get onShade => _onColor(shade);
  Color get onAccent => _onColor(accent);
  bool get lightShade => shade.computeLuminance() > 0.5;

  static Color _onColor(Color color) =>
      color.computeLuminance() > 0.5 ? AppColors.charcoal : Colors.white;
}
