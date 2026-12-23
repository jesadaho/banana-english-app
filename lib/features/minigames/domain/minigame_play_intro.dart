import '../../emoji_speak/domain/emoji_speak_economy.dart';
import '../../emoji_speak/domain/emoji_speak_pools.dart';
import '../../emoji_speak/domain/emoji_speak_world_map.dart';
import '../../learn/domain/basics_course.dart';
import '../../learn/domain/everyday_english_course.dart';
import '../../learn/domain/foundation_path.dart';
import '../../describe_it/domain/describe_it_pools.dart';
import '../../new_words/domain/new_words_pools.dart';
import '../../say_it_in_english/domain/say_it_pools.dart';
import '../../say_it_in_english/domain/say_it_topics.dart';

enum MinigamePlayKind {
  sayIt,
  emojiSpeak,
  newWords,
  describeIt,
  listenUp,
  listenDrill,
  timeHop
}

class MinigamePlayIntroSpec {
  const MinigamePlayIntroSpec({
    required this.kind,
    required this.itemId,
    required this.gameName,
    required this.gameIconAsset,
    required this.gameEmoji,
    required this.bannerAsset,
    required this.titleEn,
    required this.titleTh,
    required this.questionCount,
    required this.bananaCost,
    this.estimatedMinutes = 1,
    this.estimatedSeconds,
    this.fromFoundation = false,
  });

  final MinigamePlayKind kind;
  final String itemId;
  final String gameName;
  final String gameIconAsset;
  final String gameEmoji;
  final String bannerAsset;
  final String titleEn;
  final String titleTh;
  final int questionCount;
  final int bananaCost;
  final int estimatedMinutes;
  final int? estimatedSeconds;
  final bool fromFoundation;

  String titleFor({required bool english}) => english ? titleEn : titleTh;

  String playRoute() {
    switch (kind) {
      case MinigamePlayKind.sayIt:
        final from = fromFoundation ? '?from=foundation' : '';
        return '/games/say-it-in-english/$itemId$from';
      case MinigamePlayKind.emojiSpeak:
        return '/learn/emoji-speak/$itemId';
      case MinigamePlayKind.newWords:
        return '/learn/new-words/$itemId';
      case MinigamePlayKind.describeIt:
        final from = fromFoundation ? '?from=foundation' : '';
        return '/games/describe-it/$itemId$from';
      case MinigamePlayKind.listenUp:
        return '/learn/listen-up/$itemId';
      case MinigamePlayKind.listenDrill:
        return '/learn/listen-drill/$itemId';
      case MinigamePlayKind.timeHop:
        return '/games/time-hop';
    }
  }

  static String introRoute({
    required MinigamePlayKind kind,
    required String itemId,
    bool fromFoundation = false,
  }) {
    switch (kind) {
      case MinigamePlayKind.sayIt:
        final from = fromFoundation ? '?from=foundation' : '';
        return '/games/say-it-in-english/$itemId/intro$from';
      case MinigamePlayKind.emojiSpeak:
        return '/learn/emoji-speak/$itemId/intro';
      case MinigamePlayKind.newWords:
        return '/learn/new-words/$itemId/intro';
      case MinigamePlayKind.describeIt:
        final from = fromFoundation ? '?from=foundation' : '';
        return '/games/describe-it/$itemId/intro$from';
      case MinigamePlayKind.listenUp:
        return '/learn/listen-up/$itemId/intro';
      case MinigamePlayKind.listenDrill:
        return '/learn/listen-drill/$itemId/intro';
      case MinigamePlayKind.timeHop:
        return '/games/time-hop/intro';
    }
  }

  static MinigamePlayIntroSpec resolve({
    required MinigamePlayKind kind,
    required String itemId,
    bool fromFoundation = false,
  }) {
    switch (kind) {
      case MinigamePlayKind.sayIt:
        return _sayIt(itemId, fromFoundation: fromFoundation);
      case MinigamePlayKind.emojiSpeak:
        return _emojiSpeak(itemId);
      case MinigamePlayKind.newWords:
        return _newWords(itemId);
      case MinigamePlayKind.describeIt:
        return _describeIt(itemId, fromFoundation: fromFoundation);
      case MinigamePlayKind.listenUp:
        return _listenUp(itemId);
      case MinigamePlayKind.listenDrill:
        return _listenDrill(itemId);
      case MinigamePlayKind.timeHop:
        return const MinigamePlayIntroSpec(
          kind: MinigamePlayKind.timeHop,
          itemId: 'time_hop',
          gameName: 'Time Hop',
          gameIconAsset: 'assets/images/time_hop/game_icon.webp',
          gameEmoji: '⏰',
          bannerAsset: 'assets/images/time_hop/header_banner.jpg',
          titleEn: 'Every day · Yesterday · Now · Tomorrow',
          titleTh: 'ทุกวัน · เมื่อวาน · ตอนนี้ · พรุ่งนี้',
          questionCount: 10,
          bananaCost: 1,
          estimatedMinutes: 3,
        );
    }
  }

