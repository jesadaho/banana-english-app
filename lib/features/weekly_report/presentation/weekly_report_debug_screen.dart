import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../debug/weekly_report_fixtures.dart';
import 'weekly_inbox_card.dart';
import 'weekly_report_colors.dart';
import 'weekly_report_screen.dart';

class WeeklyReportDebugScreen extends ConsumerWidget {
  const WeeklyReportDebugScreen({super.key, this.stateId});

  final String? stateId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final state = stateId ?? '';
    if (state.isEmpty) {
      return _Picker(locale: locale);
    }
    return _Preview(state: state, locale: locale);
  }
}

class _Picker extends StatelessWidget {
  const _Picker({required this.locale});

  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    final english = ContentLocaleResolver.isEnglish(locale);
    return Scaffold(
      backgroundColor: WeeklyReportColors.page,
      appBar: AppBar(
        backgroundColor: WeeklyReportColors.page,
        foregroundColor: WeeklyReportColors.ink,
        elevation: 0,
        title: Text(
          english ? 'Preview weekly report' : 'Preview weekly report',
          style: AppTheme.thai(
            fontWeight: FontWeight.w800,
            color: WeeklyReportColors.primary,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          for (final id in weeklyDebugStates)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: FilledButton.tonal(
                onPressed: () => context.push('/debug/weekly-report?state=$id'),
                style: FilledButton.styleFrom(
                  backgroundColor: WeeklyReportColors.card,
                  foregroundColor: WeeklyReportColors.ink,
                  side: const BorderSide(color: WeeklyReportColors.border),
                ),
                child: Text(id, style: AppTheme.latin(fontWeight: FontWeight.w700)),
              ),
            ),
        ],
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.state, required this.locale});

  final String state;
  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    if (state == 'inbox') {
      return Scaffold(
        backgroundColor: WeeklyReportColors.page,
        appBar: AppBar(
          backgroundColor: WeeklyReportColors.page,
          elevation: 0,
          foregroundColor: WeeklyReportColors.ink,
          title: Text(
            'Inbox',
            style: AppTheme.thai(
              fontWeight: FontWeight.w800,
              color: WeeklyReportColors.primary,
            ),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            WeeklyInboxCard(
              data: weeklyInboxLatest,
              locale: locale,
              timeLabel: 'เมื่อสักครู่',
              onTap: () {},
            ),
            const SizedBox(height: 12),
            WeeklyInboxCard(
              data: weeklyInboxArchive,
              locale: locale,
              unread: false,
              onTap: () {},
            ),
          ],
        ),
      );
    }
    if (state == 'push') {
      return Scaffold(
        backgroundColor: const Color(0xFF1C1C1E),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          foregroundColor: Colors.white,
        ),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF2C2C2E),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    weeklyInboxLatest.title,
                    style: AppTheme.thai(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    weeklyInboxLatest.body,
                    style: AppTheme.thai(
                      fontSize: 13,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            WeeklyInboxCard(
              data: weeklyInboxIdle,
              locale: locale,
              onTap: () {},
            ),
          ],
        ),
      );
    }
    if (state == 'loading' || state == 'error') {
      return WeeklyReportScreen(
        weekKey: 'preview',
        previewState: state,
      );
    }
    final report = weeklyReportFixtures[state];
    return WeeklyReportScreen(
      weekKey: report?.weekKey ?? 'preview',
      preview: report ?? weeklyReportFixtures['active'],
    );
  }
}
