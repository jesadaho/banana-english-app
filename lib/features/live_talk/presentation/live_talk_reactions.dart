import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../live_talk_rtc.dart';

/// Reaction on someone's avatar: pops up in the middle of the avatar, holds,
/// then shrinks into the avatar's top-right corner and fades. Same motion for
/// seats and listeners (it scales with the avatar). One at a time per person.
/// Call [LiveTalkReactionLayerState.show] with the avatar's rect in this layer.
class LiveTalkReactionLayer extends StatefulWidget {
  const LiveTalkReactionLayer({super.key});

  @override
  State<LiveTalkReactionLayer> createState() => LiveTalkReactionLayerState();
}

class LiveTalkReactionLayerState extends State<LiveTalkReactionLayer> {
  static const _maxOnScreen = 24;
  final _items = <_Pop>[];
  int _seq = 0;

  void show(String emoji, Rect avatar, {String? from}) {
    if (!mounted) return;
    if (from != null) _items.removeWhere((p) => p.from == from);
    if (_items.length >= _maxOnScreen) _items.removeAt(0);
    final item = _Pop(id: _seq++, emoji: emoji, avatar: avatar, from: from);
    setState(() => _items.add(item));
    Timer(_Pop.duration, () {
      if (!mounted) return;
      setState(() => _items.removeWhere((p) => p.id == item.id));
    });
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return IgnorePointer(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final p in _items)
            TweenAnimationBuilder<double>(
              key: ValueKey(p.id),
              tween: Tween(begin: 0, end: 1),
              duration: _Pop.duration,
              builder: (context, t, child) {
                final f = _Pop.frame(t, still: still);
                final size = p.size;
                final centre = Offset.lerp(p.avatar.center, p.corner, f.move)!;
                return Positioned(
                  left: centre.dx - size / 2,
                  top: centre.dy - size / 2,
                  width: size,
                  height: size,
                  child: Opacity(
                    opacity: f.opacity,
                    child: Transform.scale(scale: f.scale, child: child),
                  ),
                );
              },
              child: FittedBox(
                child: Text(p.emoji, style: const TextStyle(fontSize: 64)),
              ),
            ),
        ],
      ),
    );
  }
}

class _Pop {
  _Pop({
    required this.id,
    required this.emoji,
    required this.avatar,
    this.from,
  });

  static const duration = Duration(milliseconds: 1700);

  final int id;
  final String emoji;
  final Rect avatar;
  final String? from;

  /// Shown larger than the avatar so a listener's 30px circle still reads
  /// (seat 51 → ~72, listener stays at 64).
  double get size => math.max(64, avatar.shortestSide * 1.4);

  /// Where it settles: the avatar's top-right edge, like a badge.
  Offset get corner {
    final r = avatar.shortestSide / 2;
    return avatar.center + Offset(r * 0.78, -r * 0.78);
  }

  /// Timeline (t 0→1): pop 0–.16 · hold –.55 · to corner –.80 · fade –1.
  static ({double scale, double move, double opacity}) frame(
    double t, {
    required bool still,
  }) {
    if (still) {
      return (scale: 1.0, move: 0.0, opacity: t < 0.8 ? 1.0 : (1 - t) / 0.2);
    }
    double seg(double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);
    final pop = Curves.easeOutBack.transform(seg(0, 0.16));
    final go = Curves.easeInOutCubic.transform(seg(0.55, 0.80));
    final scale = pop * (1 - 0.55 * go); // 1.0 → 0.45 at the corner
    final opacity = t < 0.84 ? 1.0 : 1 - seg(0.84, 1);
    return (scale: scale, move: go, opacity: opacity);
  }
}

/// Pill tray above the controls: tap one emoji to send it to the room.
class LiveTalkReactionTray extends StatelessWidget {
  const LiveTalkReactionTray({
    super.key,
    required this.english,
    required this.onPick,
  });

  final bool english;
  final ValueChanged<String> onPick;

  static String? hint(String emoji, {required bool english}) => switch (emoji) {
        '✋' => english ? 'I want to talk' : 'อยากพูด',
        '🐢' => english ? 'Slower, please' : 'ช้าหน่อย',
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF232A38),
      shape: const StadiumBorder(side: BorderSide(color: Color(0xFF39414F))),
      elevation: 8,
      shadowColor: Colors.black54,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final emoji in LiveTalkRtc.reactions)
              Tooltip(
                message: hint(emoji, english: english) ?? emoji,
                child: Semantics(
                  button: true,
                  label: hint(emoji, english: english) ?? emoji,
                  child: InkResponse(
                    radius: 24,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onPick(emoji);
                    },
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Center(
                        child: Text(emoji, style: const TextStyle(fontSize: 24)),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Shown when the host calls me up: the mic is mine, but stays off until I
/// tap it. Includes a phrase for "I didn't catch that".
class LiveTalkCalledUpCard extends StatelessWidget {
  const LiveTalkCalledUpCard({
    super.key,
    required this.english,
    required this.hostName,
    required this.onMic,
    required this.onDismiss,
  });

  final bool english;
  final String hostName;
  final VoidCallback onMic;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final style = english ? AppTheme.latin : AppTheme.thai;
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 10, 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF2D3C96), Color(0xFF3048DB)],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [
            BoxShadow(color: Color(0x593048DB), blurRadius: 24, offset: Offset(0, 8)),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    english
                        ? '$hostName invited you to speak 🎤'
                        : '$hostName เชิญคุณพูด 🎤',
                    style: style(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: onDismiss,
                  icon: const Icon(Icons.close_rounded,
                      color: Color(0xFFC9D6EE), size: 20),
                  tooltip: english ? 'Later' : 'ไว้ก่อน',
                ),
              ],
            ),
            const SizedBox(height: 4),
            Semantics(
              button: true,
              label: english ? 'Turn on mic' : 'เปิดไมค์',
              child: InkResponse(
                onTap: onMic,
                radius: 40,
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: Color(0x2EFFFFFF), spreadRadius: 6),
                    ],
                  ),
                  child: const Icon(Icons.mic_rounded,
                      size: 30, color: Color(0xFF0D1017)),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              english
                  ? "Your mic stays off until you tap it"
                  : 'ไมค์ยังไม่เปิดจนกว่าคุณจะกด',
              style: style(fontSize: 12, color: const Color(0xFFC9D6EE)),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFF203858),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                english
                    ? 'Didn’t catch it? Say “Could you say that again more slowly?”'
                    : 'ฟังไม่ทัน? ลองพูดว่า “Could you say that again more slowly?”',
                style: style(fontSize: 12, color: const Color(0xFFBBD9FF)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
