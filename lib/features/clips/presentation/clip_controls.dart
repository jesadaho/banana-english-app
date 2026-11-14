import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import 'clips_style.dart';

/// Pref shared by Dictation + Shadowing: go to the next line by itself after
/// a correct answer / a passing read.
const clipsAutoNextKey = 'clips_auto_next';

/// Toggle chip (TH, Auto): filled yellow = on, outline = off. No "on/off"
/// text — the look is the state.
class ClipToggleChip extends StatelessWidget {
  const ClipToggleChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon = Icons.translate_rounded,
    this.semanticsLabel,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData icon;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? ClipColors.ink : ClipColors.muted;
    return Semantics(
      button: true,
      toggled: selected,
      label: semanticsLabel ?? label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minHeight: 34, minWidth: 56),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? ClipColors.yellow : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? ClipColors.yellow : ClipColors.line,
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: fg),
              const SizedBox(width: 4),
              Text(
                label,
                style: AppTheme.latin(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: fg,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom bar for Dictation + Shadowing: [left] · main action · [skip/next].
/// Side slots are the same fixed width so the main action sits dead centre.
/// [left] is free for a future "step back"; empty for now.
class ClipPracticeBar extends StatelessWidget {
  const ClipPracticeBar({
    super.key,
    required this.center,
    required this.right,
    this.left,
    this.centerExpands = false,
  });

  static const sideWidth = 92.0;

  final Widget center;
  final Widget right;
  final Widget? left;

  /// Dictation's Check button fills the middle; Shadowing's mic doesn't.
  final bool centerExpands;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: sideWidth,
          child: Align(alignment: Alignment.centerLeft, child: left),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: centerExpands ? center : Center(child: center),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: sideWidth,
          child: Align(alignment: Alignment.centerRight, child: right),
        ),
      ],
    );
  }
}

/// "ข้าม ›" / "ถัดไป ›" — same look in Dictation and Shadowing.
/// [highlighted]: yellow when moving on is the suggested next step.
class ClipMoveOnButton extends StatelessWidget {
  const ClipMoveOnButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.highlighted = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: ClipPracticeBar.sideWidth,
      height: 52,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: ClipColors.brown,
          backgroundColor: highlighted ? ClipColors.yellow : Colors.white,
          side: BorderSide(
            color: highlighted ? ClipColors.yellow : ClipColors.line,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.thai(fontSize: 15, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}

/// Audio context for the "correct" ding in Dictation / Shadowing: mix with
/// the video instead of taking the audio session. On iOS the default
/// context interrupts the YouTube WebView, so the next line started, played
/// a moment and stopped.
AudioContext clipsSfxAudioContext() => AudioContext(
      iOS: AudioContextIOS(
        category: AVAudioSessionCategory.playback,
        options: const {AVAudioSessionOptions.mixWithOthers},
      ),
      android: const AudioContextAndroid(
        contentType: AndroidContentType.sonification,
        usageType: AndroidUsageType.assistanceSonification,
        audioFocus: AndroidAudioFocus.none,
      ),
    );

/// A player for clip SFX that never interrupts the video.
AudioPlayer newClipsSfxPlayer() {
  final p = AudioPlayer();
  p.setAudioContext(clipsSfxAudioContext()).catchError((_) {});
  return p;
}
