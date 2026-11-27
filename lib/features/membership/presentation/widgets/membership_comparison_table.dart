import 'package:flutter/material.dart';

import '../membership_copy.dart';
import '../membership_theme.dart';

/// Free vs plan perks table (`perks()` in the mock).
class MembershipComparisonTable extends StatelessWidget {
  const MembershipComparisonTable({
    super.key,
    required this.plan,
    this.earlyBird = false,
  });

  final MembershipPlan plan;
  final bool earlyBird;

  static const _rows = [
    ('กล้วยต่อวัน', '5 ลูก', '24 ลูก', 'ไม่จำกัด*'),
    ('ไม่มีโฆษณา', '✕', '✓', '✓'),
    ('Free Talk กับ\nBanana Teacher', '✕', '✓', '✓'),
    ('ปลดล็อกทุกบทเรียน', '✕', '✓', '✓'),
    ('ปลดล็อกทุก minigame', '✕', '✓', '✓'),
    ('Banana Original Series', '✕', '✓', '✓'),
    ('Live Talk + ซับ CC', '✓', '✓', '✓'),
    ('แปลไทยอัตโนมัติ\nใน Live Talk', '✕', '✕', '✓'),
    ('Story', '✕', '✓', '✓'),
  ];

  /// Index where the “Future Features” band starts (Story only).
  static const _futureFeaturesFrom = 8;

  static const _border = BorderSide(color: Color(0xFF393A42));

  @override
  Widget build(BuildContext context) {
    final palette = MembershipPalette.of(plan);
    final name = plan == MembershipPlan.pro ? 'Pro' : 'Pro Max';

    Widget value(String v, {required bool active}) {
      if (v == '✓') {
        return Text('✓',
            semanticsLabel: 'มีสิทธิ์',
            style: membershipText(20,
                color: active ? palette.accent : MembershipColors.text));
      }
      if (v == '✕') {
        return Text('✕',
            semanticsLabel: 'ไม่มีสิทธิ์',
            style: membershipText(15, color: const Color(0xFF777982)));
      }
      return Text(v,
          textAlign: TextAlign.center,
          style: membershipText(10,
              color: active ? palette.accent : MembershipColors.text,
              weight: active ? FontWeight.w700 : FontWeight.w400));
    }

    Widget line({
      required Widget label,
      required Widget free,
      required Widget planCell,
      required bool last,
      bool head = false,
    }) {
      final bottom = last ? BorderSide.none : _border;
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 40,
              child: Container(
                decoration: BoxDecoration(border: Border(bottom: bottom)),
                padding:
                    const EdgeInsets.symmetric(vertical: 13, horizontal: 5),
                alignment: Alignment.centerLeft,
                child: label,
              ),
            ),
            Expanded(
              flex: 30,
              child: Container(
                decoration: BoxDecoration(border: Border(bottom: bottom)),
                padding:
                    const EdgeInsets.symmetric(vertical: 13, horizontal: 3),
                alignment: Alignment.center,
                child: free,
              ),
            ),
            Expanded(
              flex: 30,
              child: Container(
                decoration: BoxDecoration(
                  color: palette.tint,
                  border: Border(bottom: bottom),
                  borderRadius: head
                      ? const BorderRadius.vertical(top: Radius.circular(12))
                      : last
                          ? const BorderRadius.vertical(
                              bottom: Radius.circular(12))
                          : null,
                ),
                padding:
                    const EdgeInsets.symmetric(vertical: 13, horizontal: 3),
                alignment: Alignment.center,
                child: planCell,
              ),
            ),
          ],
        ),
      );
    }

    final children = <Widget>[
      line(
        head: true,
        last: false,
        label: Text('สิทธิ์สมาชิก',
            style: membershipText(10, weight: FontWeight.w700)),
        free: Text('ฟรี', style: membershipText(10, weight: FontWeight.w700)),
        planCell: Text(name,
            style: membershipText(10,
                weight: FontWeight.w700, color: palette.accent)),
      ),
    ];
    for (var i = 0; i < _rows.length; i++) {
      final (label, free, pro, max) = _rows[i];
      if (i == _futureFeaturesFrom) {
        children.add(Container(
          width: double.infinity,
          alignment: Alignment.centerLeft,
          color: const Color(0xFF292B32),
          padding: const EdgeInsets.fromLTRB(5, 13, 5, 7),
          child: Text.rich(TextSpan(children: [
            TextSpan(
              text: 'Future Features ',
              style: membershipText(10,
                  weight: FontWeight.w700,
                  color: const Color(0xFFC2C5D1),
                  letterSpacing: 0.3),
            ),
            TextSpan(
              text: '· เร็ว ๆ นี้',
              style: membershipText(10, color: const Color(0xFF9699A4)),
            ),
          ])),
        ));
      }
      children.add(line(
        last: i == _rows.length - 1,
        label: Text(label, style: membershipText(10, height: 1.6)),
        free: value(free, active: false),
        planCell: value(plan == MembershipPlan.pro ? pro : max, active: true),
      ));
    }

    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(earlyBird ? 'Pro Max ได้อะไรบ้าง' : 'เลือกสิทธิ์ที่เหมาะกับคุณ',
              style: membershipText(15, weight: FontWeight.w700)),
          const SizedBox(height: 5),
          Text(
            earlyBird
                ? 'ทุกอย่างในแอป แบบไม่มีขีดจำกัด'
                : 'ฟรี / $name ต่างกันอย่างไร',
            style: membershipText(10, color: MembershipColors.muted),
          ),
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              color: MembershipColors.surface,
              border: Border.all(color: const Color(0xFF3D3E45)),
              borderRadius: BorderRadius.circular(18),
            ),
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            child: Column(children: children),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 10, 2, 0),
            child: Text(
              plan == MembershipPlan.proMax
                  ? '${MembershipCopy.futureFeaturesNote}\n${MembershipCopy.unlimitedBananaNote}'
                  : MembershipCopy.futureFeaturesNote,
              style: membershipText(9,
                  color: const Color(0xFFA5A6AD), height: 1.7),
            ),
          ),
        ],
      ),
    );
  }
}
