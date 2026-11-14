import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Tracks press-and-hold with a global pointer route so release is detected even
/// when the finger lifts outside the button or the widget rebuilds mid-gesture.
class HoldToSpeakPointerTracker {
  int? _pointer;
  bool _fingerDown = false;
  void Function(PointerEvent event)? _routeHandler;
  VoidCallback? _onPressRelease;

  bool get fingerDown => _fingerDown;
  bool get hasActivePointer => _pointer != null;

  void handleDown(
    PointerDownEvent event, {
    required VoidCallback onPressStart,
    required VoidCallback onPressRelease,
  }) {
    if (_pointer != null) return;

    _pointer = event.pointer;
    _fingerDown = true;
    _onPressRelease = onPressRelease;
    onPressStart();

    _routeHandler = (PointerEvent pointerEvent) {
      if (pointerEvent is! PointerUpEvent &&
          pointerEvent is! PointerCancelEvent) {
        return;
      }
      _tearDownRoute();
      _fingerDown = false;
      _onPressRelease?.call();
      _onPressRelease = null;
    };

    GestureBinding.instance.pointerRouter.addRoute(_pointer!, _routeHandler!);
  }

  void _tearDownRoute() {
    final pointer = _pointer;
    final handler = _routeHandler;
    if (pointer != null && handler != null) {
      GestureBinding.instance.pointerRouter.removeRoute(pointer, handler);
    }
    _pointer = null;
    _routeHandler = null;
  }

  /// Returns true when the mic session should be ended by the caller.
  bool finish({
    required bool endSession,
    bool sessionActive = false,
  }) {
    final wasDown = _fingerDown;
    final hadPointer = _pointer != null;
    _tearDownRoute();
    _fingerDown = false;
    _onPressRelease = null;
    return endSession && (wasDown || sessionActive || hadPointer);
  }
}
