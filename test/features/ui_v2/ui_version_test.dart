import 'package:banana_english/core/config/api_config.dart';
import 'package:banana_english/core/constants/app_constants.dart';
import 'package:banana_english/features/learn/domain/foundation_path.dart';
import 'package:banana_english/features/ui_v2/domain/ui_v2_lesson_stats.dart';
import 'package:banana_english/features/ui_v2/domain/ui_version.dart';
import 'package:banana_english/domain/entities/entities.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

FoundationPath _path() {
  return FoundationPath(
    pathId: 'foundation_v7',
    version: 1,
    progress: const FoundationPathProgress(
      completedNodeIds: {},
      currentNodeId: 'v7_u01n01',
      completedCount: 0,
      totalCount: 4,
    ),
    chapters: [
      FoundationPathChapter(
        id: 'v7_u01',
        number: 1,
        emoji: '👋',
        titleEn: 'Hello & My Name',
        titleTh: 'สวัสดีและชื่อของฉัน',
        items: const [
          FoundationPathNode(
            id: 'v7_u01n01',
            code: '1.1',
            titleEn: 'Greetings',
            titleTh: 'การทักทาย',
            type: FoundationNodeType.lesson,
            countsTowardProgress: true,
            optional: false,
            comingSoon: false,
            unlockAfterNodeIds: [],
            lessonId: 'greetings',
          ),
          FoundationPathNode(
            id: 'v7_u01n03',
            code: '1.3',
            titleEn: 'First Conversation',
            titleTh: 'เปิดบทสนทนา',
            type: FoundationNodeType.sayIt,
            countsTowardProgress: true,
            optional: false,
            comingSoon: false,
            unlockAfterNodeIds: [],
            topicId: 'fnd_v2_first_conversation',
          ),
          FoundationPathNode(
            id: 'v7_u01n05',
            code: '1.5',
            titleEn: 'Meet Max',
            titleTh: 'พบกับ Max',
            type: FoundationNodeType.mission,
            countsTowardProgress: true,
            optional: false,
            comingSoon: false,
            unlockAfterNodeIds: [],
            simulationId: 'foundation_first_conversation',
          ),
        ],
      ),
      FoundationPathChapter(
        id: 'v7_u03',
        number: 3,
        emoji: '🙂',
        titleEn: 'I Am, You Are',
        titleTh: 'ฉันคือ / คุณคือ',
        items: const [
          FoundationPathNode(
            id: 'v7_u03n01',
            code: '3.2',
            titleEn: 'I Am / You Are',
            titleTh: 'I am / You are',
            type: FoundationNodeType.lesson,
            countsTowardProgress: true,
            optional: false,
            comingSoon: false,
            unlockAfterNodeIds: [],
            lessonId: 'fnd_v7_i_am_you_are',
          ),
        ],
      ),
    ],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ui version defaults to v2 until Settings picks v1', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    expect(
      readUiVersion(prefs, environment: ApiEnvironment.production),
      UiVersion.v2,
    );
    expect(
      readUiVersion(prefs, environment: ApiEnvironment.staging),
      UiVersion.v2,
    );
  });

  test('an explicit Settings choice wins over the v2 default', () async {
    SharedPreferences.setMockInitialValues({
      AppConstants.uiVersionKey: 'v1',
    });
    final prefs = await SharedPreferences.getInstance();
    expect(
      readUiVersion(prefs, environment: ApiEnvironment.staging),
      UiVersion.v1,
    );
  });

  test('v2 applies to Foundation path lessons and say it / new words', () {
    final path = _path();
    expect(
      uiV2LessonApplies(
        version: UiVersion.v1,
        lessonId: 'greetings',
        path: path,
      ),
      isFalse,
    );
    expect(
      uiV2LessonApplies(
        version: UiVersion.v2,
        lessonId: 'greetings',
        path: path,
      ),
      isTrue,
    );
    expect(
      uiV2LessonApplies(
        version: UiVersion.v2,
        lessonId: 'fnd_v7_i_am_you_are',
        path: path,
      ),
      isTrue,
    );
    expect(
      uiV2LessonApplies(
        version: UiVersion.v2,
        lessonId: 'foundation_first_conversation',
        path: path,
      ),
      isFalse,
    );
    expect(
      uiV2GameIntroApplies(
        version: UiVersion.v2,
        itemId: 'fnd_v2_first_conversation',
        kind: FoundationNodeType.sayIt,
        path: path,
      ),
      isTrue,
    );
    expect(
      uiV2GameIntroApplies(
        version: UiVersion.v2,
        itemId: 'new_words_how_i_feel',
        kind: FoundationNodeType.newWords,
        path: path,
      ),
      isFalse,
    );
  });

  testWidgets('v2 lessons share the bundled classroom cover', (tester) async {
    expect(uiV2LessonCoverAsset, 'assets/images/ui_v2/lesson-default.webp');
    final cover = await rootBundle.load(uiV2LessonCoverAsset);
    expect(cover.lengthInBytes, greaterThan(0));
  });

  test('v2 covers path practice nodes, including Adventure A2', () {
    FoundationPath pathFor({
      required String pathId,
      required FoundationNodeType type,
      required String contentId,
      String? poolId,
      String? lessonId,
    }) {
      return FoundationPath(
        pathId: pathId,
        version: 1,
        progress: FoundationPathProgress(
          completedNodeIds: const {},
          currentNodeId: contentId,
          completedCount: 0,
          totalCount: 1,
        ),
        chapters: [
          FoundationPathChapter(
            id: 'u1',
            number: 1,
            emoji: '🙂',
            titleEn: 'One',
            titleTh: 'หนึ่ง',
            items: [
              FoundationPathNode(
                id: contentId,
                code: '1.1',
                titleEn: 'Practice',
                titleTh: 'ฝึก',
                type: type,
                countsTowardProgress: true,
                optional: false,
                comingSoon: false,
                unlockAfterNodeIds: const [],
                poolId: poolId,
                lessonId: lessonId,
              ),
            ],
          ),
        ],
      );
    }

    final emoji = pathFor(
      pathId: 'foundation_v7',
      type: FoundationNodeType.emojiSpeak,
      contentId: 'fnd_v7_u03n02',
      poolId: 'fnd_v7_u03n02',
    );
    final seeAndSay = pathFor(
      pathId: 'foundation_v7',
      type: FoundationNodeType.describeIt,
      contentId: 'fnd_v7_u03n05',
      poolId: 'fnd_v7_u03n05',
    );
    final listenUp = pathFor(
      pathId: 'adventure_a2',
      type: FoundationNodeType.listenUp,
      contentId: 'a2_c01n08',
      poolId: 'a2_c01n08',
    );
    final pronunciation = pathFor(
      pathId: 'adventure_a2',
      type: FoundationNodeType.pronunciation,
      contentId: 'pron_final_s_1',
      lessonId: 'pron_final_s_1',
    );
    final a2Lesson = pathFor(
      pathId: 'adventure_a2',
      type: FoundationNodeType.lesson,
      contentId: 'a2_lesson',
      lessonId: 'a2_lesson',
    );

    expect(
      uiV2GameIntroApplies(
        version: UiVersion.v2,
        itemId: 'fnd_v7_u03n02',
        kind: FoundationNodeType.emojiSpeak,
        path: emoji,
      ),
      isTrue,
    );
    expect(
      uiV2GameIntroApplies(
        version: UiVersion.v2,
        itemId: 'fnd_v7_u03n05',
        kind: FoundationNodeType.describeIt,
        path: seeAndSay,
      ),
      isTrue,
    );
    expect(
      uiV2GameIntroApplies(
        version: UiVersion.v2,
        itemId: 'a2_c01n08',
        kind: FoundationNodeType.listenUp,
        path: listenUp,
      ),
      isTrue,
    );
    expect(
      uiV2LessonApplies(
        version: UiVersion.v2,
        lessonId: 'pron_final_s_1',
        path: pronunciation,
      ),
      isTrue,
    );
    expect(
      uiV2LessonApplies(
        version: UiVersion.v2,
        lessonId: 'a2_lesson',
        path: a2Lesson,
      ),
      isFalse,
    );
    expect(
      uiV2OwningPath(
        'a2_c01n08',
        foundation: emoji,
        adventure: listenUp,
      ),
      listenUp,
    );
  });

  test('v2 game intro covers a later Foundation say it node', () {
    final path = FoundationPath(
      pathId: 'foundation_v7',
      version: 1,
      progress: const FoundationPathProgress(
        completedNodeIds: {},
        currentNodeId: 'v7_u03n04',
        completedCount: 0,
        totalCount: 1,
      ),
      chapters: [
        const FoundationPathChapter(
          id: 'v7_u03',
          number: 3,
          emoji: '🙂',
          titleEn: 'I Am, You Are',
          titleTh: 'ฉันคือ / คุณคือ',
          items: const [
            FoundationPathNode(
              id: 'v7_u03n04',
              code: '3.5',
              titleEn: 'Tell Me About You',
              titleTh: 'เล่าเรื่องตัวเอง',
              type: FoundationNodeType.sayIt,
              countsTowardProgress: true,
              optional: false,
              comingSoon: false,
              unlockAfterNodeIds: [],
              topicId: 'fnd_v7_u03n04',
            ),
          ],
        ),
      ],
    );
    expect(
      uiV2GameIntroApplies(
        version: UiVersion.v2,
        itemId: 'fnd_v7_u03n04',
        kind: FoundationNodeType.sayIt,
        path: path,
      ),
      isTrue,
    );
  });

  test('lesson stats count spoken turns, accuracy, and elapsed time', () {
    final stats = captureUiV2LessonStats(
      lessonId: 'greetings',
      elapsedSec: 252,
      history: const [
        ChatTurn(speaker: ChatSpeaker.ai, textEn: 'Hello'),
        ChatTurn(
          speaker: ChatSpeaker.user,
          textEn: 'Hello',
          feedback: TurnFeedback(
            status: TurnFeedbackStatus.great,
            headlineTh: 'ดี',
          ),
        ),
        ChatTurn(
          speaker: ChatSpeaker.user,
          textEn: 'Hi',
          feedback: TurnFeedback(
            status: TurnFeedbackStatus.good,
            headlineTh: 'ได้',
          ),
        ),
      ],
    );
    expect(stats.spokenTurns, 2);
    expect(stats.accuracyPercent, 90);
    expect(formatUiV2Elapsed(stats.elapsedSec), '4:12');
    expect(
      uiV2CelebrationLevel(
        chapterLessonMilestone: false,
        accuracyPercent: 90,
      ),
      UiV2CelebrationLevel.great,
    );
    expect(
      uiV2CelebrationLevel(
        chapterLessonMilestone: true,
        accuracyPercent: 90,
      ),
      // Chapter-end film is off for now: score decides.
      uiV2ChapterEndFilmEnabled
          ? UiV2CelebrationLevel.milestone
          : UiV2CelebrationLevel.great,
    );
  });
}
