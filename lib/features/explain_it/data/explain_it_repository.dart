import '../domain/explain_it_item.dart';
import '../domain/explain_it_leaderboard.dart';
import '../domain/explain_it_score.dart';
import '../domain/explain_it_topics.dart';

abstract class ExplainItRepository {
  Future<List<ExplainItTopic>> fetchTopics();

  Future<List<ExplainItItem>> fetchDeal(String topicId, {int count = 7});

  Future<void> startTopic(String topicId);

  Future<ExplainItScore> evaluate({
    required String transcript,
    required ExplainItItem item,
  });

  Future<void> submitScore({
    required String topicId,
    required int score,
    String? avatarId,
    bool syncOnly = false,
  });

  Future<ExplainItLeaderboard> fetchLeaderboard(String topicId);
}
