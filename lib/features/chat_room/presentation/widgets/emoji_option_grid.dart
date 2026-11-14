import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../domain/entities/entities.dart';

/// Horizontal gap between emoji choice chips.
const kEmojiChoiceGap = 6.0;

/// Chip width for a centered row (2–4 options).
double emojiChoiceChipWidth(double maxWidth, int count) {
  if (count <= 0) return 0;
  const minChip = 72.0;
  const maxChip = 112.0;
  final totalGaps = kEmojiChoiceGap * (count - 1);
  final even = (maxWidth - totalGaps) / count;
  return even.clamp(minChip, maxChip);
}

/// Cell width for one column in the adaptive grid.
double emojiOptionGridCellWidth(double maxWidth, int columns) {
  return (maxWidth - kEmojiChoiceGap * (columns - 1)) / columns;
}

/// Whether options should use a multi-column grid instead of a single row.
bool emojiOptionsPreferGrid(List<EmojiChoiceOption> options) {
  if (options.length >= 3) return true;
  return options.any((o) => (o.label?.trim().length ?? 0) > 12);
}

/// Longest label length among options (0 if all unlabeled).
int emojiOptionsMaxLabelLength(List<EmojiChoiceOption> options) {
  var maxLen = 0;
  for (final option in options) {
    final len = option.label?.trim().length ?? 0;
    if (len > maxLen) maxLen = len;
  }
  return maxLen;
}

/// Pick 2 or 3 columns from available width + label length.
///
/// Short words (Hello / Yes / shirt) on a wide chat bubble → 3.
/// Longer phrases (Good morning / You're welcome) → 2.
int emojiOptionsColumnCount(
  List<EmojiChoiceOption> options, {
  required double maxWidth,
}) {
  final count = options.length;
  if (count <= 1) return 1;
  if (count == 2) return 2;

  final maxLabel = emojiOptionsMaxLabelLength(options);
  const minCellShort = 84.0;
  const minCellMedium = 96.0;

  final canFit3Short = maxWidth >= (minCellShort * 3 + kEmojiChoiceGap * 2);
  final canFit3Medium = maxWidth >= (minCellMedium * 3 + kEmojiChoiceGap * 2);

  // Very short labels (Hi, Yes, shirt) → prefer 3 when width allows.
  if (maxLabel <= 10 && canFit3Short) return 3;
  // Medium labels (Thank you, Excuse me) → 3 only on wider bubbles.
  if (maxLabel <= 14 && canFit3Medium) return 3;

  return 2;
}

/// Adaptive 2–3 column grid for emoji + label chips.
class EmojiOptionGrid extends StatelessWidget {
  const EmojiOptionGrid({
    super.key,
    required this.options,
    required this.selectedIndex,
    required this.onSelect,
    this.emojiSize = 28,
    this.labelFontSize = 11,
  });

  final List<EmojiChoiceOption> options;
  final int? selectedIndex;
  final ValueChanged<int>? onSelect;
  final double emojiSize;
  final double labelFontSize;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final columns = emojiOptionsColumnCount(
          options,
          maxWidth: maxWidth,
        );
        final cellWidth = emojiOptionGridCellWidth(maxWidth, columns);
        final rows = <Widget>[];
        final rowCount = (options.length + columns - 1) ~/ columns;

        for (var row = 0; row < rowCount; row++) {
          final start = row * columns;
          final itemsInRow =
              row < rowCount - 1 ? columns : options.length - start;
          final isPartialRow = itemsInRow < columns;

          rows.add(
            Padding(
              padding: EdgeInsets.only(top: row > 0 ? kEmojiChoiceGap : 0),
              child: Row(
                mainAxisAlignment: isPartialRow
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.start,
                children: [
                  for (var col = 0; col < itemsInRow; col++) ...[
                    if (col > 0) const SizedBox(width: kEmojiChoiceGap),
                    SizedBox(
                      width: cellWidth,
                      child: _EmojiOptionChip(
                        option: options[start + col],
                        selected: selectedIndex == start + col,
                        onTap: onSelect == null
                            ? null
                            : () => onSelect!(start + col),
                        emojiSize: emojiSize,
                        labelFontSize: labelFontSize,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }

        return Column(mainAxisSize: MainAxisSize.min, children: rows);
      },
    );
  }
}

class _EmojiOptionChip extends StatelessWidget {
  const _EmojiOptionChip({
    required this.option,
    required this.selected,
    this.onTap,
    required this.emojiSize,
    required this.labelFontSize,
  });

  final EmojiChoiceOption option;
  final bool selected;
  final VoidCallback? onTap;
  final double emojiSize;
  final double labelFontSize;

  @override
  Widget build(BuildContext context) {
    final label = option.label?.trim();
    return Material(
      color:
          selected ? AppColors.journeyProfileCard : AppColors.creamBackground,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppColors.homeCtaBrown : AppColors.cardBorder,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(option.emoji, style: TextStyle(fontSize: emojiSize)),
              if (label != null && label.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.latin(
                    fontSize: labelFontSize,
                    fontWeight: FontWeight.w700,
                    color: AppColors.charcoal,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
