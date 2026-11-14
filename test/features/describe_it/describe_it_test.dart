import 'package:banana_english/features/describe_it/domain/describe_it_item.dart';
import 'package:banana_english/features/describe_it/domain/describe_it_match.dart';
import 'package:banana_english/features/describe_it/domain/describe_it_pools.dart';
import 'package:banana_english/features/describe_it/domain/describe_it_topics.dart';
import 'package:banana_english/features/describe_it/presentation/widgets/describe_it_prompt_card.dart';
import 'package:banana_english/features/games/domain/game_catalog.dart';
import 'package:banana_english/features/learn/domain/foundation_path.dart';
import 'package:banana_english/features/minigames/domain/minigame_play_intro.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

FoundationPathNode _describeItNode({
  required String id,
  required String poolId,
}) {
  return FoundationPathNode(
    id: id,
    code: '13.7',
    titleEn: "What's Happening Here?",
    titleTh: 'ที่นี่เกิดอะไรขึ้น?',
    type: FoundationNodeType.describeIt,
    countsTowardProgress: true,
    unlockAfterNodeIds: const [],
    estimatedMinutes: 3,
    poolId: poolId,
  );
}

void main() {
  test('small article and contraction slips still match the picture fact', () {
    expect(
      matchesDescribeItAnswer(
        'The boy in the red shirt.',
        answer: 'The boy in a red shirt.',
      ),
      isTrue,
    );
    expect(
      matchesDescribeItAnswer(
        'There is a sofa in front of the TV.',
        answer: "There's a sofa in front of the TV.",
      ),
      isTrue,
    );
    expect(
      matchesDescribeItAnswer(
        'The boy in a blue shirt.',
        answer: 'The boy in a red shirt.',
      ),
      isFalse,
    );
    expect(describeItAiPasses('close_enough'), isTrue);
    expect(describeItAiPasses('retry'), isFalse);
  });

  test('Games hub card opens the Describe It topic list', () {
    expect(GameCatalog.all, contains(GameCatalog.describeIt));
    expect(GameCatalog.describeIt.route, DescribeItPools.hubRoute);
    expect(DescribeItPools.hubRoute, '/games/describe-it');
  });

  test(
      'fallback catalog includes Look at Me, Family Photo, Inside the Bag, and Now packs',
      () {
    expect(DescribeItTopics.all, hasLength(6));
    expect(DescribeItTopics.byId('fnd_v7_u03n05')?.poolSize, 6);
    expect(DescribeItTopics.byId('fnd_v7_u04n05')?.poolSize, 5);
    expect(DescribeItTopics.byId('fnd_v7_u05n05')?.poolSize, 5);
    expect(DescribeItTopics.byId('fnd_v7_u06n06')?.poolSize, 8);
    expect(DescribeItTopics.byId('fnd_v7_u06n16')?.poolSize, 8);
    expect(DescribeItTopics.byId('fnd_v7_u13n05')?.poolSize, 5);
    expect(DescribeItPools.dealCountFor('fnd_v7_u06n06'), 8);
    expect(DescribeItPools.dealCountFor('fnd_v7_u06n16'), 8);
    expect(DescribeItPools.dealCountFor('fnd_v7_u03n05'), 6);
  });

  test('routes a playable Describe It node to the intro screen', () {
    final node = _describeItNode(id: 'v7_u13n05', poolId: 'fnd_v7_u13n05');
    expect(
      FoundationPath.routeForNode(node),
      '/games/describe-it/fnd_v7_u13n05/intro?from=foundation',
    );
  });

  test('intro spec uses foundation titles and five questions', () {
    setActiveFoundationPath(
      FoundationPath(
        pathId: 'foundation_v7',
        version: 7,
        chapters: [
          FoundationPathChapter(
            id: 'ch13',
            number: 13,
            emoji: '🍌',
            titleEn: 'Now',
            titleTh: 'ตอนนี้',
            items: [
              _describeItNode(id: 'v7_u13n05', poolId: 'fnd_v7_u13n05'),
            ],
          ),
        ],
        progress: const FoundationPathProgress(
          completedNodeIds: {},
          currentNodeId: null,
          completedCount: 0,
          totalCount: 1,
        ),
      ),
    );
    addTearDown(() => setActiveFoundationPath(null));

    final intro = MinigamePlayIntroSpec.resolve(
      kind: MinigamePlayKind.describeIt,
      itemId: 'fnd_v7_u13n05',
      fromFoundation: true,
    );
    expect(intro.titleEn, "What's Happening Here?");
    expect(intro.titleFor(english: false), 'ที่นี่เกิดอะไรขึ้น?');
    expect(intro.questionCount, DescribeItPools.dealCount);
    expect(intro.bananaCost, 1);
    expect(DescribeItPools.bananaCost, 1);

    setActiveFoundationPath(
      FoundationPath(
        pathId: 'foundation_v7',
        version: 7,
        chapters: [
          FoundationPathChapter(
            id: 'ch13',
            number: 13,
            emoji: '🍌',
            titleEn: 'Now',
            titleTh: 'ตอนนี้',
            items: [
              _describeItNode(id: 'v7_u13n05', poolId: 'fnd_v7_u13n05'),
            ],
          ),
        ],
        progress: const FoundationPathProgress(
          completedNodeIds: {'v7_u13n05'},
          replayFreeNodeIds: {'v7_u13n05'},
          currentNodeId: null,
          completedCount: 1,
          totalCount: 1,
        ),
      ),
    );
    final replayIntro = MinigamePlayIntroSpec.resolve(
      kind: MinigamePlayKind.describeIt,
      itemId: 'fnd_v7_u13n05',
      fromFoundation: true,
    );
    expect(replayIntro.bananaCost, 0);
    expect(
        intro.playRoute(), '/games/describe-it/fnd_v7_u13n05?from=foundation');

    setActiveFoundationPath(
      FoundationPath(
        pathId: 'foundation_v7',
        version: 7,
        chapters: [
          FoundationPathChapter(
            id: 'ch13',
            number: 13,
            emoji: '🍌',
            titleEn: 'Now',
            titleTh: 'ตอนนี้',
            items: [
              _describeItNode(id: 'v7_u13n05', poolId: 'fnd_v7_u13n05'),
            ],
          ),
        ],
        progress: const FoundationPathProgress(
          completedNodeIds: {'v7_u13n05'},
          currentNodeId: null,
          completedCount: 1,
          totalCount: 1,
        ),
      ),
    );
    expect(
      MinigamePlayIntroSpec.resolve(
        kind: MinigamePlayKind.describeIt,
        itemId: 'fnd_v7_u13n05',
        fromFoundation: true,
      ).bananaCost,
      1,
    );

    final hubReplay = MinigamePlayIntroSpec.resolve(
      kind: MinigamePlayKind.describeIt,
      itemId: 'fnd_v7_u13n05',
    );
    expect(hubReplay.bananaCost, 1);
  });

  test('first item keeps its hint; later items have none', () {
    final first = DescribeItItem.fromJson({
      'id': '01-she-is-reading',
      'promptTh': 'May กำลังทำอะไรอยู่ตอนนี้',
      'answerEn': 'She is reading.',
      'answerTh': 'เธอกำลังอ่านหนังสือ',
      'imageUrl': 'https://example.com/01.webp',
      'acceptedAnswers': ["She's reading."],
      'hintEn': 'She _____',
    });
    final later = DescribeItItem.fromJson({
      'id': '02-he-is-eating',
      'promptTh': 'Max กำลังทำอะไรอยู่ตอนนี้',
      'answerEn': 'He is eating.',
      'answerTh': 'เขากำลังกิน',
      'imageUrl': 'https://example.com/02.webp',
    });
    expect(first.hasHint, isTrue);
    expect(first.hintEn, 'She _____');
    expect(first.hasAnswerTh, isTrue);
    expect(first.answerTh, 'เธอกำลังอ่านหนังสือ');
    expect(later.hasHint, isFalse);
    expect(later.hintEn, isNull);
    expect(later.answerTh, 'เขากำลังกิน');
  });

  testWidgets('prompt card shows Thai gloss under the English answer',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: DescribeItPromptCard(
              imageUrl: '',
              promptTh: 'May กำลังทำอะไรอยู่ตอนนี้',
              answerEn: 'She is reading.',
              answerTh: 'เธอกำลังอ่านหนังสือ',
              isCorrect: true,
              isWrong: false,
              hintEn: 'She _____',
            ),
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('describe-it-hint')), findsNothing);
    expect(find.byKey(const Key('describe-it-answer-en')), findsOneWidget);
    expect(find.byKey(const Key('describe-it-answer-th')), findsOneWidget);
    expect(find.text('She is reading.'), findsOneWidget);
    expect(find.text('เธอกำลังอ่านหนังสือ'), findsOneWidget);
  });

  testWidgets('prompt card shows placeholder when imageUrl is empty',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: DescribeItPromptCard(
              imageUrl: '',
              promptTh: 'May กำลังทำอะไรอยู่ตอนนี้',
              answerEn: 'She is reading.',
              isCorrect: false,
              isWrong: false,
              hintEn: 'She _____',
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(DescribeItImagePlaceholder), findsOneWidget);
    expect(find.text('She _____'), findsOneWidget);
    expect(find.text('Describe the picture'), findsOneWidget);
  });

  test('fromJson parses optional helper chips', () {
    final item = DescribeItItem.fromJson({
      'id': 'plan_06',
      'promptTh': 'เลือกตั๋วราคา 50 บาทพอดี',
      'answerEn': 'Ticket B, please.',
      'imageUrl': '',
      'helperChoices': ['Ticket A', 'Ticket B', ' '],
    });
    expect(item.helperChoices, ['Ticket A', 'Ticket B']);
    expect(
      DescribeItItem.fromJson({
        'id': 'x',
        'promptTh': 'x',
        'answerEn': 'x',
      }).helperChoices,
      isEmpty,
    );
  });

  testWidgets('helper chips only play a hint and never reveal the answer',
      (tester) async {
    final tapped = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: DescribeItPromptCard(
              imageUrl: '',
              promptTh: 'เลือกตั๋วราคา 50 บาทพอดี',
              answerEn: 'Ticket B, please.',
              isCorrect: false,
              isWrong: false,
              helperChoices: const ['Ticket A', 'Ticket B', 'Ticket C'],
              onHelperTap: tapped.add,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.ensureVisible(find.text('Ticket B'));
    await tester.tap(find.text('Ticket B'));
    await tester.pump();
    expect(tapped, ['Ticket B']);
    expect(find.byKey(const Key('describe-it-answer-en')), findsNothing);
    expect(find.text('Describe the picture'), findsOneWidget);
  });

  testWidgets('prompt card always shows first-item hint and hides later hints',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: DescribeItPromptCard(
              imageUrl: '',
              promptTh: 'ลองพูดเป็นตัวละครในภาพครับ',
              answerEn: 'She is reading.',
              isCorrect: false,
              isWrong: false,
              hintEn: 'She _____',
            ),
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('describe-it-hint')), findsOneWidget);
    expect(find.text('She _____'), findsOneWidget);
    expect(find.text('Describe the picture'), findsOneWidget);
    expect(find.byType(DescribeItImagePlaceholder), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: DescribeItPromptCard(
              imageUrl: '',
              promptTh: 'ลองพูดเป็นตัวละครในภาพครับ',
              answerEn: 'He is eating.',
              isCorrect: false,
              isWrong: false,
            ),
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('describe-it-hint')), findsNothing);
    expect(find.text('She _____'), findsNothing);
    expect(find.text('Describe the picture'), findsOneWidget);
  });
}
