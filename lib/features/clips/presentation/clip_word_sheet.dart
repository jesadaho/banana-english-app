import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../clip_analytics.dart';
import '../data/clips_repository.dart';
import '../domain/clip_models.dart';
import 'clips_style.dart';

/// Tap-a-word sheet: the word right away, meaning fills in when it arrives
/// (first tap of that word in that line asks the server's AI; later taps are
/// instant).
Future<void> showClipWordSheet({
  required BuildContext context,
  required String clipId,
  required ClipSentence sentence,
  required int wordIdx,
  required bool english,
}) {
  final words = sentence.text.trim().split(RegExp(r'\s+'));
  final word = wordIdx < words.length ? words[wordIdx] : '';
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _WordSheet(
      clipId: clipId,
      sentence: sentence,
      wordIdx: wordIdx,
      word: word,
      english: english,
    ),
  );
}

String _bare(String w) => w.replaceAll(RegExp(r"^[^A-Za-z0-9']+|[^A-Za-z0-9']+$"), '');

class _WordSheet extends ConsumerWidget {
  const _WordSheet({
    required this.clipId,
    required this.sentence,
    required this.wordIdx,
    required this.word,
    required this.english,
  });

  final String clipId;
  final ClipSentence sentence;
  final int wordIdx;
  final String word;
  final bool english;

  static const _ink = Color(0xFF2B1D12);
  static const _soft = Color(0xFF8E857C);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (clipId: clipId, idx: sentence.idx, wordIdx: wordIdx);
    // Analytics: meaning arrived / failed (first load of this word only).
    ref.listen(clipWordGlossProvider(key), (prev, next) {
      final base = {
        'clip_id': clipId,
        'idx': sentence.idx,
        'word_idx': wordIdx,
        'word': _bare(word).toLowerCase(),
      };
      if (next.hasValue && !(prev?.hasValue ?? false)) {
        logClipEvent(ref, ClipEvents.wordMeaningShown, base);
      } else if (next.hasError && !(prev?.hasError ?? false)) {
        final err = next.error;
        logClipEvent(ref, ClipEvents.wordMeaningFailed, {
          ...base,
          'error_type': err is DioException
              ? 'http_${err.response?.statusCode ?? 0}'
              : err.runtimeType.toString(),
        });
      }
    });
    final async = ref.watch(clipWordGlossProvider(key));
    final g = async.valueOrNull;
    final title = _bare(word);
    final lemma = g?.lemma ?? '';
    final meta = [
      if (g != null && g.pos.isNotEmpty) g.pos,
      if (lemma.isNotEmpty && lemma != title.toLowerCase())
        english ? 'from $lemma' : 'มาจาก $lemma',
    ].join('  ·  ');

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: ClipColors.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            // Word (yellow marker under it) + IPA, speaker on the right;
            // part of speech / base form under it.
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.end,
                    spacing: 10,
                    runSpacing: 2,
                    children: [
                      _Marked(
                        child: Text(
                          title,
                          style: AppTheme.latin(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            color: _ink,
                            height: 1.15,
                          ),
                        ),
                      ),
                      if (g != null && g.ipa.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            g.ipa,
                            style: AppTheme.latin(fontSize: 15, color: _soft),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Semantics(
                  button: true,
                  label: english ? 'Listen' : 'ฟังเสียง',
                  // White pill: yellow is already the marker under the word.
                  child: OutlinedButton(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      logClipEvent(ref, ClipEvents.wordListened, {
                        'clip_id': clipId,
                        'word': title.toLowerCase(),
                      });
                      unawaited(ref.read(ttsServiceProvider).speak(title));
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: ClipColors.ink,
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: ClipColors.line, width: 1.5),
                      shape: const StadiumBorder(),
                      minimumSize: const Size(52, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    child: const Icon(Icons.volume_up_rounded, size: 20),
                  ),
                ),
              ],
            ),
            if (meta.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                meta,
                style: AppTheme.latin(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _soft,
                ),
              ),
            ],
            if (sentence.highlightAt(wordIdx) case final h?) ...[
              const SizedBox(height: 14),
              _HighlightCard(
                highlight: h,
                text: h.textIn(sentence.text),
                english: english,
              ),
            ],
            const SizedBox(height: 18),
            async.when(
              loading: () => const _MeaningSkeleton(),
              error: (e, _) => Row(
                children: [
                  Expanded(
                    child: Text(
                      english
                          ? 'Couldn’t load the meaning'
                          : 'โหลดความหมายไม่สำเร็จ',
                      style: AppTheme.thai(fontSize: 14, color: ClipColors.red),
                    ),
                  ),
                  TextButton(
                    onPressed: () => ref.invalidate(clipWordGlossProvider(key)),
                    child: Text(english ? 'Retry' : 'ลองใหม่'),
                  ),
                ],
              ),
              data: (g) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    g.th,
                    style: AppTheme.thai(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                      height: 1.3,
                    ),
                  ),
                  if (g.note.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      g.note,
                      style: AppTheme.thai(fontSize: 14, color: _soft, height: 1.45),
                    ),
                  ],
                  if (g.example.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      decoration: BoxDecoration(
                        color: ClipColors.bg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            g.example,
                            style: AppTheme.latin(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _ink,
                            ),
                          ),
                          if (g.exampleTh.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              g.exampleTh,
                              style: AppTheme.thai(fontSize: 13, color: _soft),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Divider(height: 1, color: ClipColors.line),
            const SizedBox(height: 12),
            // Where it came from — the tapped word stands out.
            Text.rich(
              TextSpan(
                children: [
                  for (final (i, w) in sentence.text.trim().split(RegExp(r'\s+')).indexed) ...[
                    if (i > 0) const TextSpan(text: ' '),
                    TextSpan(
                      text: w,
                      // Same yellow as the picked word in the transcript.
                      style: i == wordIdx
                          ? const TextStyle(
                              color: _ink,
                              fontWeight: FontWeight.w800,
                              backgroundColor: ClipColors.yellow,
                            )
                          : null,
                    ),
                  ],
                ],
              ),
              style: AppTheme.latin(fontSize: 13, color: _soft, height: 1.45),
            ),
          ],
        ),
      ),
    );
  }
}

