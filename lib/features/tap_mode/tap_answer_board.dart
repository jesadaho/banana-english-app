import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../chat_room/presentation/widgets/savior_buttons.dart' show SideControlButton;

/// Tap Mode board (one pattern for every node): the dashed answer line with
/// the picked chips, ⌫, and the word bank. Tap a bank chip to add it, tap a
/// picked chip (or ⌫) to take it back. The host screen owns "ตรวจคำตอบ" and
/// reads the sentence from [onChanged].
///
/// Give it a new [key] per question so the picks reset.
class TapAnswerBoard extends StatefulWidget {
  const TapAnswerBoard({
    super.key,
    required this.chips,
    required this.onChanged,
    this.enabled = true,
  });

  final List<String> chips;

  /// The built sentence ('' when nothing is picked).
  final ValueChanged<String> onChanged;
  final bool enabled;

  @override
  State<TapAnswerBoard> createState() => _TapAnswerBoardState();
}

class _TapAnswerBoardState extends State<TapAnswerBoard> {
  /// Indexes into [TapAnswerBoard.chips], in pick order.
  final List<int> _picked = [];

  static const _ink = Color(0xFF3B2A20);
  static const _line = Color(0xFFE8DCC8);
  static const _pickedBg = Color(0xFFFFF3C4);

  void _emit() {
    widget.onChanged(_picked.map((i) => widget.chips[i]).join(' '));
  }

  void _pick(int index) {
    if (!widget.enabled || _picked.contains(index)) return;
    HapticFeedback.selectionClick();
    setState(() => _picked.add(index));
    _emit();
  }

  void _unpick(int index) {
    if (!widget.enabled) return;
    HapticFeedback.selectionClick();
    setState(() => _picked.remove(index));
    _emit();
  }

  void _backspace() {
    if (!widget.enabled || _picked.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => _picked.removeLast());
    _emit();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: CustomPaint(
                painter: _DashedBorderPainter(color: _line, radius: 16),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 56),
                  padding: const EdgeInsets.all(10),
                  alignment: Alignment.centerLeft,
                  child: _picked.isEmpty
                      ? Text(
                          'แตะคำด้านล่างเพื่อเรียงคำตอบ',
                          style: AppTheme.thai(fontSize: 13, color: const Color(0xFFB0A090)),
                        )
                      : Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final i in _picked)
                              _Chip(
                                label: widget.chips[i],
                                background: _pickedBg,
                                border: _pickedBg,
                                onTap: () => _unpick(i),
                              ),
                          ],
                        ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            IconButton(
              tooltip: 'ลบคำล่าสุด',
              onPressed: _picked.isEmpty || !widget.enabled ? null : _backspace,
              icon: const Icon(Icons.backspace_outlined, color: _ink),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (var i = 0; i < widget.chips.length; i++)
              _Chip(
                label: widget.chips[i],
                used: _picked.contains(i),
                onTap: () => _pick(i),
              ),
          ],
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.onTap,
    this.used = false,
    this.background = Colors.white,
    this.border = const Color(0xFFE8DCC8),
  });

  final String label;
  final VoidCallback onTap;
  final bool used;
  final Color background;
  final Color border;

  @override
  Widget build(BuildContext context) {
    final chip = Container(
      constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: used ? const Color(0xFFF1ECE4) : background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: used ? const Color(0xFFF1ECE4) : border, width: 1.5),
        boxShadow: used
            ? null
            : const [BoxShadow(color: Color(0x14000000), offset: Offset(0, 2), blurRadius: 0)],
      ),
      child: Text(
        label,
        style: AppTheme.latin(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: used ? const Color(0xFFB8AEA2) : const Color(0xFF3B2A20),
        ),
      ),
    );
    return Semantics(
      button: true,
      enabled: !used,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: used ? null : onTap,
        child: used
            ? Stack(
                clipBehavior: Clip.none,
                children: [
                  chip,
                  const Positioned(
                    top: -5,
                    right: -5,
                    child: Icon(Icons.check_circle_rounded, size: 18, color: Color(0xFFB8AEA2)),
                  ),
                ],
              )
            : chip,
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)));
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 6), paint);
        d += 10;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) => old.color != color || old.radius != radius;
}

/// Speaking bar, same as the lesson bar: [ไม่สะดวกพูด] · mic · [right].
/// The two sides share the width so the mic stays centred.
class TapModeSpeakBar extends StatelessWidget {
  const TapModeSpeakBar({
    super.key,
    required this.mic,
    required this.onTapMode,
    this.right,
    this.toggleEnabled = true,
  });

  final Widget mic;

  /// null = Tap Mode not offered here (left side stays empty).
  final VoidCallback? onTapMode;
  final Widget? right;
  final bool toggleEnabled;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: onTapMode != null
              ? SideControlButton(
                  emoji: '⌨️',
                  icon: Icons.keyboard_alt_outlined,
                  label: 'ไม่สะดวกพูด',
                  onTap: onTapMode,
                  enabled: toggleEnabled,
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(width: AppSpacing.md),
        mic,
        const SizedBox(width: AppSpacing.md),
        Expanded(child: right ?? const SizedBox.shrink()),
      ],
    );
  }
}

/// Tap Mode bar, same as the lesson: [กลับไปฝึกพูด] · ตรวจคำตอบ · [right].
class TapModeCheckBar extends StatelessWidget {
  const TapModeCheckBar({
    super.key,
    required this.onCheck,
    required this.onBackToSpeaking,
    this.right,
    this.checkLabel = 'ตรวจคำตอบ',
  });

  /// null = disabled (nothing picked yet / busy).
  final VoidCallback? onCheck;
  final VoidCallback onBackToSpeaking;
  final Widget? right;
  final String checkLabel;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: SideControlButton(
            emoji: '🎤',
            icon: Icons.mic_none_rounded,
            label: 'กลับไปฝึกพูด',
            onTap: onBackToSpeaking,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          flex: 2,
          child: SizedBox(
            height: 56,
            child: FilledButton.icon(
              onPressed: onCheck,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.bananaYellow,
                foregroundColor: AppColors.charcoal,
                disabledBackgroundColor: const Color(0xFFF1ECE4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
              ),
              icon: const Icon(Icons.check_rounded),
              label: Text(
                checkLabel,
                style: AppTheme.thai(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.charcoal,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: right ?? const SizedBox.shrink()),
      ],
    );
  }
}
