import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/feedback/app_haptics.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page_header.dart';
import '../../../core/widgets/pro_pill.dart';
import '../../membership/presentation/membership_routes.dart';
import '../../main_shell/presentation/main_tab_currency.dart';
import '../../subscription/subscription_access.dart';
import '../clip_analytics.dart';
import '../clips_debug.dart';
import '../clips_access.dart';
import '../data/clips_repository.dart';
import '../domain/clip_models.dart';
import 'clip_mode_sheet.dart';
import 'clips_style.dart';

/// Main-shell Videos tab (design 01 v2): Continue Watching · Popular Now ·
/// Browse by Channel · one rail per category. Filter (level) and search sit
/// in the header; while either is active the rails turn into one result grid.
class ClipsTabScreen extends ConsumerStatefulWidget {
  const ClipsTabScreen({super.key});

  @override
  ConsumerState<ClipsTabScreen> createState() => _ClipsTabScreenState();
}

const _levels = ['all', 'A1', 'A2', 'B1', 'B2'];

/// Videos tab colours: cream (default) or the test black theme
/// (Settings → Debug → Videos: ธีมดำ).
class _Vp {
  const _Vp({
    required this.dark,
    required this.bg,
    required this.card,
    required this.cardBorder,
    required this.title,
    required this.btnBg,
    required this.btnBorder,
    required this.popBg,
    required this.popBorder,
    required this.popTitle,
    required this.skel,
    required this.skelSoft,
  });

  final bool dark;
  final Color bg;
  final Color card;
  final Color cardBorder;
  final Color title;
  final Color btnBg;
  final Color btnBorder;
  final Color popBg;
  final Color popBorder;
  final Color popTitle;
  final Color skel;
  final Color skelSoft;

  static const light = _Vp(
    dark: false,
    bg: AppColors.creamBackground,
    card: Colors.white,
    cardBorder: Color(0xFFE9E2D8),
    title: ClipColors.brown,
    btnBg: Colors.white,
    btnBorder: Color(0xFFE7DEDA),
    popBg: Color(0xFFFFF5DD),
    popBorder: Color(0xFFF0E0BC),
    popTitle: ClipColors.brown,
    skel: Color(0xFFEFE7DC),
    skelSoft: Color(0xFFF5EFE6),
  );

  static const black = _Vp(
    dark: true,
    bg: Color(0xFF0E0E0E),
    card: Color(0xFF202020),
    cardBorder: Color(0xFF383838),
    title: Color(0xFFF5F5F5),
    btnBg: Color(0xFF202020),
    btnBorder: Color(0xFF404040),
    popBg: Color(0xFF191919),
    popBorder: Color(0xFF191919), // same as the band: no gold line
    popTitle: Color(0xFFF6DF80),
    skel: Color(0xFF242424),
    skelSoft: Color(0xFF1B1B1B),
  );

  static _Vp of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_VpScope>()?.vp ?? light;
}

class _VpScope extends InheritedWidget {
  const _VpScope({required this.vp, required super.child});

  final _Vp vp;

  @override
  bool updateShouldNotify(_VpScope old) => old.vp != vp;
}
const _railGap = 9.0;

/// Clips per rail on the Videos tab (more behind "See all").
const _railLimit = 5;

/// Popular Now: a top 10, no "See all".
const _popularLimit = 10;

/// Episode number from `toeic_s1_ep07` / `EP07 …` (else a large sentinel).
int _episodeOrder(ClipCard c) {
  final fromId = RegExp(r'_ep(\d+)$', caseSensitive: false).firstMatch(c.id);
  if (fromId != null) return int.parse(fromId.group(1)!);
  final fromTitle = RegExp(r'^EP(\d+)\b', caseSensitive: false).firstMatch(c.title);
  if (fromTitle != null) return int.parse(fromTitle.group(1)!);
  return 1 << 20;
}

/// TOEIC (and other `*_epNN` series) stay in episode order for browse rails.
List<ClipCard> _sortedByEpisode(List<ClipCard> clips) {
  final out = [...clips]..sort((a, b) => _episodeOrder(a).compareTo(_episodeOrder(b)));
  return out;
}

