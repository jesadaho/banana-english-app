import 'package:banana_english/core/constants/app_constants.dart';
import 'package:banana_english/core/providers/app_providers.dart';
import 'package:banana_english/domain/entities/entities.dart';
import 'package:banana_english/features/learn/data/foundation_path_providers.dart';
import 'package:banana_english/features/learn/domain/foundation_path.dart';
import 'package:banana_english/features/learn/presentation/learn_lesson_intro_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

FoundationPath _path() {
  return const FoundationPath(
    pathId: 'foundation_v7',
    version: 1,
    progress: FoundationPathProgress(
      completedNodeIds: {},
      currentNodeId: 'v7_u01n01',
      completedCount: 0,
      totalCount: 3,
    ),
    chapters: [
      FoundationPathChapter(
        id: 'v7_u01',
        number: 1,
        emoji: '👋',
        titleEn: 'Hello & My Name',
        titleTh: 'สวัสดีและชื่อของฉัน',
        items: [
          FoundationPathNode(
            id: 'v7_u01n01',
            code: '1.1',
            titleEn: 'Greetings',
            titleTh: 'การทักทาย',
            type: FoundationNodeType.lesson,
            countsTowardProgress: true,
            unlockAfterNodeIds: [],
            lessonId: 'greetings',
          ),
        ],
      ),
      FoundationPathChapter(
        id: 'v7_u03',
        number: 3,
        emoji: '🙂',
        titleEn: 'I Am, You Are',
        titleTh: 'ฉันคือ / คุณคือ',
        items: [
          FoundationPathNode(
            id: 'v7_u03n01',
            code: '3.2',
            titleEn: 'I Am / You Are',
            titleTh: 'I am / You are',
            type: FoundationNodeType.lesson,
            countsTowardProgress: true,
            unlockAfterNodeIds: [],
            lessonId: 'fnd_v7_i_am_you_are',
          ),
        ],
      ),
    ],
  );
}

const _progress = LessonProgress(
  bananaCost: 1,
  lessonReward: LessonRewardInfo(xp: 5, seeds: 2),
  completedCount: 0,
  totalPlayable: 2,
  currentLessonId: 'greetings',
  lessons: [],
);

Future<void> _pumpIntro(
  WidgetTester tester, {
  required String lessonId,
  String? uiVersion,
  String apiEnvironment = 'production',
}) async {
  tester.view.physicalSize = const Size(430, 932);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  SharedPreferences.setMockInitialValues({
    if (uiVersion != null) AppConstants.uiVersionKey: uiVersion,
    AppConstants.apiEnvironmentKey: apiEnvironment,
    AppConstants.contentLocaleKey: 'th',
    AppConstants.bananaBalanceKey: 12,
  });
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        foundationV2PathProvider.overrideWith((ref) async => _path()),
        lessonProgressProvider.overrideWith((ref) async => _progress),
        lessonQuoteProvider.overrideWith(
          (ref, id) async => LessonQuote(
            lessonId: id,
            bananaCost: 1,
            completed: false,
          ),
        ),
      ],
      child: MaterialApp(
        home: LearnLessonIntroScreen(lessonId: lessonId),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('default intro is the v2 lesson intro', (tester) async {
    await _pumpIntro(tester, lessonId: 'greetings');
    expect(find.text('Lesson 1.1'), findsOneWidget);
    expect(find.text('ระดับง่าย'), findsNothing);
  });

  testWidgets('an explicit v1 choice keeps the current lesson intro',
      (tester) async {
    await _pumpIntro(tester, lessonId: 'greetings', uiVersion: 'v1');
    expect(find.text('ระดับง่าย'), findsOneWidget);
    expect(find.text('Lesson 1.1'), findsNothing);
  });

  testWidgets('v2 uses the new intro for chapter 1', (tester) async {
    await _pumpIntro(tester, lessonId: 'greetings', uiVersion: 'v2');
    expect(find.text('Lesson 1.1'), findsOneWidget);
    expect(find.text('เริ่มบทเรียน'), findsOneWidget);
    expect(find.text('ระดับง่าย'), findsNothing);
  });

  testWidgets('v2 uses the new intro for chapter 3', (tester) async {
    await _pumpIntro(
      tester,
      lessonId: 'fnd_v7_i_am_you_are',
      uiVersion: 'v2',
    );
    expect(find.text('Lesson 3.2'), findsOneWidget);
    expect(find.text('ระดับง่าย'), findsNothing);
  });
}
