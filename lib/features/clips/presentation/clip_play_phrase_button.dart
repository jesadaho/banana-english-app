import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/clip_models.dart';
import 'clip_playback.dart';
import 'clips_style.dart';

/// Play controls for one line (Dictation + Shadowing), top-left of the card:
/// [▶/❚❚ play–pause]  [↻ replay from the start]  ……  [1× / 0.75×]
class ClipPlayPhraseButton extends StatefulWidget {
  const ClipPlayPhraseButton({
    super.key,
    required this.english,
    required this.playback,
    required this.sentence,
    required this.onPlay,
    this.trailing,
  });

  final bool english;
  final ClipPlayback playback;
  final ClipSentence sentence;

  /// Called with the chosen speed (1.0 or 0.75); the parent plays the line
  /// from its start.
  final ValueChanged<double> onPlay;

  /// Extra widget at the right end (after the speed pill), e.g. a TH toggle.
  final Widget? trailing;

  @override
  State<ClipPlayPhraseButton> createState() => _ClipPlayPhraseButtonState();
}

class _ClipPlayPhraseButtonState extends State<ClipPlayPhraseButton> {
  bool _slow = false;

  bool get _playingThis {
    final p = widget.playback.playingSentence;
    return p != null &&
        p.startMs == widget.sentence.startMs &&
        p.endMs == widget.sentence.endMs;
  }

  void _play() {
    HapticFeedback.selectionClick();
    widget.onPlay(_slow ? 0.75 : 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final english = widget.english;
    return ListenableBuilder(
      listenable: widget.playback,
      builder: (context, _) {
        final playing = _playingThis;
        return Row(
          children: [
            _Round(
              size: 40,
              color: ClipColors.yellow,
              icon: playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              iconColor: ClipColors.ink,
              label: playing
                  ? (english ? 'Pause' : 'หยุด')
                  : (english ? 'Play this line' : 'ฟังประโยคนี้'),
              onTap: () {
                if (playing) {
                  HapticFeedback.selectionClick();
                  widget.playback.pause();
                } else {
                  _play();
                }
              },
            ),
            const SizedBox(width: 10),
            _Round(
              size: 34,
              color: ClipColors.chip,
              icon: Icons.replay_rounded,
              iconColor: ClipColors.brown,
              label: english ? 'Replay from the start' : 'เล่นใหม่ตั้งแต่ต้น',
              onTap: _play,
            ),
            const Spacer(),
            Semantics(
              button: true,
              toggled: _slow,
              label: english ? 'Slow speed' : 'เล่นช้า',
              child: InkWell(
                borderRadius: BorderRadius.circular(17),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _slow = !_slow);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _slow ? ClipColors.brown : Colors.white,
                    borderRadius: BorderRadius.circular(17),
                    border: Border.all(
                      color: _slow ? ClipColors.brown : ClipColors.line,
                    ),
                  ),
                  child: Text(
                    _slow ? '0.75×' : '1×',
                    style: AppTheme.latin(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: _slow ? Colors.white : ClipColors.brown,
                    ),
                  ),
                ),
              ),
            ),
            if (widget.trailing != null) ...[
              const SizedBox(width: 8),
              widget.trailing!,
            ],
          ],
        );
      },
    );
  }
}

class _Round extends StatelessWidget {
  const _Round({
    required this.size,
    required this.color,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
  });

  final double size;
  final Color color;
  final IconData icon;
  final Color iconColor;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkResponse(
        onTap: onTap,
        radius: size / 2 + 6,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 120),
            child: Icon(
              icon,
              key: ValueKey(icon),
              size: size * 0.6,
              color: iconColor,
            ),
          ),
        ),
      ),
    );
  }
}