  /// Listen Up (easy): same look as Listen Up, 1 banana every play.
  static MinigamePlayIntroSpec _listenDrill(String poolId) {
    var titleEn = 'Listen Up';
    var titleTh = 'ฝึกฟัง';
    var estimatedMinutes = 2;
    final path = activeLearnPathFor(poolId);
    if (path != null) {
      for (final node in path.flatNodes) {
        if (node.poolId == poolId || node.id == poolId) {
          titleEn = node.titleEn;
          titleTh = node.titleTh;
          estimatedMinutes = node.estimatedMinutes ?? 2;
          break;
        }
      }
    }
    return MinigamePlayIntroSpec(
      kind: MinigamePlayKind.listenDrill,
      itemId: poolId,
      gameName: 'Listen Up · Easy',
      gameIconAsset: listenUpIconAsset,
      gameEmoji: '🎧',
      bannerAsset: listenUpIntroArtAsset,
      titleEn: titleEn,
      titleTh: titleTh,
      questionCount: 6,
      bananaCost: 1,
      estimatedMinutes: estimatedMinutes,
    );
  }

  static const listenUpBannerAsset =
      'assets/images/listen_up/header_banner.jpg';
  static const listenUpIntroArtAsset = 'assets/images/listen_up/intro_art.jpg';
  static const listenUpIconAsset = 'assets/images/listen_up/game_icon.webp';

  static MinigamePlayIntroSpec _listenUp(String poolId) {
    var titleEn = 'Listen Up';
    var titleTh = 'ฟังให้ดี';
    var estimatedMinutes = 2;
    int? estimatedSeconds;
    final path = activeLearnPathFor(poolId);
    if (path != null) {
      for (final node in path.flatNodes) {
        if (node.poolId == poolId || node.id == poolId) {
          titleEn = node.titleEn;
          titleTh = node.titleTh;
          estimatedMinutes = node.estimatedMinutes ?? 2;
          estimatedSeconds = node.estimatedSeconds;
          break;
        }
      }
    }
    return MinigamePlayIntroSpec(
      kind: MinigamePlayKind.listenUp,
      itemId: poolId,
      gameName: 'Listen Up',
      gameIconAsset: listenUpIconAsset,
      gameEmoji: '👂',
      bannerAsset: listenUpIntroArtAsset,
      titleEn: titleEn,
      titleTh: titleTh,
      questionCount: 5,
      bananaCost: 1,
      estimatedMinutes: estimatedMinutes,
      estimatedSeconds: estimatedSeconds,
    );
  }

  static MinigamePlayIntroSpec _sayIt(
    String topicId, {
    required bool fromFoundation,
  }) {
    final topic = SayItTopics.byId(topicId);
    return MinigamePlayIntroSpec(
      kind: MinigamePlayKind.sayIt,
      itemId: topicId,
      gameName: 'Say It in English',
      gameIconAsset: 'assets/images/say_it_in_english/game_icon.webp',
      gameEmoji: '🎙️',
      bannerAsset: SayItTopics.headerBannerAsset,
      titleEn: topic?.titleEn ?? topicId,
      titleTh: topic?.titleTh ?? topicId,
      questionCount: SayItPools.dealCountFor(topicId),
      bananaCost: SayItTopics.bananaCost,
      estimatedMinutes: topic?.estimatedMinutes ?? 3,
      fromFoundation: fromFoundation,
    );
  }

