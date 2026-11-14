import 'package:flutter_test/flutter_test.dart';

import 'package:banana_english/features/explain_it/domain/explain_it_pools.dart';
import 'package:banana_english/features/explain_it/domain/explain_it_topics.dart';

void main() {
  test('catalog has 8 practice topics and challenge helpers', () {
    expect(ExplainItTopics.all, hasLength(8));
    expect(ExplainItTopics.isChallenge(ExplainItTopics.challengeId), isTrue);
    expect(ExplainItTopics.byId('everyday_objects'), isNotNull);
  });

  test('each pool has 20 items', () {
    for (final topic in ExplainItTopics.all) {
      expect(ExplainItPools.poolSize(topic.id), 20, reason: topic.id);
    }
  });

  test('challenge deal is 4+3+3 across tiers', () {
    final tierById = <String, int>{};
    for (final topic in ExplainItTopics.all) {
      for (final item in ExplainItPools.poolFor(topic.id)!) {
        tierById[item.id] = topic.tier;
      }
    }

    final deal = ExplainItPools.dealChallenge();
    expect(deal, hasLength(ExplainItTopics.challengeDealCount));

    final counts = {1: 0, 2: 0, 3: 0};
    for (final item in deal) {
      final tier = tierById[item.id];
      expect(tier, isNotNull);
      counts[tier!] = counts[tier]! + 1;
    }
    expect(counts[1], 4);
    expect(counts[2], 3);
    expect(counts[3], 3);
  });

  test('practice deal count is 7', () {
    final deal = ExplainItPools.deal('places');
    expect(deal, hasLength(ExplainItTopics.practiceDealCount));
  });
}
