import 'dart:math' as math;

import 'clip_dictation.dart' show dictationCore;

enum ShadowWordStatus { good, close, missed }

class ShadowWord {
  const ShadowWord(this.word, this.status);

  final String word;
  final ShadowWordStatus status;
}

class ShadowResult {
  const ShadowResult({required this.words, required this.score});

  /// Target words in order with how they were said.
  final List<ShadowWord> words;

  /// 0–100.
  final int score;

  bool get passed => score >= 70;
}

int _edit(String a, String b) {
  if (a == b) return 0;
  final prev = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    var diag = prev[0];
    prev[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final tmp = prev[j];
      prev[j] = math.min(
        math.min(prev[j] + 1, prev[j - 1] + 1),
        diag + (a[i - 1] == b[j - 1] ? 0 : 1),
      );
      diag = tmp;
    }
  }
  return prev[b.length];
}

bool _close(String target, String heard) {
  if (target.isEmpty || heard.isEmpty) return false;
  final d = _edit(target, heard);
  return d <= (target.length <= 4 ? 1 : 2);
}

/// Scores what STT heard against the target line: aligns words in order
/// (LCS-style, so extra or missing words don't shift everything), then marks
/// each target word good (exact), close (1–2 letters off) or missed.
ShadowResult scoreShadowing(String target, String heard) {
  final t = target.trim().split(RegExp(r'\s+'))..removeWhere((w) => w.isEmpty);
  final tc = t.map(dictationCore).toList();
  final hc = heard
      .trim()
      .split(RegExp(r'\s+'))
      .map(dictationCore)
      .where((w) => w.isNotEmpty)
      .toList();
  if (t.isEmpty) return const ShadowResult(words: [], score: 0);

  // DP over (target i, heard j): 2 = exact, 1 = close, 0 = skip.
  final n = tc.length, m = hc.length;
  final dp = List.generate(n + 1, (_) => List<int>.filled(m + 1, 0));
  for (var i = n - 1; i >= 0; i--) {
    for (var j = m - 1; j >= 0; j--) {
      final gain = tc[i] == hc[j] ? 2 : (_close(tc[i], hc[j]) ? 1 : -1);
      dp[i][j] = math.max(
        math.max(dp[i + 1][j], dp[i][j + 1]),
        gain >= 0 ? dp[i + 1][j + 1] + gain : -1,
      );
    }
  }
  final statuses = List<ShadowWordStatus>.filled(n, ShadowWordStatus.missed);
  var i = 0, j = 0;
  while (i < n && j < m) {
    final gain = tc[i] == hc[j] ? 2 : (_close(tc[i], hc[j]) ? 1 : -1);
    if (gain >= 0 && dp[i][j] == dp[i + 1][j + 1] + gain) {
      statuses[i] = gain == 2 ? ShadowWordStatus.good : ShadowWordStatus.close;
      i++;
      j++;
    } else if (dp[i][j] == dp[i + 1][j]) {
      i++;
    } else {
      j++;
    }
  }
  var points = 0.0;
  for (final s in statuses) {
    points += switch (s) {
      ShadowWordStatus.good => 1.0,
      ShadowWordStatus.close => 0.6,
      ShadowWordStatus.missed => 0.0,
    };
  }
  // Words in the target that are only punctuation count as good.
  for (var k = 0; k < n; k++) {
    if (tc[k].isEmpty) {
      statuses[k] = ShadowWordStatus.good;
      points += 1;
    }
  }
  return ShadowResult(
    words: [for (var k = 0; k < n; k++) ShadowWord(t[k], statuses[k])],
    score: (points / n * 100).round().clamp(0, 100),
  );
}
