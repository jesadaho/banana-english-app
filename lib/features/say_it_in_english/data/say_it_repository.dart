import '../../../domain/entities/entities.dart';
import '../domain/say_it_item.dart';
import '../domain/say_it_topics.dart';

abstract class SayItRepository {
  /// Topic catalog for the Say It hub.
  Future<List<SayItTopic>> fetchTopics();

  /// Shuffled deal of phrases for one round.
  Future<List<SayItItem>> fetchDeal(String topicId, {int count = 7});

  /// Spend bananas and confirm play for one topic round.
  Future<void> startTopic(String topicId, {bool fromHub = false});

  /// Record path completion rewards (Foundation Say It nodes).
  Future<MiniGameRewardResult?> completeTopic(
    String topicId, {
    int? correctCount,
    int? totalCount,
    int? hintsUsed,
  });
}
