import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/analytics/analytics_events.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/user_avatar.dart';
import '../domain/weekly_report.dart';
import 'weekly_inbox_card.dart';
import 'weekly_report_colors.dart';

/// Weekly report — layout and colours follow the "Growth · การ์ดของฉัน"
/// theme in weekly-report-overview.html.
class WeeklyReportScreen extends ConsumerStatefulWidget {
  const WeeklyReportScreen({
    super.key,
    required this.weekKey,
    this.preview,
    this.previewState,
    this.source = 'inbox',
  });

  final String weekKey;
  final WeeklyReportView? preview;
  final String? previewState;
  final String source;

  @override
  ConsumerState<WeeklyReportScreen> createState() => _WeeklyReportScreenState();
}

class _WeeklyReportScreenState extends ConsumerState<WeeklyReportScreen> {
  WeeklyReportView? _report;
  Object? _error;
  bool _notFound = false;
  bool _loading = true;
  bool _loggedOpen = false;

  bool get _isPreview => widget.preview != null || widget.previewState != null;

  @override
  void initState() {
    super.initState();
    if (widget.previewState == 'loading') {
      _loading = true;
      return;
    }
    if (widget.previewState == 'error') {
      _loading = false;
      _error = 'preview';
      return;
    }
    if (widget.previewState == 'not_found') {
      _loading = false;
      _error = 'preview';
      _notFound = true;
      return;
    }
    if (widget.preview != null) {
      _report = widget.preview;
      _loading = false;
      return;
    }
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _notFound = false;
    });
    try {
      final dio = ref.read(dioProvider);
      final response = await dio.get<Map<String, dynamic>>(
        '/weekly-report/${Uri.encodeComponent(widget.weekKey)}',
      );
      final report = WeeklyReportView.fromJson(response.data ?? const {});
      if (!mounted) return;
      setState(() {
        _report = report;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _notFound =
            error is DioException && error.response?.statusCode == 404;
        _loading = false;
      });
    }
  }

  void _logOpen(WeeklyReportView report) {
    if (_loggedOpen || _isPreview) return;
    _loggedOpen = true;
    ref.read(analyticsServiceProvider).log(
      AnalyticsEvents.weeklyReportOpened,
      {
        AnalyticsParams.source: widget.source,
        AnalyticsParams.segment: report.segment,
        AnalyticsParams.templateId: report.templateId,
      },
    );
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final english = ContentLocaleResolver.isEnglish(locale);
    final report = _report;
    if (report != null) _logOpen(report);

    final Widget body;
    if (_loading) {
      body = const _WeeklyLoading();
    } else if (_error != null || report == null) {
      body = _WeeklyMessage(
        english: english,
        notFound: _notFound,
        onBack: _back,
      );
    } else {
      body = _WeeklyBody(
        report: report,
        english: english,
        onCta: () => _cta(report),
      );
    }

    return Scaffold(
      backgroundColor: WeeklyReportColors.page,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _TopBar(
              title: english ? 'Weekly report' : 'สรุปสัปดาห์',
              english: english,
              onBack: _back,
              onShare: report == null || _loading || _error != null
                  ? null
                  : () => _share(report, english),
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }

  Future<void> _share(WeeklyReportView report, bool english) async {
    if (!_isPreview) {
      ref.read(analyticsServiceProvider).log(
        AnalyticsEvents.weeklyReportShared,
        {
          AnalyticsParams.segment: report.segment,
          AnalyticsParams.templateId: report.templateId,
        },
      );
    }
    await Share.share(report.shareCaption(english: english));
  }

  void _cta(WeeklyReportView report) {
    if (!_isPreview) {
      ref.read(analyticsServiceProvider).log(
        AnalyticsEvents.weeklyReportCtaClicked,
        {
          AnalyticsParams.segment: report.segment,
          AnalyticsParams.templateId: report.templateId,
        },
      );
    }
    context.go(report.chapterComplete ? '/games' : '/train');
  }
}

// ---------------------------------------------------------------------------
// Top bar: 64 high, 40×40 bordered icon buttons, centred 16/700 title.

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.title,
    required this.english,
    required this.onBack,
    this.onShare,
  });

  final String title;
  final bool english;
  final VoidCallback onBack;
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) {
    final style = english ? AppTheme.latin : AppTheme.thai;
    return SizedBox(
      height: 64,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            _SquareIconButton(
              icon: Icons.chevron_left_rounded,
              tooltip: english ? 'Back' : 'กลับ',
              onTap: onBack,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: WeeklyReportColors.ink,
                ),
              ),
            ),
            const SizedBox(width: 10),
            if (onShare != null)
              _SquareIconButton(
                icon: Icons.ios_share_rounded,
                tooltip: english ? 'Share report' : 'แชร์รายงาน',
                onTap: onShare!,
              )
            else
              const SizedBox(width: 40),
          ],
        ),
      ),
    );
  }
}

