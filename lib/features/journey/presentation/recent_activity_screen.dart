import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../../domain/entities/entities.dart';
import 'widgets/activity_date_strip.dart';
import 'widgets/activity_list_tile.dart';

class RecentActivityScreen extends ConsumerStatefulWidget {
  const RecentActivityScreen({super.key});

  @override
  ConsumerState<RecentActivityScreen> createState() =>
      _RecentActivityScreenState();
}

class _RecentActivityScreenState extends ConsumerState<RecentActivityScreen> {
  late DateTime _month;
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
  }

  String? get _selectedDateKey {
    final d = _selectedDate;
    if (d == null) return null;
    return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final daysAsync = ref.watch(
      activityDaysProvider((year: _month.year, month: _month.month)),
    );
    final listAsync = ref.watch(
      activityListProvider((date: _selectedDateKey, limit: 50)),
    );

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.sm,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.white,
                      foregroundColor: AppColors.charcoal,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: AppColors.cardBorder),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      ContentLocaleResolver.recentActivityTitle(locale),
                      textAlign: TextAlign.center,
                      style: AppTheme.thai(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.landingBrown,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: daysAsync.when(
                data: (dates) => ActivityDateStrip(
                  month: _month,
                  selectedDate: _selectedDate ?? DateTime.now(),
                  activeDates: dates.toSet(),
                  onMonthChanged: (m) => setState(() {
                    _month = m;
                    _selectedDate = null;
                  }),
                  onDateSelected: (d) => setState(() {
                    if (_selectedDate != null &&
                        _selectedDate!.year == d.year &&
                        _selectedDate!.month == d.month &&
                        _selectedDate!.day == d.day) {
                      _selectedDate = null;
                    } else {
                      _selectedDate = d;
                    }
                  }),
                ),
                loading: () => const LoadingShimmer(height: 120),
                error: (_, __) => const SizedBox.shrink(),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.landingBrown,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    ContentLocaleResolver.allMissionsFilterLabel(locale),
                    style: AppTheme.thai(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.white,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: listAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    children: [
                      LoadingShimmer(height: 88),
                      SizedBox(height: AppSpacing.md),
                      LoadingShimmer(height: 88),
                    ],
                  ),
                ),
                error: (_, __) => Center(
                  child: Text(
                    ContentLocaleResolver.journeyLoadFailed(locale),
                    style: AppTheme.thai(
                      fontSize: 15,
                      color: AppColors.mutedGray,
                    ),
                  ),
                ),
                data: (page) {
                  if (page.items.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: Text(
                          ContentLocaleResolver.activityEmpty(locale),
                          textAlign: TextAlign.center,
                          style: AppTheme.thai(
                            fontSize: 15,
                            color: AppColors.mutedGray,
                          ),
                        ),
                      ),
                    );
                  }
                  return _TimelineList(
                    items: page.items,
                    locale: locale,
                    onTap: (item) {
                      if (!item.hasDetails) return;
                      context.push(
                        '/journey/mission-details/${item.sessionId}',
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineList extends StatelessWidget {
  const _TimelineList({
    required this.items,
    required this.locale,
    required this.onTap,
  });

  final List<ActivityItem> items;
  final ContentLocale locale;
  final ValueChanged<ActivityItem> onTap;

  @override
  Widget build(BuildContext context) {
    final sorted = [...items]
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));

    final groups = <String, List<ActivityItem>>{};
    for (final item in sorted) {
      final label = activityRelativeDayLabel(item.completedAt, locale);
      groups.putIfAbsent(label, () => []).add(item);
    }

    final entries = groups.entries.toList();

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      itemCount: entries.length,
      itemBuilder: (context, groupIndex) {
        final entry = entries[groupIndex];
        return Padding(
          padding: EdgeInsets.only(
            bottom: groupIndex < entries.length - 1 ? AppSpacing.lg : 0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      color: AppColors.accentGreen,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    entry.key,
                    style: AppTheme.thai(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.mutedGray,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              for (var i = 0; i < entry.value.length; i++) ...[
                if (i > 0) const SizedBox(height: AppSpacing.md),
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          width: 2,
                          margin: const EdgeInsets.only(left: 4, right: 14),
                          color: AppColors.skillTrack,
                        ),
                        Expanded(
                          child: ActivityTimelineCard(
                            item: entry.value[i],
                            locale: locale,
                            onTap: entry.value[i].hasDetails
                                ? () => onTap(entry.value[i])
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
