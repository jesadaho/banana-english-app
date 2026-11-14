import 'package:banana_english/core/constants/app_constants.dart';
import 'package:banana_english/core/providers/app_providers.dart';
import 'package:banana_english/domain/entities/entities.dart';
import 'package:banana_english/features/learn/data/foundation_path_providers.dart';
import 'package:banana_english/features/learn/domain/foundation_path.dart';
import 'package:banana_english/features/learn/presentation/widgets/basics_course_card.dart';
import 'package:banana_english/features/learn/presentation/widgets/foundation_map/foundation_path_map_view.dart';
import 'package:banana_english/features/train/presentation/train_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

FoundationPath _fixturePath() {
  const greetings = FoundationPathNode(
    id: 'greetings',
    code: '1.1',
    titleEn: 'Greetings',
    titleTh: 'การทักทาย',
    type: FoundationNodeType.lesson,
    countsTowardProgress: true,
    unlockAfterNodeIds: [],
    estimatedMinutes: 5,
  );
  const intros = FoundationPathNode(
    id: 'introductions',
    code: '1.2',
    titleEn: 'Introductions',
    titleTh: 'การแนะนำตัว',
    type: FoundationNodeType.lesson,
    countsTowardProgress: true,
    unlockAfterNodeIds: ['greetings'],
    estimatedMinutes: 3,
  );
  return const FoundationPath(
    pathId: 'foundation_v2',
    version: 4,
    chapters: [
      FoundationPathChapter(
        id: 'ch1',
        number: 1,
        emoji: '👋',
        titleEn: 'First Conversation',
        titleTh: 'บทสนทนาแรก',
        items: [greetings, intros],
      ),
    ],
    progress: FoundationPathProgress(
      completedNodeIds: {},
      currentNodeId: 'greetings',
      completedCount: 0,
      totalCount: 2,
    ),
  );
}

const _emptyProgress = LessonProgress(
  bananaCost: 0,
  lessonReward: LessonRewardInfo(xp: 0, seeds: 0),
  completedCount: 0,
  totalPlayable: 2,
  currentLessonId: 'greetings',
  lessons: [],
);

Future<void> _pumpTrain(
  WidgetTester tester, {
  bool? pathMap,
}) async {
  SharedPreferences.setMockInitialValues({
    if (pathMap != null) AppConstants.debugFoundationPathMapKey: pathMap,
    AppConstants.bananaBalanceKey: 4,
  });
  final prefs = await SharedPreferences.getInstance();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        foundationV2PathProvider.overrideWith((ref) async => _fixturePath()),
        lessonProgressProvider.overrideWith((ref) async => _emptyProgress),
        streakProvider.overrideWith((ref) async => 0),
        unreadNotificationCountProvider.overrideWith((ref) async => 0),
        userProfileProvider.overrideWith(
          (ref) async => const UserProfile(
            displayName: 'เพื่อน',
            bananaBalance: 4,
            xpBalance: 0,
            bananaSeedBalance: 0,
            streakDays: 1,
            dailyUsedToday: false,
            onboardingCompleted: true,
          ),
        ),
      ],
      child: const MaterialApp(
        home: Scaffold(body: TrainScreen()),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Train Learn tab keeps the accordion when the map flag is off',
      (tester) async {
    await _pumpTrain(tester, pathMap: false);

    expect(find.byType(BasicsCourseCard), findsOneWidget);
    expect(find.byType(FoundationPathMapView), findsNothing);
  });

  testWidgets('Train Learn tab shows the node path by default', (tester) async {
    await _pumpTrain(tester);

    expect(find.byKey(const Key('foundation_path_map')), findsOneWidget);
    expect(find.byType(BasicsCourseCard), findsNothing);
    expect(
      find.text('CHAPTER 1').evaluate().isNotEmpty
          ? find.text('CHAPTER 1')
          : find.text('บทที่ 1'),
      findsOneWidget,
    );
    expect(
      find.text('First Conversation').evaluate().isNotEmpty
          ? find.text('First Conversation')
          : find.text('บทสนทนาแรก'),
      findsOneWidget,
    );
  });
}