class _ClipsTabScreenState extends ConsumerState<ClipsTabScreen> {
  String _level = 'all';
  String _query = '';
  bool _searchOpen = false;
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    logClipEvent(ref, ClipEvents.tabViewed);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _openSearch() {
    logClipEvent(ref, ClipEvents.searchOpened);
    setState(() => _searchOpen = true);
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _searchFocus.requestFocus());
  }

  void _closeSearch() {
    final q = _query.trim();
    if (q.isNotEmpty) {
      logClipEvent(ref, ClipEvents.searchUsed, {
        'query': q.toLowerCase(),
        'query_len': q.length,
        'level': _level,
      });
    }
    _searchCtrl.clear();
    _searchFocus.unfocus();
    setState(() {
      _searchOpen = false;
      _query = '';
    });
  }

  void _setLevel(String l) {
    if (_level != l) logClipEvent(ref, ClipEvents.levelFilter, {'level': l});
    setState(() => _level = l);
  }

  bool get _filtering => _level != 'all' || _query.trim().isNotEmpty;

  bool _matches(ClipCard c) {
    if (_level != 'all' && c.level != _level) return false;
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return c.title.toLowerCase().contains(q) || c.titleTh.contains(q);
  }

  Future<void> _open(
    ClipCard clip, {
    required bool english,
    required String section,
    int position = 0,
  }) async {
    AppHaptics.selection();
    final base = {
      ...clipParams(clip),
      'section': section,
      'position': position,
      'searching': _query.isNotEmpty,
      'level_filter': _level,
      'practice_pct': (clip.practiceFraction * 100).round(),
    };
    logClipEvent(ref, ClipEvents.cardClicked, base);
    // Banana Original (Pro): free users go straight to the plans page.
    if (clipNeedsPro(clip, ref.read(effectiveSubscriptionProvider).tier)) {
      logClipEvent(ref, 'clip_pro_paywall', base);
      await context.push(MembershipRoutes.plansFor(proMax: false));
      return;
    }
    final mode = await showClipModeSheet(context, clip: clip, english: english);
    if (!mounted) return;
    if (mode == null) {
      logClipEvent(ref, ClipEvents.modeSheetDismissed, base);
      return;
    }
    logClipEvent(ref, ClipEvents.modeChosen, {...base, 'mode': mode.name});
    await context.push(ClipRoutes.clip(clip.id, mode: mode.name));
    if (mounted) ref.invalidate(clipsHomeProvider);
  }

  void _seeAll({
    required String title,
    required String section,
    required List<ClipCard> clips,
    required bool english,
    bool continueBars = false,
    bool groupByCategory = false,
    List<ClipSection> categoryTitles = const [],
  }) {
    AppHaptics.selection();
    final vp = ref.read(clipsDarkThemeProvider) ? _Vp.black : _Vp.light;
    // Full-screen over the tab shell so the bottom bar is hidden.
    Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(
      builder: (_) => _VpScope(
        vp: vp,
        child: groupByCategory
            ? _ClipGroupedListPage(
                title: title,
                clips: clips,
                english: english,
                categoryTitles: categoryTitles,
                onOpen: (c, i) =>
                    _open(c, english: english, section: section, position: i),
              )
            : _ClipListPage(
                title: title,
                clips: clips,
                english: english,
                continueBars: continueBars,
                onOpen: (c, i) =>
                    _open(c, english: english, section: section, position: i),
              ),
      ),
    ));
  }

  /// Two cards per screen width, the next one peeking when scrolled.
  static double _cardWidth(BuildContext context, double hPad) {
    final available = MediaQuery.sizeOf(context).width - hPad * 2;
    final columns = available >= 520 ? 3 : 2;
    return (available - _railGap * (columns - 1)) / columns;
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final english = ContentLocaleResolver.isEnglish(locale);
    final profile = ref.watch(homeProfileProvider);
    final home = ref.watch(clipsHomeProvider);
    final hPad = AppPageHeaderMetrics.horizontalPaddingOf(context);
    final style = english ? AppTheme.latin : AppTheme.thai;
    final cardW = _cardWidth(context, hPad);
    final vp = ref.watch(clipsDarkThemeProvider) ? _Vp.black : _Vp.light;

    // Rails show the first [limit] clips; the rest are behind "See all"
    // (header link + a "See all" card at the end of the rail).
    Widget rail(
      String section,
      List<ClipCard> clips, {
      bool bars = false,
      bool ranks = false,
      int limit = _railLimit,
      VoidCallback? onSeeAll,
    }) {
      final shown = clips.take(limit).toList();
      final more = onSeeAll != null && clips.length > shown.length;
      return SizedBox(
        height: _PosterCard.heightFor(cardW),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: hPad),
          itemCount: shown.length + (more ? 1 : 0),
          separatorBuilder: (_, __) => const SizedBox(width: _railGap),
          itemBuilder: (context, i) => i == shown.length
              ? _SeeAllCard(
                  width: cardW * 0.62,
                  english: english,
                  count: clips.length,
                  onTap: onSeeAll,
                )
              : _PosterCard(
                  width: cardW,
                  clip: shown[i],
                  progress: bars ? shown[i].continueFraction : null,
                  rank: ranks ? i + 1 : null,
                  onTap: () => _open(shown[i],
                      english: english, section: section, position: i),
                ),
        ),
      );
    }

    List<Widget> group({
      required String title,
      required String section,
      required List<ClipCard> clips,
      bool bars = false,
    }) {
      void seeAll() => _seeAll(
            title: title,
            section: section,
            clips: clips,
            english: english,
            continueBars: bars,
          );
      return [
        SliverToBoxAdapter(
          child: _GroupHead(
            title: title,
            english: english,
            hPad: hPad,
            onSeeAll: clips.length > _railLimit ? seeAll : null,
            count: clips.length,
          ),
        ),
        SliverToBoxAdapter(
          child: rail(section, clips, bars: bars, onSeeAll: seeAll),
        ),
      ];
    }

    // Popular Now: cream band (design A), big
    // rank numbers on the cards, no "See all" (it's a top 10).
    Widget popularBand(List<ClipCard> clips) {
      final title = english ? 'Popular Now' : 'ยอดนิยมตอนนี้';
      return Container(
        margin: const EdgeInsets.only(top: 15),
        padding: const EdgeInsets.only(bottom: 13),
        decoration: BoxDecoration(
          color: vp.popBg,
          border: Border.symmetric(
            horizontal: BorderSide(color: vp.popBorder),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _GroupHead(
              title: title,
              english: english,
              hPad: hPad,
              topGap: 12,
              titleColor: vp.popTitle,
            ),
            rail('popular', clips, ranks: true, limit: _popularLimit),
          ],
        ),
      );
    }

    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _LevelFilterPill(
          level: _level,
          english: english,
          onSelected: _setLevel,
        ),
        const SizedBox(width: 6),
        _RoundIconButton(
          icon: Icons.search_rounded,
          active: _searchOpen || _query.isNotEmpty,
          tooltip: english ? 'Search' : 'ค้นหา',
          onTap: _searchOpen ? _closeSearch : _openSearch,
        ),
      ],
    );

    final page = ColoredBox(
      color: vp.bg,
      child: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(clipsHomeProvider.future),
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: AppPageHeaderMetrics.pagePaddingOf(context)
                    .copyWith(bottom: 4),
                sliver: SliverToBoxAdapter(
                  child: vp.dark
                      ? _BlackHeader(
                          title: english ? 'Videos' : 'วิดีโอ',
                          bananaBalance: profile.bananaBalance,
                          onBananaTap: () => openMainTabBananaSheet(context),
                          actions: actions,
                        )
                      : AppPageHeader.title(
                          locale: locale,
                          title: english ? 'Videos' : 'วิดีโอ',
                          bananaBalance: profile.bananaBalance,
                          bananaSeedBalance: profile.bananaSeedBalance,
                          subscription:
                              ref.watch(effectiveSubscriptionProvider),
                          onBananaTap: () => openMainTabBananaSheet(context),
                          onSeedTap: () => openMainTabSeedSheet(context),
                          trailingAction: actions,
                        ),
                ),
              ),
              SliverToBoxAdapter(
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  alignment: Alignment.topCenter,
                  child: _searchOpen
                      ? Padding(
                          padding: EdgeInsets.fromLTRB(hPad, 6, hPad, 4),
                          child: _SearchField(
                            english: english,
                            controller: _searchCtrl,
                            focusNode: _searchFocus,
                            onChanged: (v) => setState(() => _query = v),
                            onClose: _closeSearch,
                          ),
                        )
                      : const SizedBox(width: double.infinity),
                ),
              ),
              ...home.when<List<Widget>>(
                // Skeleton in the same shape as the page (rails + channel tiles).
                loading: () => [
                  SliverToBoxAdapter(
                    child: _VideosSkeleton(hPad: hPad, cardWidth: cardW),
                  ),
                ],
                error: (e, _) => [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: TextButton(
                        onPressed: () => ref.invalidate(clipsHomeProvider),
                        child: Text(
                          english
                              ? 'Couldn’t load clips · Try again'
                              : 'โหลดคลิปไม่สำเร็จ · ลองใหม่',
                          style: style(fontSize: 14, color: vp.title),
                        ),
                      ),
                    ),
                  ),
                ],
                data: (data) {
                  final all = data.allClips;
                  if (all.isEmpty) {
                    return [
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: Text(
                            english ? 'No clips yet' : 'ยังไม่มีคลิป',
                            style: style(fontSize: 14, color: ClipColors.muted),
                          ),
                        ),
                      ),
                    ];
                  }

                  // Level filter / search: one grid of results.
                  if (_filtering) {
                    final hits = all.where(_matches).toList();
                    return [
                      SliverToBoxAdapter(
                        child: _GroupHead(
                          title: english
                              ? '${hits.length} clips'
                              : '${hits.length} คลิป',
                          english: english,
                          hPad: hPad,
                        ),
                      ),
                      if (hits.isEmpty)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 40),
                            child: Center(
                              child: Text(
                                english ? 'No matching clips' : 'ไม่พบคลิป',
                                style: style(
                                    fontSize: 14, color: ClipColors.muted),
                              ),
                            ),
                          ),
                        )
                      else
                        _grid(
                          hits,
                          hPad: hPad,
                          cardW: cardW,
                          onOpen: (c, i) => _open(c,
                              english: english, section: 'search', position: i),
                        ),
                      const SliverToBoxAdapter(child: SizedBox(height: 28)),
                    ];
                  }

                  // Older API: single continue clip only.
                  final cont = data.continueList.isNotEmpty
                      ? data.continueList
                      : [if (data.continueClip case final c?) c];
                  final byChannel = <String, List<ClipCard>>{};
                  for (final c in all) {
                    final ch = c.channel;
                    if (ch != null) (byChannel[ch] ??= []).add(c);
                  }
                  // Banana Original series: keep EP01 → EP18 order.
                  final banana = byChannel['banana'];
                  if (banana != null) {
                    byChannel['banana'] = _sortedByEpisode(banana);
                  }
                  // Keep Banana Original as the first channel even when the
                  // API returns the partner channels before it.
                  final withClips = data.channels
                      .where((c) => (byChannel[c.id] ?? const []).isNotEmpty);
                  final channels = [
                    ...withClips.where((c) => c.id == 'banana'),
                    ...withClips.where((c) => c.id != 'banana'),
                  ];

                  return [
                    if (cont.isNotEmpty)
                      ...group(
                        title: english ? 'Continue Watching' : 'ดูต่อ',
                        section: 'continue',
                        clips: cont,
                        bars: true,
                      ),
                    if (data.recommended.isNotEmpty)
                      ...group(
                        title: english
                            ? 'Recommended for You'
                            : 'แนะนำสำหรับคุณ',
                        section: 'recommended',
                        clips: data.recommended,
                      ),
                    if (channels.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: _GroupHead(
                          title: english ? 'Browse by Channel' : 'เลือกตามช่อง',
                          english: english,
                          hPad: hPad,
                        ),
                      ),
                      SliverPadding(
                        padding: EdgeInsets.symmetric(horizontal: hPad),
                        sliver: SliverToBoxAdapter(
                          child: _ChannelTiles(
                            channels: channels,
                            english: english,
                            onTap: (ch) => _seeAll(
                              title: ch.id == 'banana'
                                  ? 'Banana Original'
                                  : english
                                      ? ch.titleEn
                                      : ch.titleTh,
                              section: 'channel_${ch.id}',
                              clips: byChannel[ch.id] ?? const [],
                              english: english,
                              // Banana Original (and any multi-category channel):
                              // show series rails instead of one flat grid.
                              groupByCategory: ch.id == 'banana' ||
                                  ((byChannel[ch.id] ?? const [])
                                          .map((c) => c.category)
                                          .toSet()
                                          .length >
                                      1),
                              categoryTitles: data.sections,
                            ),
                          ),
                        ),
                      ),
                    ],
                    if (data.popular.isNotEmpty)
                      SliverToBoxAdapter(child: popularBand(data.popular)),
                    for (final s in data.sections)
                      ...group(
                        title: english ? s.titleEn : s.titleTh,
                        section: s.id,
                        clips: s.id == 'toeic'
                            ? _sortedByEpisode(s.clips)
                            : s.clips,
                      ),
                    const SliverToBoxAdapter(child: SizedBox(height: 28)),
                  ];
                },
              ),
            ],
          ),
        ),
      ),
    );
    // Black theme: white status-bar icons; one palette for every widget below.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: vp.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: _VpScope(vp: vp, child: page),
    );
  }

  Widget _grid(
    List<ClipCard> clips, {
    required double hPad,
    required double cardW,
    required void Function(ClipCard clip, int index) onOpen,
  }) {
    final columns = (MediaQuery.sizeOf(context).width - hPad * 2) >= 520 ? 3 : 2;
    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: hPad),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          crossAxisSpacing: _railGap,
          mainAxisSpacing: 12,
          childAspectRatio: cardW / _PosterCard.heightFor(cardW),
        ),
        delegate: SliverChildBuilderDelegate(
          (context, i) => _PosterCard(
            width: cardW,
            clip: clips[i],
            onTap: () => onOpen(clips[i], i),
          ),
          childCount: clips.length,
        ),
      ),
    );
  }
}

