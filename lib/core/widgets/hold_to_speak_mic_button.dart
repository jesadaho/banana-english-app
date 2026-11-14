import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../feedback/app_haptics.dart';
import 'hold_to_speak_pointer.dart';

enum HoldToSpeakMicPhase {
  idle,
  preparing,
  listening,
}

/// Hold-to-speak mic used across mini-games and shared flows.
///
/// Uses immediate pointer-down feedback (not long-press) plus a global pointer
/// route so release always stops the mic session.
class HoldToSpeakMicButton extends StatefulWidget {
  const HoldToSpeakMicButton({
    super.key,
    required this.phase,
    required this.onLongPressStart,
    required this.onLongPressEnd,
    this.size = 72,
    this.idleColor,
    this.enabled = true,
  });

  final HoldToSpeakMicPhase phase;
  final VoidCallback onLongPressStart;
  final VoidCallback onLongPressEnd;
  final double size;
  final Color? idleColor;
  final bool enabled;

  @override
  State<HoldToSpeakMicButton> createState() => _HoldToSpeakMicButtonState();
}

class _HoldToSpeakMicButtonState extends State<HoldToSpeakMicButton>
    with SingleTickerProviderStateMixin {
  static const _rippleDuration = Duration(milliseconds: 1400);
  static const _rippleCount = 3;
  static const _rippleSpread = 28.0;

  late final AnimationController _rippleController;
  final HoldToSpeakPointerTracker _pointer = HoldToSpeakPointerTracker();

  @override
  void initState() {
    super.initState();
    _rippleController = AnimationController(
      vsync: this,
      duration: _rippleDuration,
    );
    _syncRipple();
  }

  @override
  void didUpdateWidget(HoldToSpeakMicButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.phase != widget.phase) {
      _syncRipple();
    }
  }

  bool get _sessionActive =>
      widget.phase == HoldToSpeakMicPhase.preparing ||
      widget.phase == HoldToSpeakMicPhase.listening;

  HoldToSpeakMicPhase get _effectivePhase {
    if (widget.phase == HoldToSpeakMicPhase.listening) {
      return HoldToSpeakMicPhase.listening;
    }
    if (widget.phase == HoldToSpeakMicPhase.preparing || _pointer.fingerDown) {
      return HoldToSpeakMicPhase.preparing;
    }
    return HoldToSpeakMicPhase.idle;
  }

  Color get _fillColor {
    return switch (_effectivePhase) {
      HoldToSpeakMicPhase.preparing => AppColors.micPreparingOrange,
      HoldToSpeakMicPhase.listening => AppColors.listeningRed,
      HoldToSpeakMicPhase.idle => widget.idleColor ?? AppColors.bananaYellow,
    };
  }

  bool get _isActive =>
      _effectivePhase == HoldToSpeakMicPhase.listening ||
      _effectivePhase == HoldToSpeakMicPhase.preparing;

  bool get _showRipple =>
      _effectivePhase == HoldToSpeakMicPhase.listening ||
      _effectivePhase == HoldToSpeakMicPhase.preparing;

  void _syncRipple() {
    if (_showRipple) {
      if (!_rippleController.isAnimating) {
        _rippleController.repeat();
      }
    } else {
      _rippleController
        ..stop()
        ..reset();
    }
  }

  Widget _rippleRing(double phase, Color color) {
    final t = Curves.easeOut.transform(phase.clamp(0.0, 1.0));
    final diameter = widget.size + t * _rippleSpread * 2;
    final opacity = (0.38 * (1 - t)).clamp(0.0, 0.38);

    return Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: color.withValues(alpha: opacity),
          width: 2.5,
        ),
      ),
    );
  }

  void _onPointerDown(PointerDownEvent event) {
    if (!widget.enabled || _pointer.hasActivePointer) return;
    AppHaptics.light();
    _pointer.handleDown(
      event,
      onPressStart: widget.onLongPressStart,
      onPressRelease: _handleRelease,
    );
    setState(() {});
    _syncRipple();
  }

  void _handleRelease() {
    widget.onLongPressEnd();
    if (mounted) {
      setState(() {});
      _syncRipple();
    }
  }

  @override
  void dispose() {
    final shouldEnd = _pointer.finish(
      endSession: true,
      sessionActive: _sessionActive,
    );
    if (shouldEnd) {
      widget.onLongPressEnd();
    }
    _rippleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fill = _fillColor;
    final isListening = _effectivePhase == HoldToSpeakMicPhase.listening;
    final showRipple = _showRipple;
    final outerSize = widget.size + _rippleSpread * 2;
    final rippleColor =
        isListening ? AppColors.listeningRed : AppColors.micPreparingOrange;

    // Fixed layout box — ripple overflows; button size/shadow never change on
    // hold so the control does not jump or grow under the finger.
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          if (showRipple)
            OverflowBox(
              maxWidth: outerSize,
              maxHeight: outerSize,
              child: AnimatedBuilder(
                animation: _rippleController,
                builder: (context, _) {
                  return Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      for (var i = 0; i < _rippleCount; i++)
                        _rippleRing(
                          (_rippleController.value + i / _rippleCount) % 1.0,
                          rippleColor,
                        ),
                    ],
                  );
                },
              ),
            ),
          Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: widget.enabled ? _onPointerDown : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                color: fill,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: fill.withValues(alpha: 0.45),
                    blurRadius: 10,
                    spreadRadius: 1,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(
                _isActive ? Icons.mic : Icons.mic_none,
                size: widget.size * 0.44,
                color: AppColors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

HoldToSpeakMicPhase holdToSpeakPhase({
  required bool isPreparing,
  required bool isListening,
}) {
  if (isListening) return HoldToSpeakMicPhase.listening;
  if (isPreparing) return HoldToSpeakMicPhase.preparing;
  return HoldToSpeakMicPhase.idle;
}
