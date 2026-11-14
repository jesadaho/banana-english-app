import 'dart:math';

import '../../emoji_speak/domain/emoji_speak_endless_pools.dart';
import '../../emoji_speak/domain/emoji_speak_endless_rules.dart';
import '../../emoji_speak/domain/emoji_speak_pools.dart';
import '../../emoji_speak/domain/emoji_speak_world_map.dart';

/// Speak Card: memorise a row of emoji cards, then say the word of the one
/// that gets picked. Easier than Emoji Speak because the word was just shown.
enum SpeakCardMode { classic, endless }

/// One turn: the cards to memorise and which one the learner must say.
class SpeakCardTurn {
  const SpeakCardTurn({required this.cards, required this.targetIndex});

  final List<EndlessItem> cards;
  final int targetIndex;

  EndlessItem get target => cards[targetIndex];
}

/// One topic pack = one Emoji Speak world-map stage.
class SpeakCardPack {
  const SpeakCardPack({
    required this.id,
    required this.titleEn,
    required this.titleTh,
    required this.groupTh,
    required this.items,
  });

  final String id;
  final String titleEn;
  final String titleTh;

  /// Section on the intro screen (พื้นฐาน / เกี่ยวกับฉัน / …).
  final String groupTh;
  final List<EndlessItem> items;

  String titleFor({required bool english}) => english ? titleEn : titleTh;

  /// Grammar words / context-only labels that make poor cards. Lighter than
  /// Emoji Speak's `unguessable`: here the word is shown first, so abstract
  /// words like Live / Nice / Price still work as memory cards.
  static const excludedAnswers = <String>{'o', 'am', 'pm', 'is', 'have', 'myself'};

  static List<SpeakCardPack> all() {
    final packs = <SpeakCardPack>[];
    for (final stage in EmojiSpeakWorldMap.stages) {
      final pack = _build(stage);
      if (pack != null && pack.items.length >= 3) packs.add(pack);
    }
    return packs;
  }

  static SpeakCardPack? byId(String id) {
    for (final pack in all()) {
      if (pack.id == id) return pack;
    }
    return null;
  }

  static SpeakCardPack? _build(EmojiSpeakMapStage stage) {
    final pool = EmojiSpeakPools.poolFor(stage.poolId);
    if (pool == null) return null;
    final seen = <String>{};
    final items = <EndlessItem>[
      for (final item in pool)
        if (item.emoji.trim().isNotEmpty &&
            item.meaningTh.trim().isNotEmpty &&
            !excludedAnswers.contains(item.answer.trim().toLowerCase()) &&
            seen.add(item.answer.trim().toLowerCase()))
          EndlessItem(
            emoji: item.emoji,
            answer: item.answer,
            acceptedAnswers: [item.answer, ...item.acceptedAnswers],
            meaningTh: item.meaningTh,
          ),
    ];
    return SpeakCardPack(
      id: stage.poolId,
      titleEn: stage.titleEn,
      titleTh: stage.titleTh,
      groupTh: groupFor(stage.poolId),
      items: items,
    );
  }

  static String groupFor(String poolId) {
    if (poolId.contains('ee_about_me')) return 'เกี่ยวกับฉัน';
    if (poolId.contains('ee_everyday_life')) return 'ชีวิตประจำวัน';
    if (poolId.contains('ee_stories')) return 'เรื่องราว';
    return 'พื้นฐาน';
  }
}

/// One answered turn, for the result screen.
class SpeakCardTurnResult {
  const SpeakCardTurnResult({
    required this.card,
    required this.success,
    this.firstTry = false,
  });

  final EndlessItem card;
  final bool success;
  final bool firstTry;
}

class SpeakCardResultArgs {
  const SpeakCardResultArgs({
    required this.mode,
    required this.turns,
    this.packId,
    this.reviewPoolId,
  });

  final SpeakCardMode mode;
  final List<SpeakCardTurnResult> turns;

  /// Classic only: the pack that was played.
  final String? packId;

  /// Learning-path chapter review (`word_cards_<chapterId>`).
  final String? reviewPoolId;

  int get correctCount => turns.where((t) => t.success).length;
}

