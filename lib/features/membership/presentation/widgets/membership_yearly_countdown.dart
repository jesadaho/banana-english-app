import 'dart:async';

import 'package:flutter/material.dart';

import '../../domain/yearly_offer_deadline.dart';
import '../membership_theme.dart';

const _minuteMs = Duration.millisecondsPerMinute;

/// The same deadline is used on the launch paywall and both yearly plan cards.
class MembershipYearlyCountdown extends StatefulWidget {
  const MembershipYearlyCountdown({
    super.key,
    required this.palette,
    this.compact = false,
    required this.endsAt,
    this.now = DateTime.now,
  });

  final MembershipPalette palette;
  final bool compact;

  /// Null hides the bar.
  final DateTime? endsAt;
  final DateTime Function() now;

  @override
  State<MembershipYearlyCountdown> createState() =>
      _MembershipYearlyCountdownState();
}

class _MembershipYearlyCountdownState extends State<MembershipYearlyCountdown> {
  Timer? _timer;

  int get _remainingMs {
    final endsAt = widget.endsAt;
    if (endsAt == null) return 0;
    return endsAt.difference(widget.now()).inMilliseconds;
  }

  @override
  void initState() {
    super.initState();
    _scheduleTick();
  }

  @override
  void didUpdateWidget(covariant MembershipYearlyCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.endsAt != widget.endsAt) {
      _timer?.cancel();
      _scheduleTick();
    }
  }

  void _scheduleTick() {
    final remaining = _remainingMs;
    if (remaining <= 0) return;

    // Round the readout up to a whole minute and update at its next boundary.
    final delay = (remaining - 1) % _minuteMs + 1;
    _timer = Timer(Duration(milliseconds: delay), () {
      setState(() {});
      _scheduleTick();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final endsAt = widget.endsAt;
    final remaining = _remainingMs;
    if (endsAt == null || remaining <= 0) return const SizedBox.shrink();

    final minutes = (remaining + _minuteMs - 1) ~/ _minuteMs;
    final days = minutes ~/ Duration.minutesPerDay;
    final hours = minutes ~/ Duration.minutesPerHour % Duration.hoursPerDay;
    final mins = minutes % Duration.minutesPerHour;
    final palette = widget.palette;
    String two(int value) => value.toString().padLeft(2, '0');
    final clock = Icon(Icons.schedule_rounded, size: 15, color: palette.accent);

    if (widget.compact) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.only(top: 7),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: MembershipColors.line)),
        ),
        child: Wrap(
          spacing: 8,
          runSpacing: 3,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text.rich(
              TextSpan(
                children: [
                  WidgetSpan(
                      alignment: PlaceholderAlignment.middle, child: clock),
                  TextSpan(
                    text: ' ราคาพิเศษรายปี',
                    style: membershipText(10, weight: FontWeight.w700),
                  ),
                  TextSpan(text: ' · ${yearlyOfferEndsDay(endsAt)}'),
                ],
              ),
              style: membershipText(10, color: MembershipColors.secondary),
            ),
            Text(
              '$days วัน ${two(hours)} ชม. ${two(mins)} นาที',
              style: membershipText(10,
                      weight: FontWeight.w700, color: palette.accent)
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ],
        ),
      );
    }

    final values = [(days, 'วัน'), (hours, 'ชม.'), (mins, 'นาที')];
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      decoration: BoxDecoration(
        color: palette.tint,
        border: Border.all(color: palette.accent.withValues(alpha: .25)),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: 8,
              runSpacing: 3,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text.rich(
                  TextSpan(children: [
                    WidgetSpan(
                        alignment: PlaceholderAlignment.middle, child: clock),
                    const TextSpan(text: ' ราคาพิเศษรายปีสิ้นสุดใน'),
                  ]),
                  style: membershipText(11, weight: FontWeight.w700),
                ),
                Text(
                  yearlyOfferEndsClock(endsAt),
                  style: membershipText(10, color: MembershipColors.secondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < values.length; i++) ...[
                if (i > 0) const SizedBox(width: 4),
                Expanded(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: MembershipColors.background.withValues(alpha: .5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Column(
                        children: [
                          Text(
                            two(values[i].$1),
                            style: membershipText(18,
                                    weight: FontWeight.w800,
                                    color: palette.accent)
                                .copyWith(fontFeatures: const [
                              FontFeature.tabularFigures()
                            ]),
                          ),
                          Text(values[i].$2, style: membershipText(10)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
