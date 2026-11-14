import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/in_on_at_content.dart';
import '../../domain/in_on_at_item.dart';
import 'in_on_at_triangle.dart';

/// Result screen: tap a missed word to see why the answer is in / on / at.
Future<void> showInOnAtMissSheet(
  BuildContext context,
  InOnAtRoundResult round,
) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => InOnAtMissSheet(round: round),
  );
}

/// What the tier of [prep] covers, e.g. `วัน · วันที่` for `on` (time).
String inOnAtTierTh(InOnAtTierCopy copy, String prep) => switch (prep) {
      'in' => copy.inTh,
      'on' => copy.onTh,
      _ => copy.atTh,
    };

class InOnAtMissSheet extends ConsumerWidget {
  const InOnAtMissSheet({super.key, required this.round});

  final InOnAtRoundResult round;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = round.item;
    final copy = InOnAtTierCopy.forItem(item);
    final heard = round.heardPrep;
    final saidWrong =
        heard != null && heard != item.answer && InOnAtContent.answers.contains(heard);

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.creamBackground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.cardBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'ทำไมต้อง ${item.answer}?',
                style: AppTheme.thai(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: InOnAtColors.navy,
                ),
              ),
              const SizedBox(height: 12),
              _SentenceCard(
                item: item,
                onSpeak: () => unawaited(
                  ref.read(ttsServiceProvider).speak(item.filledSentence),
                ),
              ),
              if (saidWrong) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _AnswerPill(
                        label: 'คุณพูด',
                        phrase: '${heard!} ${item.word}',
                        correct: false,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _AnswerPill(
                        label: 'ที่ถูก',
                        phrase: item.answerPhrase,
                        correct: true,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              _ReasonRow(
                prep: item.answer,
                correct: true,
                text: item.reasonTh.isNotEmpty
                    ? item.reasonTh
                    : '${item.answer} ใช้กับ ${inOnAtTierTh(copy, item.answer)}',
              ),
              if (saidWrong) ...[
                const SizedBox(height: 8),
                _ReasonRow(
                  prep: heard!,
                  correct: false,
                  text: '$heard ใช้กับ ${inOnAtTierTh(copy, heard)} '
                      '— แต่ "${item.word}" ไม่ได้อยู่ชั้นนี้',
                ),
              ],
              const SizedBox(height: 16),
              InOnAtTriangle(
                copy: copy,
                tierHeight: 44,
                highlight: item.answer,
                chipWord: item.word,
                chipCorrect: true,
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                style: FilledButton.styleFrom(
                  backgroundColor: InOnAtColors.navy,
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  'เข้าใจแล้ว',
                  style: AppTheme.thai(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SentenceCard extends StatelessWidget {
  const _SentenceCard({required this.item, required this.onSpeak});

  final InOnAtItem item;
  final VoidCallback onSpeak;

  @override
  Widget build(BuildContext context) {
    final parts = item.sentence.split('___');
    final base = AppTheme.latin(
      fontSize: 19,
      fontWeight: FontWeight.w700,
      color: AppColors.charcoal,
      height: 1.4,
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 6, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                style: base,
                children: [
                  TextSpan(text: parts.first),
                  if (parts.length > 1) ...[
                    WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: InOnAtColors.fill(item.answer),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(item.answer, style: base),
                      ),
                    ),
                    TextSpan(text: parts.sublist(1).join('___')),
                  ],
                ],
              ),
            ),
          ),
          IconButton(
            onPressed: onSpeak,
            tooltip: 'ฟังประโยค',
            icon: const Icon(
              Icons.volume_up_rounded,
              color: InOnAtColors.navy,
            ),
          ),
        ],
      ),
    );
  }
}

class _AnswerPill extends StatelessWidget {
  const _AnswerPill({
    required this.label,
    required this.phrase,
    required this.correct,
  });

  final String label;
  final String phrase;
  final bool correct;

  @override
  Widget build(BuildContext context) {
    final color = correct ? InOnAtColors.correct : InOnAtColors.wrong;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTheme.thai(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Icon(
                correct ? Icons.check_circle_rounded : Icons.cancel_rounded,
                size: 16,
                color: color,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  phrase,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.latin(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.charcoal,
                  ).copyWith(
                    decoration: correct ? null : TextDecoration.lineThrough,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReasonRow extends StatelessWidget {
  const _ReasonRow({
    required this.prep,
    required this.correct,
    required this.text,
  });

  final String prep;
  final bool correct;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: correct ? const Color(0xFFFFF6D6) : const Color(0xFFF5F5F7),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: InOnAtColors.fill(prep),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              prep,
              style: AppTheme.latin(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.charcoal,
              ).copyWith(
                decoration: correct ? null : TextDecoration.lineThrough,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: AppTheme.thai(
                fontSize: 14,
                color: AppColors.headingBrown,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
