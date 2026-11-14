import 'package:banana_english/features/in_on_at/domain/in_on_at_item.dart';
import 'package:banana_english/features/in_on_at/presentation/widgets/in_on_at_miss_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _july = InOnAtItem(
  id: 't1',
  topic: 'time',
  prompt: '___ July.',
  word: 'July',
  answer: 'in',
  level: 1,
  trap: false,
  category: 'month',
  reasonTh: 'เดือนเป็นช่วงเวลายาว ใช้ in',
  sentence: 'My birthday is ___ July.',
);

Future<void> _pump(WidgetTester tester, InOnAtRoundResult round) {
  return tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        home: Scaffold(body: InOnAtMissSheet(round: round)),
      ),
    ),
  );
}

void main() {
  testWidgets('explains the right answer and why the spoken one is wrong',
      (tester) async {
    await _pump(
      tester,
      const InOnAtRoundResult(item: _july, success: false, heardPrep: 'on'),
    );
    expect(find.text('ทำไมต้อง in?'), findsOneWidget);
    expect(find.text('on July'), findsOneWidget);
    expect(find.text('in July'), findsOneWidget);
    expect(find.text('เดือนเป็นช่วงเวลายาว ใช้ in'), findsOneWidget);
    expect(find.textContaining('on ใช้กับ วัน · วันที่'), findsOneWidget);
  });

  testWidgets('without a spoken preposition shows only the reason',
      (tester) async {
    await _pump(
      tester,
      const InOnAtRoundResult(item: _july, success: false),
    );
    expect(find.text('คุณพูด'), findsNothing);
    expect(find.text('เดือนเป็นช่วงเวลายาว ใช้ in'), findsOneWidget);
  });
}
