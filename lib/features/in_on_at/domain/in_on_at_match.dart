import 'in_on_at_item.dart';

enum InOnAtVerdictKind { correct, wrong, noPreposition }

class InOnAtVerdict {
  const InOnAtVerdict(this.kind, {this.heardPrep});

  final InOnAtVerdictKind kind;

  /// `in` | `on` | `at` when one was heard.
  final String? heardPrep;
}

const _preps = {'in', 'on', 'at'};

/// Common STT slips for the three short words.
const _aliases = {
  'inn': 'in',
  'onn': 'on',
  'own': 'on',
  'add': 'at',
  'ad': 'at',
  'et': 'at',
};

const _skipWords = {'the', 'a', 'an', 'my', 'your', 'his', 'her'};

List<String> _tokens(String text) => text
    .toLowerCase()
    .replaceAll(RegExp(r"[^a-z0-9']+"), ' ')
    .trim()
    .split(RegExp(r'\s+'))
    .where((t) => t.isNotEmpty)
    .map((t) => _aliases[t] ?? t)
    .toList();

/// Judges only the preposition: the word right before the item's key word
/// (skipping the/a/my…), else the first in/on/at heard anywhere.
///
/// Don't use the fuzzy Say It matcher here — it can pass "in Monday".
InOnAtVerdict evaluateInOnAt(String transcript, InOnAtItem item) {
  final heard = _tokens(transcript);
  if (heard.isEmpty) {
    return const InOnAtVerdict(InOnAtVerdictKind.noPreposition);
  }

  final keyWords = _tokens(item.word).where((t) => !_skipWords.contains(t));
  final key = keyWords.isEmpty ? null : keyWords.first;

  String? prep;
  if (key != null) {
    final keyIndex = heard.indexOf(key);
    if (keyIndex > 0) {
      // Look back a few words: "in the morning", "on the second floor".
      for (var i = keyIndex - 1; i >= 0 && i >= keyIndex - 4; i--) {
        if (_preps.contains(heard[i])) {
          prep = heard[i];
          break;
        }
      }
    }
  }
  prep ??= heard.firstWhere(_preps.contains, orElse: () => '');

  if (prep.isEmpty) {
    return const InOnAtVerdict(InOnAtVerdictKind.noPreposition);
  }
  return InOnAtVerdict(
    prep == item.answer ? InOnAtVerdictKind.correct : InOnAtVerdictKind.wrong,
    heardPrep: prep,
  );
}
