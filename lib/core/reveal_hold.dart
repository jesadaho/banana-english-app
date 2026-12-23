import 'dart:async';

import 'package:flutter/material.dart';

/// Keeps a revealed answer on screen until it has been spoken, plus a moment to
/// read it, instead of a fixed delay that can cut the voice off.
class RevealHold {
  /// Reading time after the voice ends.
  static const afterSpeech = Duration(milliseconds: 1200);

  /// Shortest time on screen, for when the voice is off or fails at once.
  static const shortest = Duration(milliseconds: 2500);

  /// Gives up waiting for a voice that never reports its end.
  static const longestSpeech = Duration(seconds: 15);

  /// Taps right after the reveal belong to the answer, not to "continue".
  static const ignoreTaps = Duration(milliseconds: 700);

  Timer? _minimum;
  Timer? _limit;
  Timer? _reading;
  Timer? _tapGuard;
  VoidCallback? _then;
  bool _minimumDone = false;
  bool _speechDone = false;
  int _run = 0;

  /// Calls [then] once, after [speech] and the reading time, or on [skip].
  void start({
    required Future<void> speech,
    required VoidCallback then,
    Duration minimum = shortest,
  }) {
    cancel();
    final run = _run;
    _then = then;
    _minimumDone = false;
    _speechDone = false;
    _tapGuard = Timer(ignoreTaps, () {});
    _minimum = Timer(minimum, () {
      _minimumDone = true;
      _finishIfReady();
    });
    void spoken() {
      if (run != _run || _speechDone || _reading != null) return;
      _limit?.cancel();
      _reading = Timer(afterSpeech, () {
        _speechDone = true;
        _finishIfReady();
      });
    }

    _limit = Timer(longestSpeech, spoken);
    unawaited(speech.then((_) => spoken(), onError: (Object _) => spoken()));
  }

  void _finishIfReady() {
    if (_minimumDone && _speechDone) _finish();
  }

  void _finish() {
    final then = _then;
    cancel();
    then?.call();
  }

  /// The learner tapped to move on.
  void skip() {
    if (_then == null || (_tapGuard?.isActive ?? false)) return;
    _finish();
  }

  void cancel() {
    _run++;
    _then = null;
    _minimum?.cancel();
    _limit?.cancel();
    _reading?.cancel();
    _tapGuard?.cancel();
    _reading = null;
  }
}

/// Lets a tap anywhere end the [hold] while an answer is revealed. Buttons
/// inside [child] keep their own taps.
class RevealTapArea extends StatelessWidget {
  const RevealTapArea({
    super.key,
    required this.hold,
    required this.active,
    required this.child,
  });

  final RevealHold hold;
  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: active ? hold.skip : null,
        child: child,
      );
}

/// Copy for the first miss: no answer shown yet.
String secondTryMessage({required bool english}) =>
    english ? 'Not quite — try once more' : 'ยังไม่ใช่ ลองอีกทีนะ';

String tapToContinueLabel({required bool english}) =>
    english ? 'Tap to continue' : 'แตะเพื่อไปต่อ';
