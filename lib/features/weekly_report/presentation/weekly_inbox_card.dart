import 'package:flutter/material.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/weekly_report.dart';
import 'weekly_report_colors.dart';

/// Inbox tile for `weekly_report` notifications — panel 01 of
/// weekly-report-overview.html (Growth theme).
class WeeklyInboxCard extends StatelessWidget {
  const WeeklyInboxCard({
    super.key,
    required this.data,
    required this.locale,
    required this.onTap,
    this.unread = true,
    this.timeLabel,
  });

  final WeeklyInboxCardData data;
  final ContentLocale locale;
  final VoidCallback onTap;
  final bool unread;
  final String? timeLabel;

  @override
  Widget build(BuildContext context) {
    final english = ContentLocaleResolver.isEnglish(locale);
    final style = english ? AppTheme.latin : AppTheme.thai;
    final cta = data.isIdle
        ? (data.route == '/games'
            ? (english ? 'Play Games' : 'ไปเล่น Games')
            : (english ? 'Keep learning' : 'เรียนต่อ'))
        : (english ? 'View report' : 'ดูรายงาน');
    final secondary = data.archive;

    final button = SizedBox(
      width: double.infinity,
      height: 36,
      child: secondary
          ? OutlinedButton(
              onPressed: onTap,
              style: OutlinedButton.styleFrom(
                foregroundColor: WeeklyReportColors.ink,
                backgroundColor: WeeklyReportColors.card,
                side: const BorderSide(color: WeeklyReportColors.line),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(cta, style: style(fontSize: 13, fontWeight: FontWeight.w700)),
            )
          : FilledButton(
              onPressed: onTap,
              style: FilledButton.styleFrom(
                backgroundColor: WeeklyReportColors.accent,
                foregroundColor: WeeklyReportColors.accentText,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(cta, style: style(fontSize: 13, fontWeight: FontWeight.w700)),
            ),
    );

    final time = timeLabel == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              timeLabel!,
              style: AppTheme.latin(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: WeeklyReportColors.muted,
              ),
            ),
          );

    // Idle week: quiet card — no icon, no report extras.
    if (data.isIdle) {
      return _Shell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              data.title,
              style: style(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: WeeklyReportColors.ink,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              data.body,
              style: style(
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: WeeklyReportColors.muted,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 12),
            button,
            if (time != null) time,
          ],
        ),
      );
    }

    return _Shell(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: WeeklyReportColors.iconBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.bar_chart_rounded,
              size: 20,
              color: WeeklyReportColors.ink,
            ),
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
                        data.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: style(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: WeeklyReportColors.ink,
                        ),
                      ),
                    ),
                    if (unread) ...[
                      const SizedBox(width: 6),
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: WeeklyReportColors.ink,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  data.body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: style(
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    color: WeeklyReportColors.muted,
                    height: 1.35,
                  ),
                ),
                if (data.showDayBar) ...[
                  const SizedBox(height: 10),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 230),
                    child: WeeklyDayBar(
                      bits: data.activeDays!,
                      english: english,
                      compact: true,
                    ),
                  ),
                ],
                if (data.showNumbers && _numbersLine(data, english).isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    _numbersLine(data, english),
                    style: style(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: WeeklyReportColors.ink,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                button,
                if (time != null) time,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Shell extends StatelessWidget {
  const _Shell({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: WeeklyReportColors.card,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: WeeklyReportColors.line),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Seven day circles (จ–อา), label on top. Done days are filled with the
/// accent and a white check; [compact] is the inbox size (20 vs 30).
class WeeklyDayBar extends StatelessWidget {
  const WeeklyDayBar({
    super.key,
    required this.bits,
    this.english = false,
    this.compact = false,
  });

  final String bits;
  final bool english;
  final bool compact;

  static const _th = ['จ', 'อ', 'พ', 'พฤ', 'ศ', 'ส', 'อา'];
  static const _en = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final labels = english ? _en : _th;
    final circle = compact ? 20.0 : 30.0;
    final check = compact ? 12.0 : 15.0;
    return Row(
      children: [
        for (var i = 0; i < 7; i += 1) ...[
          if (i > 0) const SizedBox(width: 4),
          Expanded(
            child: Builder(builder: (context) {
              final done = i < bits.length && bits[i] == '1';
              return Semantics(
                label: '${labels[i]} ${done ? (english ? 'studied' : 'มาเรียน') : (english ? 'missed' : 'ไม่ได้เรียน')}',
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      labels[i],
                      style: (english ? AppTheme.latin : AppTheme.thai)(
                        fontSize: compact ? 10 : 11,
                        fontWeight: FontWeight.w600,
                        color: WeeklyReportColors.muted,
                      ),
                    ),
                    SizedBox(height: compact ? 3 : 4),
                    Container(
                      width: circle,
                      height: circle,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: done
                            ? WeeklyReportColors.accent
                            : WeeklyReportColors.card,
                        border: Border.all(
                          color: done
                              ? WeeklyReportColors.accent
                              : WeeklyReportColors.line,
                          width: 1.5,
                        ),
                      ),
                      child: done
                          ? Icon(
                              Icons.check_rounded,
                              size: check,
                              color: WeeklyReportColors.accentText,
                            )
                          : null,
                    ),
                  ],
                ),
              );
            }),
          ),
        ],
      ],
    );
  }
}

String _numbersLine(WeeklyInboxCardData data, bool english) {
  final parts = <String>[];
  if (data.sentences != null && data.sentences! > 0) {
    parts.add(english ? '${data.sentences} sentences' : '${data.sentences} ประโยค');
  }
  if (data.minutes != null && data.minutes! > 0) {
    parts.add(english ? '${data.minutes} min' : '${data.minutes} นาที');
  }
  if (data.words != null && data.words! > 0) {
    parts.add(english ? '${data.words} new words' : '${data.words} คำใหม่');
  }
  return parts.join(' · ');
}
