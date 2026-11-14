import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/speaking_tree_stage.dart';

const streakPreviewMilestoneDays = <int>[1, 3, 7, 14, 30, 60, 100];
const streakPreviewRegularDays = <int>[2, 4, 5, 8, 10, 15, 20, 31, 45, 61, 80];

Future<int?> showStreakPreviewDayPicker(BuildContext context) {
  return showDialog<int>(
    context: context,
    builder: (context) => const StreakPreviewDayPickerDialog(),
  );
}

class StreakPreviewDayPickerDialog extends StatefulWidget {
  const StreakPreviewDayPickerDialog({super.key});

  @override
  State<StreakPreviewDayPickerDialog> createState() =>
      _StreakPreviewDayPickerDialogState();
}

class _StreakPreviewDayPickerDialogState
    extends State<StreakPreviewDayPickerDialog> {
  static const _defaultDay = 1;
  late final TextEditingController _customController;
  int _selectedDay = _defaultDay;

  @override
  void initState() {
    super.initState();
    _customController = TextEditingController(text: '$_defaultDay');
  }

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  void _selectDay(int day) {
    setState(() {
      _selectedDay = day;
      _customController.text = '$day';
    });
  }

  void _applyCustom({bool rewriteField = false}) {
    final parsed = int.tryParse(_customController.text.trim());
    if (parsed == null) return;
    final next = parsed.clamp(1, 999);
    if (next == _selectedDay && !rewriteField) return;
    setState(() {
      _selectedDay = next;
      if (rewriteField) _customController.text = '$next';
    });
  }

  void _open() {
    _applyCustom(rewriteField: true);
    Navigator.of(context).pop(_selectedDay);
  }

  @override
  Widget build(BuildContext context) {
    final stage = speakingTreeStageFor(_selectedDay);
    final milestone = isSpeakingTreeMilestone(_selectedDay);

    return AlertDialog(
      title: Text(
        'Preview streak',
        style: AppTheme.thai(fontWeight: FontWeight.w800),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'พิมพ์วันเอง หรือเลือกชิป แล้วค่อยเปิดหน้า',
              style: AppTheme.thai(
                fontSize: 14,
                color: AppColors.mutedGray,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _customController,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Day',
                hintText: 'เช่น 2, 10, 31',
                isDense: true,
              ),
              onChanged: (_) => _applyCustom(),
              onSubmitted: (_) => _open(),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Milestone',
              style: AppTheme.thai(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.mutedGray,
              ),
            ),
            const SizedBox(height: 6),
            _DayChipWrap(
              days: streakPreviewMilestoneDays,
              selectedDay: _selectedDay,
              onSelected: _selectDay,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'วันธรรมดา',
              style: AppTheme.thai(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.mutedGray,
              ),
            ),
            const SizedBox(height: 6),
            _DayChipWrap(
              days: streakPreviewRegularDays,
              selectedDay: _selectedDay,
              onSelected: _selectDay,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              milestone
                  ? '${stage.title} · milestone day $_selectedDay'
                  : '${stage.title} · day $_selectedDay',
              style: AppTheme.thai(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.charcoal,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('ยกเลิก'),
        ),
        FilledButton(
          onPressed: _open,
          child: const Text('เปิดหน้า'),
        ),
      ],
    );
  }
}

class _DayChipWrap extends StatelessWidget {
  const _DayChipWrap({
    required this.days,
    required this.selectedDay,
    required this.onSelected,
  });

  final List<int> days;
  final int selectedDay;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final day in days)
          ChoiceChip(
            label: Text('Day $day'),
            selected: selectedDay == day,
            onSelected: (_) => onSelected(day),
          ),
      ],
    );
  }
}
