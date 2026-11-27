import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';

/// Say It / Describe It: the Tap Mode word bank shown as a hint while
/// speaking, when the item's API hint says so (`ItemHint.wordBank`).
/// Read-only: tap a word to hear it, then say the whole sentence. Answer
/// words are mixed with distractors, so it does not give the order away.
class SpeakWordBank extends StatelessWidget {
  const SpeakWordBank({
    super.key,
    required this.words,
    required this.english,
    this.onWord,
  });

  final List<String> words;
  final bool english;

  /// Plays the word; null disables taps (busy / listening).
  final ValueChanged<String>? onWord;

  static const _ink = Color(0xFF3B2A20);
  static const _muted = Color(0xFF8A7B6E);
  static const _line = Color(0xFFE8DCC8);

  @override
  Widget build(BuildContext context) {
    if (words.isEmpty) return const SizedBox.shrink();
    return Column(
      key: const Key('speak-word-bank'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          english ? '💡 Words you can use · tap to hear' : '💡 คำที่ใช้ได้ · แตะเพื่อฟัง',
          style: AppTheme.thai(fontSize: 13, fontWeight: FontWeight.w600, color: _muted),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: [
            for (final w in words)
              Semantics(
                button: onWord != null,
                label: w,
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: onWord == null
                      ? null
                      : () {
                          HapticFeedback.selectionClick();
                          onWord!(w);
                        },
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 36, minWidth: 36),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _line, width: 1.5),
                    ),
                    child: Text(
                      w,
                      style: AppTheme.latin(fontSize: 15, fontWeight: FontWeight.w700, color: _ink),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
