import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../chat_room/presentation/widgets/savior_buttons.dart';
import 'tap_answer_board.dart';
import 'tap_mode.dart';

/// Lesson bottom bar in Tap Mode: the word board, then
/// [กลับไปฝึกพูด] · [ตรวจคำตอบ] · [ข้าม]. Replaces the mic bar while on.
///
/// Give it a key per turn (lesson + expected sentence + turn number).
class LessonTapPanel extends ConsumerStatefulWidget {
  const LessonTapPanel({
    super.key,
    required this.lessonId,
    required this.answer,
    required this.options,
    required this.enabled,
    required this.onSubmit,
    required this.onBackToSpeaking,
    this.onSkip,
  });

  final String lessonId;

  /// The turn's expected sentence.
  final String answer;

  /// Choice turns: every option sentence (any may be built).
  final List<String> options;
  final bool enabled;
  final ValueChanged<String> onSubmit;
  final VoidCallback onBackToSpeaking;
  final VoidCallback? onSkip;

  @override
  ConsumerState<LessonTapPanel> createState() => _LessonTapPanelState();
}

class _LessonTapPanelState extends ConsumerState<LessonTapPanel> {
  List<String>? _chips;
  String _built = '';

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final result = await ref.read(tapModeApiProvider).choices(
          lessonId: widget.lessonId,
          items: [
            TapItemRequest(
              id: 'turn',
              answer: widget.answer,
              options: [
                for (final o in widget.options)
                  if (tapKey(o) != tapKey(widget.answer)) o,
              ],
            ),
          ],
        );
    if (!mounted) return;
    setState(() => _chips = result['turn'] ?? fallbackChips(widget.answer));
  }

  @override
  Widget build(BuildContext context) {
    final chips = _chips;
    final canCheck = widget.enabled && _built.trim().isNotEmpty;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.lg,
      ),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (chips == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              )
            else
              TapAnswerBoard(
                chips: chips,
                enabled: widget.enabled,
                onChanged: (text) => setState(() => _built = text),
              ),
            const SizedBox(height: AppSpacing.md),
            TapModeCheckBar(
              onCheck: canCheck ? () => widget.onSubmit(_built) : null,
              onBackToSpeaking: widget.onBackToSpeaking,
              right: widget.onSkip != null
                  ? SideControlButton(
                      emoji: '⏭️',
                      icon: Icons.skip_next_outlined,
                      label: 'ข้าม',
                      onTap: widget.onSkip,
                      enabled: widget.enabled,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
