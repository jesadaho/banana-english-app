import 'dart:math';

/// Score-band difficulty for Emoji Speak Endless.
enum EndlessScoreBand {
  early, // 0–10
  mid, // 11–20
  late, // 21–30
  challenge, // 31+
}

enum EndlessPoolTier { starter, learned, challenge, expert }

enum EndlessFailOutcome {
  /// Spoken answer did not match — lose one life.
  wrong,

  /// Round timer expired — lose one life.
  timeout,
}

/// Pure endless rules (timer / lives / bands / letter hints).
abstract final class EmojiSpeakEndlessRules {
  static const startingLives = 3;
  static const maxMeaningHints = 3;
  static const minRoundSeconds = 5;
  static const maxRoundSeconds = 8;

  /// Round timer seconds for [score] (8 → 5, −1s every 10 points).
  static int roundSecondsForScore(int score) {
    if (score <= 10) return 8;
    if (score <= 20) return 7;
    if (score <= 30) return 6;
    return minRoundSeconds;
  }

  /// @deprecated Prefer [roundSecondsForScore].
  static const roundSeconds = maxRoundSeconds;

  static EndlessScoreBand bandForScore(int score) {
    if (score <= 10) return EndlessScoreBand.early;
    if (score <= 20) return EndlessScoreBand.mid;
    if (score <= 30) return EndlessScoreBand.late;
    return EndlessScoreBand.challenge;
  }

  /// Letter reveal percentage for [score] (0–100).
  static int hintRevealPercent(int score) {
    return switch (bandForScore(score)) {
      EndlessScoreBand.early => 60,
      EndlessScoreBand.mid => 40,
      EndlessScoreBand.late => 20,
      EndlessScoreBand.challenge => 0,
    };
  }

  static bool isChallengeMode(int score) =>
      bandForScore(score) == EndlessScoreBand.challenge;

  /// First [starterRounds] answers come from the easy picture deck.
  static const starterRounds = 5;

  /// Challenge words (hedgehog, satellite dish…) start mixing in after this.
  static const challengeFromScore = 21;

  /// Which pool tiers may be dealt at [score]. Equal weight when multiple.
  ///
  /// 0–4 starter (Foundation ch.1–8 picture nouns) · 5–20 learned ·
  /// 21–30 learned + challenge · 31+ challenge + expert. Learners said the
  /// opening rounds were far too hard (hedgehog, safety pin at score 11).
  static List<EndlessPoolTier> tiersForScore(int score) {
    if (score < starterRounds) return const [EndlessPoolTier.starter];
    if (score < challengeFromScore) return const [EndlessPoolTier.learned];
    if (bandForScore(score) == EndlessScoreBand.challenge) {
      return const [EndlessPoolTier.challenge, EndlessPoolTier.expert];
    }
    return const [EndlessPoolTier.learned, EndlessPoolTier.challenge];
  }

  /// Builds a spaced letter hint like `A P _ L _`.
  ///
  /// [revealPercent] 0–100 of letter slots (non-space). At 20%, the first
  /// letter is always kept; remaining reveals are spread across the word.
  static String buildLetterHint(String answer, int revealPercent) {
    final chars = answer.toUpperCase().split('');
    final letterIndexes = <int>[];
    for (var i = 0; i < chars.length; i++) {
      final c = chars[i];
      if (RegExp(r'[A-Z0-9]').hasMatch(c)) letterIndexes.add(i);
    }
    if (letterIndexes.isEmpty) return answer;

    final pct = revealPercent.clamp(0, 100);
    final letterCount = letterIndexes.length;
    var revealCount = (letterCount * pct / 100).round();
    if (pct > 0 && revealCount == 0) revealCount = 1;
    if (pct == 0) revealCount = 0;
    revealCount = revealCount.clamp(0, letterCount);

    final reveal = <int>{};
    if (revealCount > 0) {
      // Prefer first letter especially at low reveal % (20% rule).
      reveal.add(letterIndexes.first);
      final remainingSlots = letterIndexes.skip(1).toList();
      final need = revealCount - 1;
      if (need > 0 && remainingSlots.isNotEmpty) {
        reveal.addAll(_spreadIndexes(remainingSlots, need));
      }
    }

    final out = <String>[];
    for (var i = 0; i < chars.length; i++) {
      final c = chars[i];
      if (c == ' ' || c == '-' || c == "'") {
        out.add(c == ' ' ? ' ' : c);
        continue;
      }
      if (!RegExp(r'[A-Z0-9]').hasMatch(c)) {
        out.add(c);
        continue;
      }
      out.add(reveal.contains(i) ? c : '_');
    }
    return out.join(' ').replaceAll(RegExp(r' +'), ' ').trim();
  }

  /// Pick [count] indexes spread evenly across [indexes].
  static List<int> _spreadIndexes(List<int> indexes, int count) {
    if (count >= indexes.length) return List<int>.from(indexes);
    if (count <= 0) return const [];
    final picked = <int>[];
    for (var i = 0; i < count; i++) {
      final t = (i + 1) / (count + 1);
      final idx =
          (t * (indexes.length - 1)).round().clamp(0, indexes.length - 1);
      picked.add(indexes[idx]);
    }
    return picked.toSet().toList();
  }

  /// Pick a tier from [tiers] using [random].
  static EndlessPoolTier pickTier(
    List<EndlessPoolTier> tiers,
    Random random,
  ) {
    if (tiers.isEmpty) return EndlessPoolTier.learned;
    return tiers[random.nextInt(tiers.length)];
  }
}
