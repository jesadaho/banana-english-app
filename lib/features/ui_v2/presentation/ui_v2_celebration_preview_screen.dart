import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../domain/ui_v2_lesson_stats.dart';
import 'flutter_celebration/flutter_celebration_film.dart';
import 'ui_v2_celebration_film.dart';

/// Side-by-side check of the old celebration films and the Flutter films.
class UiV2CelebrationPreviewScreen extends StatefulWidget {
  const UiV2CelebrationPreviewScreen({super.key});

  @override
  State<UiV2CelebrationPreviewScreen> createState() =>
      _UiV2CelebrationPreviewScreenState();
}

class _UiV2CelebrationPreviewScreenState
    extends State<UiV2CelebrationPreviewScreen> {
  UiV2CelebrationLevel _level = UiV2CelebrationLevel.normal;
  int _turn = 0;
  int _replay = 0;
  int? _readyReplay;

  bool get _waitForWeb =>
      kIsWeb &&
      (_level == UiV2CelebrationLevel.perfect ||
          _level == UiV2CelebrationLevel.milestone);

  void _play(UiV2CelebrationLevel level) {
    setState(() {
      _level = level;
      _turn++;
      _replay++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final key = ValueKey('$_level-$_turn-$_replay');
    final replay = _replay;
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8EE),
      appBar: AppBar(
        title: const Text('Celebration: WebView vs Flutter'),
        actions: [
          TextButton(
            onPressed: () => setState(() => _replay++),
            child: const Text('เล่นใหม่'),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: _pane(
                    'WebView',
                    UiV2CelebrationFilm(
                      key: ValueKey('web-$key'),
                      level: _level,
                      castTurn: _turn,
                      onWebReady: !_waitForWeb
                          ? null
                          : () {
                              if (mounted &&
                                  replay == _replay &&
                                  _readyReplay != replay) {
                                setState(() => _readyReplay = replay);
                              }
                            },
                    ),
                  ),
                ),
                Expanded(
                  child: _pane(
                    'Flutter',
                    _waitForWeb && _readyReplay != replay
                        ? const SizedBox.expand()
                        : FlutterCelebrationFilm(
                            key: ValueKey('flutter-$key'),
                            level: _level,
                            castTurn: _turn,
                            playSound: false,
                          ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final level in UiV2CelebrationLevel.values)
                  ChoiceChip(
                    label: Text(level.name),
                    selected: _level == level,
                    onSelected: (_) => _play(level),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pane(String label, Widget child) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Expanded(
            child: ColoredBox(
              color: Colors.black,
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1080 / 1920,
                  child: ClipRect(child: child),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