  static MinigamePlayIntroSpec _emojiSpeak(String poolId) {
    var titleEn = '';
    var titleTh = '';
    int estimatedMinutes = 1;
    int? estimatedSeconds;

    final path = activeLearnPathFor(poolId);
    if (path != null) {
      for (final node in path.flatNodes) {
        if (node.poolId == poolId || node.id == poolId) {
          titleEn = node.titleEn;
          titleTh = node.titleTh;
          estimatedMinutes = node.estimatedMinutes ?? 1;
          estimatedSeconds = node.estimatedSeconds;
          break;
        }
      }
    }

    if (titleEn.isEmpty) {
      for (final stage in EmojiSpeakWorldMap.stages) {
        if (stage.poolId == poolId) {
          titleEn = stage.titleEn;
          titleTh = stage.titleTh;
          break;
        }
      }
    }

    if (titleEn.isEmpty) {
      final basics = BasicsCourse.itemById(poolId);
      final ee = EverydayEnglishCourse.itemById(poolId);
      titleEn =
          basics?.titleEn ?? ee?.titleEn ?? EmojiSpeakPools.titleFor(poolId);
      titleTh = basics?.titleTh ?? ee?.titleTh ?? titleEn;
      estimatedMinutes = basics?.estimatedMinutes ?? ee?.estimatedMinutes ?? 1;
      estimatedSeconds = basics?.estimatedSeconds ?? ee?.estimatedSeconds;
    }

    return MinigamePlayIntroSpec(
      kind: MinigamePlayKind.emojiSpeak,
      itemId: poolId,
      gameName: 'Emoji Speak',
      gameIconAsset: 'assets/images/emoji_speak/game_icon.webp',
      gameEmoji: '😊',
      bannerAsset: 'assets/images/emoji_speak/intro_art.jpg',
      titleEn: titleEn,
      titleTh: titleTh,
      questionCount: EmojiSpeakPools.dealCountFor(poolId),
      bananaCost: EmojiSpeakEconomy.bananaCost,
      estimatedMinutes: estimatedMinutes,
      estimatedSeconds: estimatedSeconds,
    );
  }

  static MinigamePlayIntroSpec _newWords(String poolId) {
    var titleEn = '';
    var titleTh = '';
    int estimatedMinutes = 2;
    int? estimatedSeconds;

    final path = activeLearnPathFor(poolId);
    if (path != null) {
      for (final node in path.flatNodes) {
        if (node.poolId == poolId || node.id == poolId) {
          titleEn = node.titleEn;
          titleTh = node.titleTh;
          estimatedMinutes = node.estimatedMinutes ?? 2;
          estimatedSeconds = node.estimatedSeconds;
          break;
        }
      }
    }

    if (titleEn.isEmpty) {
      titleEn = NewWordsPools.isDemoPool(poolId) ? 'New Words' : poolId;
      titleTh = NewWordsPools.isDemoPool(poolId) ? 'คำใหม่' : titleEn;
    }

    final questionCount = NewWordsPools.items(poolId).length;
    return MinigamePlayIntroSpec(
      kind: MinigamePlayKind.newWords,
      itemId: poolId,
      gameName: 'New Words',
      gameIconAsset: NewWordsPools.iconAsset,
      gameEmoji: '✨',
      bannerAsset: NewWordsPools.headerBannerAsset,
      titleEn: titleEn,
      titleTh: titleTh,
      questionCount: questionCount > 0 ? questionCount : 3,
      bananaCost: NewWordsPools.bananaCost,
      estimatedMinutes: estimatedMinutes,
      estimatedSeconds: estimatedSeconds,
    );
  }

  static MinigamePlayIntroSpec _describeIt(
    String poolId, {
    required bool fromFoundation,
  }) {
    var titleEn = '';
    var titleTh = '';
    int estimatedMinutes = 3;
    int? estimatedSeconds;

    final path = activeLearnPathFor(poolId);
    if (path != null) {
      for (final node in path.flatNodes) {
        if (node.poolId == poolId || node.id == poolId) {
          titleEn = node.titleEn;
          titleTh = node.titleTh;
          estimatedMinutes = node.estimatedMinutes ?? 3;
          estimatedSeconds = node.estimatedSeconds;
          break;
        }
      }
    }

    if (titleEn.isEmpty) {
      titleEn = "What's Happening Here?";
      titleTh = 'ที่นี่เกิดอะไรขึ้น?';
    }

    return MinigamePlayIntroSpec(
      kind: MinigamePlayKind.describeIt,
      itemId: poolId,
      gameName: 'See & Say',
      gameIconAsset: DescribeItPools.iconAsset,
      gameEmoji: DescribeItPools.emoji,
      bannerAsset: fromFoundation
          ? DescribeItPools.introArtAsset
          : DescribeItPools.headerBannerAsset,
      titleEn: titleEn,
      titleTh: titleTh,
      questionCount: DescribeItPools.dealCountFor(poolId),
      bananaCost: DescribeItPools.bananaCost,
      estimatedMinutes: estimatedMinutes,
      estimatedSeconds: estimatedSeconds,
      fromFoundation: fromFoundation,
    );
  }
}