/// Highlighter-style yellow band behind the lower part of [child].
class _Marked extends StatelessWidget {
  const _Marked({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          left: -2,
          right: -2,
          bottom: 3,
          height: 11,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: ClipColors.yellow.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Two soft bars while the meaning loads (instead of a spinner).
class _MeaningSkeleton extends StatelessWidget {
  const _MeaningSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget bar(double w, double h) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(
            color: ClipColors.chip,
            borderRadius: BorderRadius.circular(8),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        bar(180, 24),
        const SizedBox(height: 10),
        bar(260, 14),
      ],
    );
  }
}


/// Shown in the word sheet when the tapped word sits inside a transcript
/// highlight: the whole phrase/pattern and its short Thai explanation.
class _HighlightCard extends StatelessWidget {
  const _HighlightCard({
    required this.highlight,
    required this.text,
    required this.english,
  });

  final ClipHighlight highlight;
  final String text;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final pattern = highlight.isPattern;
    final bg = pattern ? ClipColors.patternSoft : ClipColors.phraseSoft;
    final ink = pattern ? ClipColors.patternInk : ClipColors.phraseInk;
    final kind = pattern
        ? (english ? 'Sentence pattern' : 'รูปประโยค')
        : (english ? 'Useful phrase' : 'วลีที่ควรรู้');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            kind,
            style: AppTheme.thai(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: ink.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            text.replaceAll(RegExp(r"^[^A-Za-z0-9']+|[^A-Za-z0-9'.]+$"), ''),
            style: AppTheme.latin(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: ink,
            ),
          ),
          if (highlight.labelTh.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              highlight.labelTh,
              style: AppTheme.thai(fontSize: 14, color: const Color(0xFF3B2A20)),
            ),
          ],
        ],
      ),
    );
  }
}
