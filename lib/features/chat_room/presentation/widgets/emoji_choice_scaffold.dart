import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../domain/entities/entities.dart';
import 'emoji_option_grid.dart';

/// Compact emoji (+ label) scaffolds under the AI bubble.
/// Tap highlights an option for STT bias; speech still goes through the mic.
class EmojiChoiceScaffold extends StatelessWidget {
  const EmojiChoiceScaffold({
    super.key,
    required this.prompt,
    this.selectedIndex,
    this.onSelect,
  });

  final EmojiChoicePrompt prompt;
  final int? selectedIndex;
  final ValueChanged<int>? onSelect;

  @override
  Widget build(BuildContext context) {
    final options = prompt.options;
    if (options.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxWidth = constraints.maxWidth;
          if (emojiOptionsPreferGrid(options)) {
            return EmojiOptionGrid(
              options: options,
              selectedIndex: selectedIndex,
              onSelect: onSelect,
              emojiSize: 26,
            );
          }
          if (options.length <= 4) {
            final chipWidth = emojiChoiceChipWidth(maxWidth, options.length);
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < options.length; i++) ...[
                  if (i > 0) const SizedBox(width: kEmojiChoiceGap),
                  SizedBox(
                    width: chipWidth,
                    child: _EmojiChoiceChip(
                      option: options[i],
                      selected: selectedIndex == i,
                      onTap: onSelect == null ? null : () => onSelect!(i),
                    ),
                  ),
                ],
              ],
            );
          }
          return Wrap(
            alignment: WrapAlignment.center,
            spacing: kEmojiChoiceGap,
            runSpacing: kEmojiChoiceGap,
            children: [
              for (var i = 0; i < options.length; i++)
                SizedBox(
                  width: 72,
                  child: _EmojiChoiceChip(
                    option: options[i],
                    selected: selectedIndex == i,
                    onTap: onSelect == null ? null : () => onSelect!(i),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _EmojiChoiceChip extends StatelessWidget {
  const _EmojiChoiceChip({
    required this.option,
    required this.selected,
    this.onTap,
  });

  final EmojiChoiceOption option;
  final bool selected;
  final VoidCallback? onTap;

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
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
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
              Text(option.emoji, style: const TextStyle(fontSize: 26)),
              if (label != null && label.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.latin(
                    fontSize: 11,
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