abstract final class SpeakCardRules {
  static const bananaCost = 1;

  static const startingLives = 3;

  /// Tries per turn; a hint (first and last letter) appears after the first miss.
  static const maxTries = 2;

  /// Classic round length: 6 or 7 turns.
  static int classicTurnCount(Random random) => 6 + random.nextInt(2);

  /// Classic: 3 cards to start, more cards to remember in the later turns.
  static int cardsForClassicTurn(int turnIndex) {
    if (turnIndex < 3) return 3;
    if (turnIndex < 5) return 4;
    return 5;
  }

  /// Endless: one more card at 4, 10 and 18 correct answers.
  static int cardsForEndlessScore(int score) {
    if (score < 4) return 3;
    if (score < 10) return 4;
    if (score < 18) return 5;
    return 6;
  }

  /// `t _ _ _ _ _ r` — first and last letter; spaces kept for phrases.
  static String hintFor(String answer) {
    final a = answer.trim();
    if (a.isEmpty) return '';
    if (a.length <= 2) return '${a[0]} _';
    final buf = StringBuffer();
    for (var i = 0; i < a.length; i++) {
      final ch = a[i];
      if (ch == ' ') {
        buf.write('   ');
      } else if (i == 0 || i == a.length - 1) {
        buf.write(ch);
      } else {
        buf.write('_');
      }
      if (i < a.length - 1 && ch != ' ' && a[i + 1] != ' ') buf.write(' ');
    }
    return buf.toString();
  }
}

/// Deals turns from the Emoji Speak decks (every card has a Thai meaning).
class SpeakCardDealer {
  SpeakCardDealer({
    required this.mode,
    this.packItems,
    Random? random,
    List<EndlessItem>? learned,
  })  : _random = random ?? Random(),
        _learned = learned ?? EmojiSpeakEndlessPools.allLearnedPacks();

  final SpeakCardMode mode;

  /// Classic: deal only from this pack's words.
  final List<EndlessItem>? packItems;
  final Random _random;
  final List<EndlessItem> _learned;
  final Set<String> _recentTargets = {};

  /// Easy words first; Endless mixes in harder decks as the score climbs.
  List<EndlessItem> deckFor(int score) {
    final pack = packItems;
    if (pack != null && pack.isNotEmpty) return List.of(pack);
    final tiers = <EndlessPoolTier>[
      EndlessPoolTier.starter,
      EndlessPoolTier.learned,
      if (mode == SpeakCardMode.endless && score >= 10)
        EndlessPoolTier.challenge,
      if (mode == SpeakCardMode.endless && score >= 20) EndlessPoolTier.expert,
    ];
    final byAnswer = <String, EndlessItem>{};
    for (final tier in tiers) {
      for (final item
          in EmojiSpeakEndlessPools.deckForTier(tier, learned: _learned)) {
        if (item.meaningTh.isEmpty || item.emoji.trim().isEmpty) continue;
        byAnswer.putIfAbsent(_key(item.answer), () => item);
      }
    }
    return byAnswer.values.toList();
  }

  /// [count] cards with different words and emoji; the target was not a
  /// recent target (until the deck runs out).
  SpeakCardTurn deal({required int count, int score = 0}) {
    final deck = deckFor(score)..shuffle(_random);
    final cards = <EndlessItem>[];
    final words = <String>{};
    final emojis = <String>{};
    for (final item in deck) {
      if (cards.length == count) break;
      if (!words.add(_key(item.answer))) continue;
      if (!emojis.add(item.emoji)) continue;
      cards.add(item);
    }

    var candidates = [
      for (var i = 0; i < cards.length; i++)
        if (!_recentTargets.contains(_key(cards[i].answer))) i,
    ];
    if (candidates.isEmpty) {
      _recentTargets.clear();
      candidates = [for (var i = 0; i < cards.length; i++) i];
    }
    final target = candidates[_random.nextInt(candidates.length)];
    _recentTargets.add(_key(cards[target].answer));
    return SpeakCardTurn(cards: cards, targetIndex: target);
  }

  static String _key(String answer) => answer.trim().toLowerCase();
}
