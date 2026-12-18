import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';

typedef LiveTalkCreateSettings = ({
  int speakerCap,
  bool scheduled,
  DateTime? startsAt,
});

const liveTalkDefaultSettings = (
  speakerCap: 8,
  scheduled: false,
  startsAt: null as DateTime?,
);

class LiveTalkCreateOptions extends StatelessWidget {
  const LiveTalkCreateOptions({
    super.key,
    required this.value,
    required this.english,
    required this.enabled,
    required this.onChanged,
  });

  final LiveTalkCreateSettings value;
  final bool english;
  final bool enabled;
  final ValueChanged<LiveTalkCreateSettings> onChanged;

  void _setScheduled(bool scheduled) {
    final now = DateTime.now();
    final suggested =
        DateTime(now.year, now.month, now.day, now.hour, now.minute)
            .add(const Duration(minutes: 6));
    onChanged((
      speakerCap: value.speakerCap,
      scheduled: scheduled,
      startsAt: scheduled ? value.startsAt ?? suggested : null,
    ));
  }

  Future<void> _chooseStart(BuildContext context) async {
    final now = DateTime.now();
    final current = value.startsAt ?? now;
    final day = await showDatePicker(
      context: context,
      initialDate: current.isBefore(now) ? now : current,
      firstDate: now,
      lastDate: DateTime(now.year, now.month, now.day + 1),
    );
    if (day == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (time == null || !context.mounted) return;
    onChanged((
      speakerCap: value.speakerCap,
      scheduled: true,
      startsAt: DateTime(day.year, day.month, day.day, time.hour, time.minute),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final style = english ? AppTheme.latin : AppTheme.thai;
    final labels = MaterialLocalizations.of(context);
    final startsAt = value.startsAt;
    final invalid = startsAt != null && !startsAt.isAfter(DateTime.now());
    final pickLabel = startsAt == null
        ? (english ? 'Choose a start time' : 'เลือกเวลาเริ่มคุย')
        : '${labels.formatShortDate(startsAt)} · ${labels.formatTimeOfDay(TimeOfDay.fromDateTime(startsAt), alwaysUse24HourFormat: true)}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<int>(
          initialValue: value.speakerCap,
          decoration: InputDecoration(
            labelText: english
                ? 'Max speakers (including host)'
                : 'ผู้พูดสูงสุด (รวม Host)',
            border: const OutlineInputBorder(),
          ),
          items: [
            for (var n = 3; n <= 10; n++)
              DropdownMenuItem(value: n, child: Text('$n')),
          ],
          onChanged: !enabled
              ? null
              : (cap) {
                  if (cap == null) return;
                  onChanged((
                    speakerCap: cap,
                    scheduled: value.scheduled,
                    startsAt: startsAt
                  ));
                },
        ),
        const SizedBox(height: 6),
        Text(
          english ? 'Up to 50 listeners' : 'ผู้ฟังได้สูงสุด 50 คน',
          style: style(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: Text(english ? 'Start now' : 'เปิดตอนนี้'),
              selected: !value.scheduled,
              onSelected: enabled ? (_) => _setScheduled(false) : null,
            ),
            ChoiceChip(
              label: Text(english ? 'Set start time' : 'ตั้งเวลาเปิด'),
              selected: value.scheduled,
              onSelected: enabled ? (_) => _setScheduled(true) : null,
            ),
          ],
        ),
        if (value.scheduled) ...[
          OutlinedButton.icon(
            onPressed: enabled ? () => _chooseStart(context) : null,
            icon: const Icon(Icons.schedule, size: 18),
            label: Text(pickLabel),
          ),
          Text(
            invalid
                ? (english
                    ? 'Choose a time in the future'
                    : 'เลือกเวลาเริ่มในอนาคต')
                : (english
                    ? 'People can enter the waiting room right away'
                    : 'เข้าห้องรอได้ทันที แล้วเริ่มคุยตามเวลาที่เลือก'),
            style: style(
              fontSize: 13,
              color: invalid
                  ? Theme.of(context).colorScheme.error
                  : AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}
