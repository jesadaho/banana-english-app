import 'package:banana_english/features/learn/domain/foundation_path.dart';
import 'package:banana_english/features/minigames/domain/minigame_play_intro.dart';
import 'package:banana_english/features/say_it_in_english/domain/say_it_pools.dart';
import 'package:banana_english/features/say_it_in_english/domain/say_it_topics.dart';
import 'package:flutter_test/flutter_test.dart';

FoundationPathNode _sayItNode({
  required String id,
  required String topicId,
  required String titleEn,
  required String titleTh,
}) {
  return FoundationPathNode(
    id: id,
    code: '2.2',
    titleEn: titleEn,
    titleTh: titleTh,
    type: FoundationNodeType.sayIt,
    countsTowardProgress: true,
    unlockAfterNodeIds: const [],
    estimatedMinutes: 2,
    topicId: topicId,
  );
}

void main() {
  tearDown(() => setActiveFoundationPath(null));

  test('uses the Foundation path title for V7 Say It topics', () {
    setActiveFoundationPath(
      FoundationPath(
        pathId: 'foundation_v7',
        version: 7,
        chapters: [
          FoundationPathChapter(
            id: 'ch2',
            number: 2,
            emoji: '🍌',
            titleEn: 'Be Polite & Ask Again',
            titleTh: 'สุภาพและขอพูดอีกครั้ง',
            items: [
              _sayItNode(
                id: 'v7_u02n02',
                topicId: 'fnd_v7_u02n02',
                titleEn: 'Say It Politely',
                titleTh: 'พูดอย่างสุภาพ',
              ),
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

    final topic = SayItTopics.byId('fnd_v7_u02n02');
    expect(topic?.titleEn, 'Say It Politely');
    expect(topic?.titleTh, 'พูดอย่างสุภาพ');
    expect(SayItPools.dealCountFor('fnd_v7_u02n02'), 5);

    final intro = MinigamePlayIntroSpec.resolve(
      kind: MinigamePlayKind.sayIt,
      itemId: 'fnd_v7_u02n02',
      fromFoundation: true,
    );
    expect(intro.titleEn, 'Say It Politely');
    expect(intro.titleFor(english: false), 'พูดอย่างสุภาพ');
    expect(intro.questionCount, 5);
  });

  test('does not fall back to the topic id when the path is missing', () {
    expect(SayItTopics.byId('fnd_v7_u02n02'), isNull);
    final intro = MinigamePlayIntroSpec.resolve(
      kind: MinigamePlayKind.sayIt,
      itemId: 'fnd_v7_u02n02',
    );
    expect(intro.titleEn, 'fnd_v7_u02n02');
  });
}
