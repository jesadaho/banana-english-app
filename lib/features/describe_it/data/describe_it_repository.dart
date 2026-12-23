import '../../../domain/entities/entities.dart';
import '../domain/describe_it_item.dart';
import '../domain/describe_it_topics.dart';

abstract class DescribeItRepository {
  Future<List<DescribeItTopic>> fetchPools();

  Future<List<DescribeItItem>> fetchDeal(String poolId);

  Future<void> startPool(String poolId, {bool fromHub = false});

  Future<MiniGameRewardResult?> completePool(
    String poolId, {
    int? correctCount,
    int? totalCount,
    int? hintsUsed,
  });
}
