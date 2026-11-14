import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';

class ActivityDateStrip extends StatefulWidget {
  const ActivityDateStrip({
    super.key,
    required this.month,
    required this.selectedDate,
    required this.activeDates,
    required this.onMonthChanged,
    required this.onDateSelected,
  });

  final DateTime month;
  final DateTime selectedDate;
  final Set<String> activeDates;
  final ValueChanged<DateTime> onMonthChanged;
  final ValueChanged<DateTime> onDateSelected;

  @override
  State<ActivityDateStrip> createState() => _ActivityDateStripState();
}

class _ActivityDateStripState extends State<ActivityDateStrip> {
  static const _dayWidth = 40.0;
  static const _dayGap = 6.0;

  static const _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  final ScrollController _scrollController = ScrollController();

  String _dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  int get _focusDay {
    if (widget.selectedDate.year == widget.month.year &&
        widget.selectedDate.month == widget.month.month) {
      return widget.selectedDate.day;
    }
    final now = DateTime.now();
    if (now.year == widget.month.year && now.month == widget.month.month) {
      return now.day;
    }
    return 1;
  }

  void _scrollToFocusDay({bool animated = false}) {
    if (!_scrollController.hasClients) return;
    final daysInMonth =
        DateTime(widget.month.year, widget.month.month + 1, 0).day;
    final index = (_focusDay - 1).clamp(0, daysInMonth - 1);
    final itemExtent = _dayWidth + _dayGap;
    final viewport = _scrollController.position.viewportDimension;
    final maxExtent = _scrollController.position.maxScrollExtent;
    // Center the focused day in the viewport when possible.
    final target =
        (index * itemExtent - (viewport - _dayWidth) / 2).clamp(0.0, maxExtent);
    if (animated) {
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _scrollController.jumpTo(target);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToFocusDay());
  }

  @override
  void didUpdateWidget(covariant ActivityDateStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    final monthChanged = oldWidget.month.year != widget.month.year ||
        oldWidget.month.month != widget.month.month;
    final dayChanged = oldWidget.selectedDate.day != widget.selectedDate.day ||
        oldWidget.selectedDate.month != widget.selectedDate.month ||
        oldWidget.selectedDate.year != widget.selectedDate.year;
    if (monthChanged || dayChanged) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _scrollToFocusDay(animated: !monthChanged),
      );
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final daysInMonth =
        DateTime(widget.month.year, widget.month.month + 1, 0).day;
    final now = DateTime.now();

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => widget.onMonthChanged(
                  DateTime(widget.month.year, widget.month.month - 1),
                ),
                icon: const Icon(Icons.chevron_left_rounded),
                color: AppColors.charcoal,
              ),
              Expanded(
                child: Text(
                  '${_monthNames[widget.month.month - 1]} ${widget.month.year}',
                  textAlign: TextAlign.center,
                  style: AppTheme.latin(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.landingBrown,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => widget.onMonthChanged(
                  DateTime(widget.month.year, widget.month.month + 1),
                ),
                icon: const Icon(Icons.chevron_right_rounded),
                color: AppColors.charcoal,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 64,
            child: ListView.separated(
              controller: _scrollController,
              scrollDirection: Axis.horizontal,
              itemCount: daysInMonth,
              separatorBuilder: (_, __) => const SizedBox(width: _dayGap),
              itemBuilder: (context, index) {
                final day = index + 1;
                final date =
                    DateTime(widget.month.year, widget.month.month, day);
                final key = _dateKey(date);
                final selected = widget.selectedDate.year == date.year &&
                    widget.selectedDate.month == date.month &&
                    widget.selectedDate.day == date.day;
                final isToday = now.year == date.year &&
                    now.month == date.month &&
                    now.day == date.day;
                final hasActivity = widget.activeDates.contains(key);

                return GestureDetector(
                  onTap: () => widget.onDateSelected(date),
                  child: SizedBox(
                    width: _dayWidth,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.journeyProfileCard
                                : Colors.transparent,
                            shape: BoxShape.circle,
                            border: isToday && !selected
                                ? Border.all(
                                    color: AppColors.journeyProgress,
                                    width: 1.5,
                                  )
                                : null,
                          ),
                          child: Text(
                            '$day',
                            style: AppTheme.latin(
                              fontSize: 14,
                              fontWeight: selected || isToday
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: selected || isToday
                                  ? AppColors.landingBrown
                                  : AppColors.charcoal,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: hasActivity
                                ? AppColors.accentGreen
                                : Colors.transparent,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
