import 'package:banana_english/features/ui_v2/presentation/flutter_teacher/flutter_teacher_room.dart';
import 'package:banana_english/features/ui_v2/presentation/flutter_teacher/teacher_b_paint.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('flutter teacher room paints the classroom pose', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 390,
            height: 240,
            child: FlutterTeacherRoom(mood: 'wave', mouth: 0.4),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(FlutterTeacherRoom), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('think sweat drop rounds downward', () {
    final bounds = thinkSweatDropPath().getBounds();
    expect(bounds.top, lessThan(-70));
    expect(bounds.bottom, greaterThan(70));
  });
}
