import 'package:banana_english/core/config/api_config.dart';
import 'package:banana_english/core/services/feature_flags_remote_config.dart';
import 'package:banana_english/features/learn/data/foundation_path_providers.dart';
import 'package:banana_english/features/learn/domain/foundation_path.dart';
import 'package:banana_english/features/learn/domain/foundation_path_version.dart';
import 'package:banana_english/features/mission_intro/conversation_cutscene.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  FeatureFlags flags(String version) => FeatureFlags(
        iapEnabled: true,
        lineOpenChatEnabled: true,
        foundationPathVersion: 'v7',
        adventureCourseVersion: version,
      );

  test('defaults to A2 and only rolls back when v2_legacy is explicit', () {
    expect(AdventureCourseVersion.parse(''), AdventureCourseVersion.a2);
    expect(AdventureCourseVersion.parse('v7'), AdventureCourseVersion.a2);
    expect(AdventureCourseVersion.parse('A2'), AdventureCourseVersion.a2);
    expect(
      AdventureCourseVersion.parse('v2_legacy'),
      AdventureCourseVersion.v2Legacy,
    );
  });

  test('production follows Remote Config; staging and local show A2', () {
    expect(
      resolveAdventureCourseVersion(
        environment: ApiEnvironment.production,
        flags: FeatureFlags.defaults,
      ),
      AdventureCourseVersion.a2,
    );
    expect(
      resolveAdventureCourseVersion(
        environment: ApiEnvironment.production,
        flags: flags('v2_legacy'),
      ),
      AdventureCourseVersion.v2Legacy,
    );
    expect(
      resolveAdventureCourseVersion(
        environment: ApiEnvironment.production,
        flags: flags('a2'),
      ),
      AdventureCourseVersion.a2,
    );
    expect(
      resolveAdventureCourseVersion(
        environment: ApiEnvironment.staging,
        flags: flags('v2_legacy'),
      ),
      AdventureCourseVersion.a2,
    );
  });

  test('V7-only node types parse and route to their players', () {
    final listenUp = FoundationPathNode.fromJson(const {
      'id': 'a2_c07n08',
      'type': 'listen_up',
      'title': 'Voice Message',
      'contentRef': 'a2_c07n08',
      'state': 'available',
    });
    expect(listenUp.type, FoundationNodeType.listenUp);
    expect(FoundationPath.routeForNode(listenUp), '/learn/listen-up/a2_c07n08/intro');

    final story = FoundationPathNode.fromJson(const {
      'id': 'a2_c01n08',
      'type': 'story_bites',
      'title': "Capy's Hobby",
      'contentRef': 'a2_c01n08',
      'state': 'available',
    });
    expect(story.type, FoundationNodeType.storyBites);
    expect(FoundationPath.routeForNode(story), '/learn/story-bites/a2_c01n08');
  });

  test('a published Bunny cutscene plays after warmup, including A2 chapter 1', () {
    final node = FoundationPathNode.fromJson(const {
      'id': 'a2_c01n09',
      'type': 'conversation',
      'simulationId': 'a2_c01n09',
      'cutsceneUrl':
          'https://banana.b-cdn.net/conversation-cutscenes/a2_c01n09.mp4',
    });
    expect(
      node.cutsceneUrl,
      'https://banana.b-cdn.net/conversation-cutscenes/a2_c01n09.mp4',
    );
    expect(
      conversationCutsceneAfterIntro(
        simulationId: 'a2_c01n09',
        cutsceneUrl: node.cutsceneUrl,
        isDailyMission: false,
      ),
      '/mission/a2_c01n09/cutscene',
    );
    expect(
      conversationCutsceneAfterIntro(
        simulationId: 'a2_c01n09',
        cutsceneUrl: node.cutsceneUrl,
        isDailyMission: true,
      ),
      '/mission/a2_c01n09/cutscene?daily=1',
    );
    expect(
      conversationCutsceneAfterIntro(
        simulationId: 'a2_c01n09',
        cutsceneUrl: null,
        isDailyMission: false,
      ),
      '/mission/a2_c01n09/cutscene',
    );
    expect(
      conversationCutsceneAfterIntro(
        simulationId: 'foundation_first_conversation',
        cutsceneUrl: null,
        isDailyMission: false,
      ),
      isNull,
    );
  });
}