/// Header in the black theme: white title, dark banana pill, actions.
class _BlackHeader extends StatelessWidget {
  const _BlackHeader({
    required this.title,
    required this.bananaBalance,
    required this.onBananaTap,
    required this.actions,
  });

  final String title;
  final int bananaBalance;
  final VoidCallback onBananaTap;
  final Widget actions;

  @override
  Widget build(BuildContext context) {
    final vp = _Vp.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.latin(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: vp.title,
            ),
          ),
        ),
        Material(
          color: vp.btnBg,
          shape: StadiumBorder(side: BorderSide(color: vp.btnBorder)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onBananaTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              child: Row(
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
                    '$bananaBalance',
                    style: AppTheme.latin(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: vp.title,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        actions,
      ],
    );
  }
}

/// Loading placeholder for the Videos tab: two rails, the channel tiles and
/// one more rail, gently pulsing (one animation for the whole block).
class _VideosSkeleton extends StatefulWidget {
  const _VideosSkeleton({required this.hPad, required this.cardWidth});

  final double hPad;
  final double cardWidth;

  @override
  State<_VideosSkeleton> createState() => _VideosSkeletonState();
}

class _VideosSkeletonState extends State<_VideosSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) {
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

  _Vp get _vp => _Vp.of(context);

  Widget _bar(double w, double h, {Color? color, double r = 6}) =>
      Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
          color: color ?? _vp.skel,
          borderRadius: BorderRadius.circular(r),
        ),
      );

  Widget _head() => Padding(
        padding: EdgeInsets.fromLTRB(widget.hPad, 22, widget.hPad, 12),
        child: Row(
          children: [
            _bar(150, 18),
            const Spacer(),
            _bar(48, 12, color: _vp.skelSoft),
          ],
        ),
      );

  Widget _card() {
    final w = widget.cardWidth;
    return Container(
      width: w,
      decoration: BoxDecoration(
        color: _vp.card,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _vp.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(height: _PosterCard.imageHeightFor(w), color: _vp.skel),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 9, 8, 0),
            child: _bar(w * 0.78, 10),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
            child: _bar(w * 0.48, 10, color: _vp.skelSoft),
          ),
        ],
      ),
    );
  }

  Widget _rail() => SizedBox(
        height: _PosterCard.heightFor(widget.cardWidth),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: widget.hPad),
          itemCount: 3,
          separatorBuilder: (_, __) => const SizedBox(width: _railGap),
          itemBuilder: (_, __) => _card(),
        ),
      );

  Widget _channels() => Padding(
        padding: EdgeInsets.symmetric(horizontal: widget.hPad),
        child: Row(
          children: [
            for (var i = 0; i < 4; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(child: _bar(double.infinity, 78, r: 10)),
            ],
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading videos',
      child: ExcludeSemantics(
        child: FadeTransition(
          opacity: Tween(begin: 0.45, end: 1.0).animate(
            CurvedAnimation(parent: _c, curve: Curves.easeInOut),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _head(),
              _rail(),
              _head(),
              _rail(),
              _head(),
              _channels(),
              _head(),
              _rail(),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }
}

/// "See all": every clip of a rail / channel in a 2-column grid.
class _ClipListPage extends StatelessWidget {
  const _ClipListPage({
    required this.title,
    required this.clips,
    required this.english,
    required this.onOpen,
    this.continueBars = false,
  });

  final String title;
  final List<ClipCard> clips;
  final bool english;
  final bool continueBars;
  final void Function(ClipCard clip, int index) onOpen;

  @override
  Widget build(BuildContext context) {
    final hPad = AppPageHeaderMetrics.horizontalPaddingOf(context);
    final available = MediaQuery.sizeOf(context).width - hPad * 2;
    final columns = available >= 520 ? 3 : 2;
    final cardW = (available - _railGap * (columns - 1)) / columns;
    final vp = _Vp.of(context);
    return Scaffold(
      backgroundColor: vp.bg,
      appBar: AppBar(
        backgroundColor: vp.bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: vp.title,
        systemOverlayStyle:
            vp.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        title: Text(
          title,
          style: (english ? AppTheme.latin : AppTheme.thai)(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: vp.title,
          ),
        ),
      ),
      body: GridView.builder(
        padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 28),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          crossAxisSpacing: _railGap,
          mainAxisSpacing: 12,
          childAspectRatio: cardW / _PosterCard.heightFor(cardW),
        ),
        itemCount: clips.length,
        itemBuilder: (context, i) => _PosterCard(
          width: cardW,
          clip: clips[i],
          progress: continueBars ? clips[i].continueFraction : null,
          onTap: () => onOpen(clips[i], i),
        ),
      ),
    );
  }
}

/// Channel browse with category rails (e.g. Banana Original → TOEIC …).
class _ClipGroupedListPage extends StatelessWidget {
  const _ClipGroupedListPage({
    required this.title,
    required this.clips,
    required this.english,
    required this.onOpen,
    this.categoryTitles = const [],
  });

  final String title;
  final List<ClipCard> clips;
  final bool english;
  final List<ClipSection> categoryTitles;
  final void Function(ClipCard clip, int index) onOpen;

  static const _catOrder = [
    'once_upon_a_day',
    'toeic',
    'ielts',
    'listening',
    'learning',
    'daily',
    'movies',
    'cartoons',
    'celebs',
    'songs',
    'motivation',
  ];

  String _titleFor(String categoryId) {
    for (final s in categoryTitles) {
      if (s.id == categoryId) return english ? s.titleEn : s.titleTh;
    }
    return switch (categoryId) {
      'once_upon_a_day' => 'Once Upon a Day',
      'toeic' => 'TOEIC Listening Practice',
      'ielts' => 'IELTS Listening',
      'listening' => english ? 'Listening practice' : 'ฝึกฟัง',
      'learning' => 'Learning',
      _ => categoryId,
    };
  }

  void _openCategory(
    BuildContext context, {
    required String catTitle,
    required List<ClipCard> group,
  }) {
    AppHaptics.selection();
    final vp = _Vp.of(context);
    Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(
      builder: (_) => _VpScope(
        vp: vp,
        child: _ClipListPage(
          title: catTitle,
          clips: group,
          english: english,
          onOpen: onOpen,
        ),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final hPad = AppPageHeaderMetrics.horizontalPaddingOf(context);
    final available = MediaQuery.sizeOf(context).width - hPad * 2;
    final columns = available >= 520 ? 3 : 2;
    final cardW = (available - _railGap * (columns - 1)) / columns;
    final vp = _Vp.of(context);
    final style = english ? AppTheme.latin : AppTheme.thai;

    final byCat = <String, List<ClipCard>>{};
    for (final c in clips) {
      (byCat[c.category] ??= []).add(c);
    }
    for (final e in byCat.entries) {
      if (e.key == 'toeic' || e.value.any((c) => c.id.contains('_ep'))) {
        byCat[e.key] = _sortedByEpisode(e.value);
      }
    }
    final keys = [
      ..._catOrder.where(byCat.containsKey),
      ...byCat.keys.where((k) => !_catOrder.contains(k)),
    ];

    return Scaffold(
      backgroundColor: vp.bg,
      appBar: AppBar(
        backgroundColor: vp.bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: vp.title,
        systemOverlayStyle:
            vp.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        title: Text(
          title,
          style: style(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: vp.title,
          ),
        ),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.only(bottom: 28),
        itemCount: keys.length,
        itemBuilder: (context, gi) {
          final cat = keys[gi];
          final group = byCat[cat]!;
          final catTitle = _titleFor(cat);
          final shown = group.take(_railLimit).toList();
          final more = group.length > shown.length;
          void seeAll() => _openCategory(
                context,
                catTitle: catTitle,
                group: group,
              );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _GroupHead(
                title: catTitle,
                english: english,
                hPad: hPad,
                topGap: gi == 0 ? 8 : 18,
                onSeeAll: more ? seeAll : null,
                count: group.length,
              ),
              SizedBox(
                height: _PosterCard.heightFor(cardW),
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: hPad),
                  itemCount: shown.length + (more ? 1 : 0),
                  separatorBuilder: (_, __) =>
                      const SizedBox(width: _railGap),
                  itemBuilder: (context, i) => i == shown.length
                      ? _SeeAllCard(
                          width: cardW * 0.62,
                          english: english,
                          count: group.length,
                          onTap: seeAll,
                        )
                      : _PosterCard(
                          width: cardW,
                          clip: shown[i],
                          onTap: () => onOpen(shown[i], i),
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _GroupHead extends StatelessWidget {
  const _GroupHead({
    required this.title,
    required this.english,
    required this.hPad,
    this.onSeeAll,
    this.count,
    this.icon,
    this.topGap = 18,
    this.titleColor,
  });

  /// Popular Now band title (yellow in the black theme).
  final Color? titleColor;

  final String title;
  final bool english;
  final double hPad;
  final VoidCallback? onSeeAll;

  /// Clips in the rail, shown after "See all" (e.g. "See all 117").
  final int? count;
  final Widget? icon;
  final double topGap;

  @override
  Widget build(BuildContext context) {
    final style = english ? AppTheme.latin : AppTheme.thai;
    return Padding(
      padding: EdgeInsets.fromLTRB(hPad, topGap, hPad - 4, 8),
      child: Row(
        children: [
          if (icon != null) ...[icon!, const SizedBox(width: 5)],
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: titleColor ?? _Vp.of(context).title,
              ),
            ),
          ),
          if (onSeeAll != null)
            InkWell(
              onTap: onSeeAll,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      english ? 'See all' : 'ดูทั้งหมด',
                      style: style(
                        fontSize: 12,
                        color: _Vp.of(context).title,
                      ),
                    ),
                    if (count != null) ...[
                      const SizedBox(width: 4),
                      Text(
                        '$count',
                        style: AppTheme.latin(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _Vp.of(context).title.withValues(alpha: 0.55),
                        ),
                      ),
                    ],
                    Icon(Icons.chevron_right_rounded,
                        size: 18, color: _Vp.of(context).title),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Poster card: thumbnail (level badge, duration, optional progress) + title.
/// Banana Original seen by a free user: gold frame + PRO pill (like Games).
class _PosterCard extends ConsumerWidget {
  const _PosterCard({
    required this.width,
    required this.clip,
    required this.onTap,
    this.progress,
    this.rank,
  });

  final double width;
  final ClipCard clip;
  final VoidCallback onTap;

  /// Popular Now: big outlined number (1 in yellow).
  final int? rank;

  /// Continue Watching: yellow bar on the thumbnail.
  final double? progress;

  static double imageHeightFor(double width) => width / 1.6;

  /// Thumbnail + two title lines.
  static double heightFor(double width) => imageHeightFor(width) + 46;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final imgH = imageHeightFor(width);
    final p = progress;
    final vp = _Vp.of(context);
    final proLocked =
        clipNeedsPro(clip, ref.watch(effectiveSubscriptionProvider).tier);
    return SizedBox(
      width: width,
      child: Material(
        color: vp.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(13),
          side: proLocked
              ? const BorderSide(color: ProPill.frameColor, width: 2)
              : BorderSide(color: vp.cardBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: imgH,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CachedNetworkImage(
                      imageUrl: clip.thumbnailUrl,
                      fit: BoxFit.cover,
                      placeholder: (context, url) =>
                          const ColoredBox(color: ClipColors.chip),
                      errorWidget: (context, url, error) =>
                          const ColoredBox(color: ClipColors.chip),
                    ),
                    Positioned(
                      top: 7,
                      left: 7,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 1),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFE145),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          clip.level,
                          style: AppTheme.latin(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF1B1713),
                          ),
                        ),
                      ),
                    ),
                    if (clip.durationSec > 0)
                      Positioned(
                        right: 6,
                        bottom: p != null && p > 0 ? 12 : 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xBB171717),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.play_arrow_rounded,
                                  size: 11, color: Colors.white),
                              const SizedBox(width: 1),
                              Text(
                                clip.durationLabel,
                                style: AppTheme.latin(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (rank != null)
                      Positioned(
                        left: 4,
                        bottom: 2,
                        child: _RankNumber(rank!),
                      ),
                    if (proLocked)
                      const Positioned(
                        top: 6,
                        right: 6,
                        child: ProPill(
                          compact: true,
                          semanticsLabel: 'Banana Original · Pro',
                        ),
                      ),
                    if (p != null && p > 0)
                      Positioned(
                        left: 9,
                        bottom: 5,
                        width: width * 0.62,
                        height: 4,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: p.clamp(0.0, 1.0),
                            minHeight: 4,
                            backgroundColor: const Color(0x80FFFFFF),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                                Color(0xFFFFE145)),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 7, 8, 4),
                  child: Text(
                    clip.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.latin(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: vp.title,
                      height: 1.2,
                    ),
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

/// Last card of a rail: "See all (n)" → the full list.
class _SeeAllCard extends StatelessWidget {
  const _SeeAllCard({
    required this.width,
    required this.english,
    required this.count,
    required this.onTap,
  });

  final double width;
  final bool english;
  final int count;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final vp = _Vp.of(context);
    final style = english ? AppTheme.latin : AppTheme.thai;
    return SizedBox(
      width: width,
      child: Material(
        color: vp.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(13),
          side: BorderSide(color: vp.cardBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: ClipColors.yellow,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.arrow_forward_rounded,
                    size: 20, color: ClipColors.brown),
              ),
              const SizedBox(height: 8),
              Text(
                english ? 'See all' : 'ดูทั้งหมด',
                style: style(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: vp.title,
                ),
              ),
              Text(
                english ? '$count clips' : '$count คลิป',
                style: style(fontSize: 11, color: ClipColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Netflix-style outlined rank number.
class _RankNumber extends StatelessWidget {
  const _RankNumber(this.rank);

  final int rank;

  @override
  Widget build(BuildContext context) {
    // Plain TextStyle: `foreground` can't be combined with a `color`.
    final base = TextStyle(
      fontFamily: AppTheme.latin(fontSize: 44).fontFamily,
      fontSize: 44,
      fontWeight: FontWeight.w900,
      height: 1,
    );
    return Semantics(
      label: '#$rank',
      child: Stack(
        children: [
          Text(
            '$rank',
            style: base.copyWith(
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 2.4
                ..color = const Color(0xFF543626),
              shadows: const [
                Shadow(color: Color(0xB8231A16), blurRadius: 3, offset: Offset(0, 2)),
              ],
            ),
          ),
          Text(
            '$rank',
            style: base.copyWith(
              color: rank == 1 ? const Color(0xFFFFE26A) : Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

/// Browse by Channel: coloured tiles, 4 across.
class _ChannelTiles extends StatelessWidget {
  const _ChannelTiles({
    required this.channels,
    required this.english,
    required this.onTap,
  });

  final List<ClipChannel> channels;
  final bool english;
  final ValueChanged<ClipChannel> onTap;

  static (List<Color>, Widget) _look(String id) => switch (id) {
        'bbc' => (
            const [Color(0xFFED253E), Color(0xFFBB0431)],
            _logo('assets/images/home/channel_bbc.png', 'BBC'),
          ),
        'voa' => (
            const [Color(0xFF1DA0EF), Color(0xFF0750AA)],
            _logo('assets/images/home/channel_voa.png', 'VOA'),
          ),
        'listening_time' => (
            const [Color(0xFF9A51DC), Color(0xFF5B2CA2)],
            const Icon(Icons.headphones_outlined, size: 26, color: Colors.white),
          ),
        _ => (
            const [Color(0xFFFFDB36), Color(0xFFF3A300)],
            // White chip so the yellow banana mark doesn't melt into the tile.
            Container(
              width: 34,
              height: 34,
              padding: const EdgeInsets.all(5),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x33000000),
                    blurRadius: 3,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              child: Image.asset(
                'assets/images/onboarding_v2/banana_logo_icon.webp',
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.play_arrow_rounded,
                  size: 20,
                  color: Color(0xFF3B2A20),
                ),
              ),
            ),
          ),
      };

  /// White reads poorly on the yellow Banana tile; dark brand brown there.
  static Color _ink(String id) => switch (id) {
        'bbc' || 'voa' || 'listening_time' => Colors.white,
        _ => const Color(0xFF3B2A20),
      };

  /// White logo (rendered from the official SVG) on the tile gradient.
  static Widget _logo(String asset, String fallback) => Image.asset(
        asset,
        width: 44,
        height: 25,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => Text(
          fallback,
          style: AppTheme.latin(
            fontSize: 17,
            fontWeight: FontWeight.w900,
            color: Colors.white,
            height: 1,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < 4; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: i < channels.length
                ? _tile(channels[i])
                : const SizedBox.shrink(),
          ),
        ],
      ],
    );
  }

  Widget _tile(ClipChannel ch) {
    final (colors, mark) = _look(ch.id);
    final title = ch.id == 'banana'
        ? 'Banana Original'
        : english
            ? ch.titleEn
            : ch.titleTh;
    return Semantics(
      button: true,
      label: '$title · ${ch.count}',
      child: Material(
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          height: 78,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors,
            ),
          ),
          child: InkWell(
            onTap: () => onTap(ch),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 7),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(height: 32, child: Center(child: mark)),
                  const SizedBox(height: 4),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.latin(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: _ink(ch.id),
                      height: 1.05,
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

/// Header pill: "All ⌄" → level menu.
class _LevelFilterPill extends StatelessWidget {
  const _LevelFilterPill({
    required this.level,
    required this.english,
    required this.onSelected,
  });

  final String level;
  final bool english;
  final ValueChanged<String> onSelected;

  String _label(String l) => l == 'all' ? (english ? 'All' : 'ทั้งหมด') : l;

  @override
  Widget build(BuildContext context) {
    final active = level != 'all';
    final vp = _Vp.of(context);
    final fg = active ? ClipColors.brown : vp.title;
    return PopupMenuButton<String>(
      tooltip: english ? 'Filter by level' : 'กรองตามระดับ',
      onSelected: onSelected,
      position: PopupMenuPosition.under,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      itemBuilder: (context) => [
        for (final l in _levels)
          PopupMenuItem<String>(
            value: l,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _label(l),
                    style: (english ? AppTheme.latin : AppTheme.thai)(
                      fontSize: 14,
                      fontWeight: l == level ? FontWeight.w800 : FontWeight.w500,
                      color: ClipColors.brown,
                    ),
                  ),
                ),
                if (l == level)
                  const Icon(Icons.check_rounded,
                      size: 18, color: ClipColors.brown),
              ],
            ),
          ),
      ],
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: active ? ClipColors.yellow : vp.btnBg,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: active ? ClipColors.yellow : vp.btnBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.tune_rounded, size: 16, color: fg),
            const SizedBox(width: 4),
            Text(
              _label(level),
              style: (english ? AppTheme.latin : AppTheme.thai)(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
            Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: fg),
          ],
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.active,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final bool active;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final vp = _Vp.of(context);
    return Semantics(
      button: true,
      label: tooltip,
      child: Material(
        color: active ? ClipColors.yellow : vp.btnBg,
        shape: CircleBorder(
          side: BorderSide(color: active ? ClipColors.yellow : vp.btnBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 34,
            height: 34,
            child: Icon(
              icon,
              size: 18,
              color: active ? ClipColors.brown : vp.title,
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.english,
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onClose,
  });

  final bool english;
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final vp = _Vp.of(context);
    return TextField(
      controller: controller,
      style: (english ? AppTheme.latin : AppTheme.thai)(
        fontSize: 14,
        color: vp.title,
      ),
      focusNode: focusNode,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        isDense: true,
        prefixIcon: const Icon(Icons.search_rounded, color: ClipColors.muted),
        suffixIcon: IconButton(
          onPressed: onClose,
          icon: const Icon(Icons.close_rounded, color: ClipColors.muted),
          tooltip: english ? 'Close search' : 'ปิดการค้นหา',
        ),
        hintText: english ? 'Search clips' : 'ค้นหาคลิปหรือคำศัพท์',
        hintStyle: (english ? AppTheme.latin : AppTheme.thai)(
          fontSize: 14,
          color: ClipColors.muted,
        ),
        filled: true,
        fillColor: vp.btnBg,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: vp.dark ? vp.btnBorder : ClipColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: vp.dark ? vp.btnBorder : ClipColors.line),
        ),
      ),
    );
  }
}
