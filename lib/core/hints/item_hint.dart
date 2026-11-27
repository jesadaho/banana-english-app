/// Speaking-game hints decided by the API (`hint` on each dealt Say It /
/// Describe It item, see the API's hints/hint-policy.ts). The app only
/// follows them, so hint behaviour changes without an app release.
enum WordBankMode { never, retry, always }

class ItemHint {
  const ItemHint({
    this.frame,
    this.retryFrame,
    this.wordBank = WordBankMode.never,
    this.letterHints = 3,
    this.reveal = true,
  });

  /// Sentence frame on the first try (`I am _____`, `I ___`); null = none.
  final String? frame;

  /// Frame when a missed item comes back for its second try; null = none.
  final String? retryFrame;

  /// Tap Mode word bank while speaking.
  final WordBankMode wordBank;

  /// Say It letter-hint uses per round (0 hides the button).
  final int letterHints;

  /// Say It "show answer" button.
  final bool reveal;

  /// Older API without `hint`: the frame always, no word bank.
  factory ItemHint.legacy({String? frame}) =>
      ItemHint(frame: frame, retryFrame: frame);

  String? frameFor({required bool retry}) => retry ? retryFrame : frame;

  bool showWordBank({required bool retry}) =>
      wordBank == WordBankMode.always ||
      (wordBank == WordBankMode.retry && retry);

  static ItemHint? fromJson(Object? raw) {
    if (raw is! Map) return null;
    String? text(Object? v) {
      final s = v is String ? v.trim() : '';
      return s.isEmpty ? null : s;
    }

    final bank = switch (raw['wordBank']) {
      'always' => WordBankMode.always,
      'retry' => WordBankMode.retry,
      _ => WordBankMode.never,
    };
    final letters = raw['letterHints'];
    return ItemHint(
      frame: text(raw['frame']),
      retryFrame: text(raw['retryFrame']),
      wordBank: bank,
      letterHints: letters is num ? letters.toInt().clamp(0, 10) : 3,
      reveal: raw['reveal'] is bool ? raw['reveal'] as bool : true,
    );
  }
}