class _SquareIconButton extends StatelessWidget {
  const _SquareIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: WeeklyReportColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: WeeklyReportColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, size: 20, color: WeeklyReportColors.ink),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Body

class _WeeklyBody extends StatelessWidget {
  const _WeeklyBody({
    required this.report,
    required this.english,
    required this.onCta,
  });

  final WeeklyReportView report;
  final bool english;
  final VoidCallback onCta;

  static const _maxRows = 5;

  @override
  Widget build(BuildContext context) {
    final style = english ? AppTheme.latin : AppTheme.thai;
    final addons = report.addons;
    final shown = addons.take(_maxRows).toList();
    final dayCount = report.activeDayCount > 0
        ? report.activeDayCount
        : report.activeDays.split('').where((c) => c == '1').length;

    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 22),
                children: [
                  _Hero(report: report, english: english),
                  if (addons.isNotEmpty)
                    _Section(
                      title: english ? 'This week’s wins' : 'ความสำเร็จสัปดาห์นี้',
                      meta: english
                          ? '${addons.length} items'
                          : '${addons.length} รายการ',
                      english: english,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (var i = 0; i < shown.length; i++)
                            _AddonRow(
                              addon: shown[i],
                              english: english,
                              divider: i < shown.length - 1,
                            ),
                          if (addons.length > _maxRows)
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _showAll(context),
                              child: Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Text(
                                  english
                                      ? 'See all (${addons.length})'
                                      : 'ดูทั้งหมด (${addons.length})',
                                  style: style(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: WeeklyReportColors.accent,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  _Section(
                    title: english ? 'Days you showed up' : 'วันที่มาเรียน',
                    meta: english ? '$dayCount / 7 days' : '$dayCount / 7 วัน',
                    english: english,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        WeeklyDayBar(
                          bits: report.activeDays.padRight(7, '0'),
                          english: english,
                        ),
                        const SizedBox(height: 10),
                        _StreakRow(report: report, english: english),
                      ],
                    ),
                  ),
                  _Section(
                    title: english ? 'Learning' : 'ผลการเรียนรู้',
                    meta: report.compare
                        ? (english ? 'vs last week' : 'เทียบสัปดาห์ก่อน')
                        : null,
                    english: english,
                    child: _StatsGrid(report: report, english: english),
                  ),
                  _Section(
                    title: english ? 'Next week' : 'สัปดาห์หน้า',
                    english: english,
                    child: _NextWeek(report: report, english: english),
                  ),
                ],
              ),
              // Fade into the sticky CTA.
              const Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 16,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x00FFFFFF), WeeklyReportColors.page],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        _StickyCta(report: report, english: english, onTap: onCta),
      ],
    );
  }

  void _showAll(BuildContext context) {
    final style = english ? AppTheme.latin : AppTheme.thai;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: WeeklyReportColors.page,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.8,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      english ? 'All wins' : 'ความสำเร็จทั้งหมด',
                      style: style(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: WeeklyReportColors.ink,
                      ),
                    ),
                  ),
                  _SquareIconButton(
                    icon: Icons.close_rounded,
                    tooltip: english ? 'Close' : 'ปิด',
                    onTap: () => Navigator.of(sheetContext).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              for (var i = 0; i < report.addons.length; i++)
                _AddonRow(
                  addon: report.addons[i],
                  english: english,
                  divider: i < report.addons.length - 1,
                  wrapTitle: true,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Hero: purple Growth card, name + level, avatar, frosted summary panel.

const _luminosity = ColorFilter.matrix(<double>[
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0, 0, 0, 1, 0,
]);

class _Hero extends StatelessWidget {
  const _Hero({required this.report, required this.english});

  final WeeklyReportView report;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final style = english ? AppTheme.latin : AppTheme.thai;
    final hero = report.hero();
    final sentences = hero.unit == 'ประโยค';
    final unit = english
        ? (sentences ? '${hero.unitEn}!' : hero.unitEn)
        : (sentences ? '${hero.unit}!' : hero.unit);
    final name = report.displayName.trim().isEmpty
        ? 'Banana English'
        : report.displayName.trim();
    final narrow = MediaQuery.sizeOf(context).width < 360;
    final avatarWidth = narrow ? 62.0 : 82.0;
    final avatarHeight = narrow ? 62.0 : 90.0;

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: WeeklyReportColors.hero,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: WeeklyReportColors.heroBorder),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: Opacity(
                  opacity: 0.24,
                  child: ColorFiltered(
                    colorFilter: _luminosity,
                    child: Image.asset(
                      'assets/images/journey_hero_bg.webp',
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 7,
                right: 16,
                width: avatarWidth,
                height: avatarHeight,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: UserAvatar(
                    size: avatarWidth,
                    circular: false,
                    showShadow: false,
                    borderWidth: 0,
                    backgroundColor: Colors.transparent,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(left: 3, right: avatarWidth + 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: style(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              if (report.languageLevel != null &&
                                  report.languageLevel!.isNotEmpty) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.125),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: Colors.white.withValues(alpha: 0.19),
                                    ),
                                  ),
                                  child: Text(
                                    report.languageLevel!,
                                    style: AppTheme.latin(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                      height: 1.5,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          if (report.dateLabel.isNotEmpty) ...[
                            const SizedBox(height: 7),
                            Text(
                              report.dateLabel,
                              style: AppTheme.thai(
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                                color: WeeklyReportColors.heroDates,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 25),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.fromLTRB(
                        narrow ? 12 : 16,
                        17,
                        narrow ? 12 : 16,
                        15,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            english ? hero.eyebrowEn : hero.eyebrow,
                            style: style(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: WeeklyReportColors.summaryInk,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '${hero.value}',
                                  style: AppTheme.latin(
                                    fontSize: 40,
                                    fontWeight: FontWeight.w700,
                                    color: WeeklyReportColors.summaryNumber,
                                    letterSpacing: -1.4,
                                    height: 1.2,
                                  ),
                                ),
                                TextSpan(
                                  text: ' $unit',
                                  style: style(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w500,
                                    color: WeeklyReportColors.summaryNumber,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (report.addons.isNotEmpty) ...[
                            const SizedBox(height: 13),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: WeeklyReportColors.pill,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.emoji_events_outlined,
                                    size: 16,
                                    color: WeeklyReportColors.pillIcon,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      english
                                          ? 'Unlocked ${report.addons.length} new wins'
                                          : 'ปลดล็อก ${report.addons.length} ความสำเร็จใหม่',
                                      style: style(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: WeeklyReportColors.pillInk,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Center(
                      child: Text(
                        'Banana English',
                        style: AppTheme.latin(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.3,
                          color: WeeklyReportColors.heroFooter,
                        ),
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

// ---------------------------------------------------------------------------
// Sections

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.english,
    required this.child,
    this.meta,
  });

  final String title;
  final String? meta;
  final bool english;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final style = english ? AppTheme.latin : AppTheme.thai;
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: style(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: WeeklyReportColors.ink,
                  ),
                ),
              ),
              if (meta != null) ...[
                const SizedBox(width: 8),
                Text(
                  meta!,
                  style: style(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: WeeklyReportColors.muted,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _AddonRow extends StatelessWidget {
  const _AddonRow({
    required this.addon,
    required this.english,
    this.divider = true,
    this.wrapTitle = false,
  });

  final WeeklyAddonView addon;
  final bool english;
  final bool divider;
  final bool wrapTitle;

  @override
  Widget build(BuildContext context) {
    final style = english ? AppTheme.latin : AppTheme.thai;
    return InkWell(
      onTap: () => context.push(addon.route),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: divider
            ? const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: WeeklyReportColors.line),
                ),
              )
            : null,
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: WeeklyReportColors.iconBackground,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                _iconFor(addon.icon),
                size: 18,
                color: WeeklyReportColors.icon,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    addon.title,
                    maxLines: wrapTitle ? null : 1,
                    overflow: wrapTitle ? null : TextOverflow.ellipsis,
                    style: style(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: WeeklyReportColors.ink,
                    ),
                  ),
                  if (addon.desc.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      addon.desc,
                      style: style(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: WeeklyReportColors.muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: WeeklyReportColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}

class _StreakRow extends StatelessWidget {
  const _StreakRow({required this.report, required this.english});

  final WeeklyReportView report;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final style = english ? AppTheme.latin : AppTheme.thai;
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Icon(
          Icons.local_fire_department_outlined,
          size: 16,
          color: WeeklyReportColors.ink,
        ),
        Text(
          english
              ? 'Streak ${report.streakDays} days'
              : 'Streak ${report.streakDays} วัน',
          style: style(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: WeeklyReportColors.ink,
          ),
        ),
        if (report.streakRecord)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: WeeklyReportColors.iconBackground,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.emoji_events_outlined,
                  size: 12,
                  color: WeeklyReportColors.pillInk,
                ),
                const SizedBox(width: 4),
                Text(
                  english ? 'New record' : 'สถิติใหม่',
                  style: style(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: WeeklyReportColors.pillInk,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.report, required this.english});

  final WeeklyReportView report;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final d = report.deltas;
    final cards = [
      _StatCard(
        label: english ? 'Minutes learned' : 'นาทีที่เรียน',
        value: report.minutes,
        delta: report.compare ? d.minutes : 0,
        english: english,
      ),
      _StatCard(
        label: english ? 'Speaking practice' : 'ครั้งที่ฝึกพูด',
        value: report.speakSessions,
        delta: report.compare ? d.speakSessions : 0,
        english: english,
      ),
      _StatCard(
        label: english ? 'New words' : 'คำศัพท์ใหม่',
        value: report.words,
        delta: report.compare ? d.words : 0,
        english: english,
      ),
      _StatCard(
        label: english ? 'Lessons done' : 'บทเรียนที่สำเร็จ',
        value: report.lessonsCompleted,
        delta: report.compare ? d.lessonsCompleted : 0,
        english: english,
      ),
    ];

    // Large accessibility text: one column, like the overview's 140% preview.
    if (MediaQuery.textScalerOf(context).scale(1) > 1.3) {
      return Column(
        children: [
          for (var i = 0; i < cards.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            cards[i],
          ],
        ],
      );
    }
    return Column(
      children: [
        for (var row = 0; row < 2; row++) ...[
          if (row > 0) const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: cards[row * 2]),
                const SizedBox(width: 10),
                Expanded(child: cards[row * 2 + 1]),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.delta,
    required this.english,
  });

  final String label;
  final int value;
  final int delta;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final style = english ? AppTheme.latin : AppTheme.thai;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: WeeklyReportColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: WeeklyReportColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: style(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: WeeklyReportColors.muted,
            ),
          ),
          const SizedBox(height: 7),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  '$value',
                  style: AppTheme.latin(
                    fontSize: 23,
                    fontWeight: FontWeight.w600,
                    color: WeeklyReportColors.ink,
                  ),
                ),
              ),
              if (delta > 0)
                Text(
                  '↑ $delta',
                  style: AppTheme.latin(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: WeeklyReportColors.positive,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NextWeek extends StatelessWidget {
  const _NextWeek({required this.report, required this.english});

  final WeeklyReportView report;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final style = english ? AppTheme.latin : AppTheme.thai;
    final chapter = report.chapter;

    if (report.chapterComplete || chapter == null) {
      return _Goal(
        text: report.chapterComplete
            ? (english
                ? 'Goal: practise 5 days and review in Games'
                : 'เป้าหมาย: ฝึก 5 วัน และทบทวนผ่าน Games')
            : (english ? 'Goal: learn 5 days' : 'เป้าหมาย: เรียน 5 วัน'),
        english: english,
        divider: false,
      );
    }

    final progress = ((report.chapterProgress ?? 0) / 100).clamp(0.0, 1.0);
    final name = report.chapterName;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name == null || name.isEmpty
              ? 'Chapter $chapter'
              : 'Chapter $chapter · $name',
          style: style(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: WeeklyReportColors.ink,
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          label: english
              ? 'Chapter $chapter progress'
              : 'ความคืบหน้า Chapter $chapter',
          value: '${(progress * 100).round()}%',
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 8,
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: ColoredBox(color: WeeklyReportColors.soft),
                  ),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: progress,
                    heightFactor: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: WeeklyReportColors.accent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        if (report.remainingLessons != null)
          Text(
            english
                ? '${report.remainingLessons} more lessons to finish Chapter $chapter'
                : 'อีก ${report.remainingLessons} บทเรียนจะจบ Chapter $chapter',
            style: style(
              fontSize: 12.5,
              fontWeight: FontWeight.w400,
              color: WeeklyReportColors.muted,
            ),
          ),
        _Goal(
          text: english
              ? 'Goal: learn 5 days and finish Chapter $chapter'
              : 'เป้าหมาย: เรียน 5 วัน และจบ Chapter $chapter',
          english: english,
          divider: true,
        ),
      ],
    );
  }
}

class _Goal extends StatelessWidget {
  const _Goal({
    required this.text,
    required this.english,
    required this.divider,
  });

  final String text;
  final bool english;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final style = english ? AppTheme.latin : AppTheme.thai;
    return Container(
      margin: EdgeInsets.only(top: divider ? 12 : 0),
      padding: EdgeInsets.only(top: divider ? 12 : 0),
      decoration: divider
          ? const BoxDecoration(
              border: Border(top: BorderSide(color: WeeklyReportColors.line)),
            )
          : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.track_changes_rounded,
              size: 16,
              color: WeeklyReportColors.ink,
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              style: style(
                fontSize: 12.5,
                fontWeight: FontWeight.w400,
                color: WeeklyReportColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StickyCta extends StatelessWidget {
  const _StickyCta({
    required this.report,
    required this.english,
    required this.onTap,
  });

  final WeeklyReportView report;
  final bool english;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = english ? AppTheme.latin : AppTheme.thai;
    final chapter = report.chapter;
    final label = report.chapterComplete
        ? (english ? 'Play Games' : 'ไปเล่น Games')
        : chapter == null
            ? (english ? 'Keep learning →' : 'เรียนต่อ →')
            : (english ? 'Continue Chapter $chapter →' : 'เรียนต่อ Chapter $chapter →');
    return Container(
      color: WeeklyReportColors.page,
      padding: EdgeInsets.fromLTRB(
        14,
        14,
        14,
        14 + MediaQuery.paddingOf(context).bottom,
      ),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: onTap,
          style: FilledButton.styleFrom(
            backgroundColor: WeeklyReportColors.accent,
            foregroundColor: WeeklyReportColors.accentText,
            elevation: 0,
            minimumSize: const Size.fromHeight(46),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Text(
            label,
            style: style(fontSize: 14, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Loading / error

class _WeeklyLoading extends StatelessWidget {
  const _WeeklyLoading();

  @override
  Widget build(BuildContext context) {
    Widget bar({double? width}) => Container(
          width: width,
          height: 11,
          decoration: BoxDecoration(
            color: WeeklyReportColors.soft,
            borderRadius: BorderRadius.circular(10),
          ),
        );
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 22),
      physics: const NeverScrollableScrollPhysics(),
      children: [
        Semantics(
          label: 'กำลังโหลดรายงาน',
          child: Container(
            height: 235,
            decoration: BoxDecoration(
              color: WeeklyReportColors.soft,
              borderRadius: BorderRadius.circular(24),
            ),
          ),
        ),
        for (var i = 0; i < 3; i++)
          Padding(
            padding: const EdgeInsets.only(top: 22),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: WeeklyReportColors.soft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 5),
                        bar(),
                        const SizedBox(height: 9),
                        bar(width: constraints.maxWidth * 0.68),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _WeeklyMessage extends StatelessWidget {
  const _WeeklyMessage({
    required this.english,
    required this.notFound,
    required this.onBack,
  });

  final bool english;
  final bool notFound;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final style = english ? AppTheme.latin : AppTheme.thai;
    final message = notFound
        ? (english
            ? 'We couldn’t find this week’s report yet'
            : 'ยังไม่พบรายงานของสัปดาห์นี้')
        : (english
            ? 'This report can’t load right now'
            : 'โหลดรายงานไม่ได้ในขณะนี้');
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: style(
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: WeeklyReportColors.ink,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: 140,
              child: OutlinedButton(
                onPressed: onBack,
                style: OutlinedButton.styleFrom(
                  foregroundColor: WeeklyReportColors.ink,
                  backgroundColor: WeeklyReportColors.card,
                  side: const BorderSide(color: WeeklyReportColors.line),
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  english ? 'Back' : 'กลับ',
                  style: style(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

IconData _iconFor(String icon) {
  return switch (icon) {
    'mic' => Icons.mic_none_rounded,
    'trophy' => Icons.emoji_events_outlined,
    'medal' => Icons.emoji_events_outlined,
    'badge' => Icons.workspace_premium_outlined,
    'fire' || 'flame' => Icons.local_fire_department_outlined,
    'star' => Icons.star_outline_rounded,
    'book' => Icons.menu_book_outlined,
    _ => Icons.star_outline_rounded,
  };
}
