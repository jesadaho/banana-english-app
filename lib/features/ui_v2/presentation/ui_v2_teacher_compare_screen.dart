import 'package:flutter/material.dart';

import '../../chat_room/domain/chat_character_state.dart';
import '../../chat_room/domain/mouth_shape.dart';
import 'flutter_teacher/flutter_teacher_room.dart';
import 'ui_v2_teacher_room.dart';

/// Side-by-side check of the WebView classroom and the Flutter classroom.
class UiV2TeacherCompareScreen extends StatefulWidget {
  const UiV2TeacherCompareScreen({super.key});

  @override
  State<UiV2TeacherCompareScreen> createState() => _UiV2TeacherCompareScreenState();
}

class _UiV2TeacherCompareScreenState extends State<UiV2TeacherCompareScreen> {
  static const _moods = [
    'wave',
    'idle',
    'listen',
    'think',
    'ask',
    'yay',
    'combo',
    'thumb',
    'kind',
  ];

  String _mood = 'wave';
  double _mouth = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8EE),
      appBar: AppBar(title: const Text('Teacher B: WebView vs Flutter')),
      body: Column(
        children: [
          Expanded(
            child: Row(
              children: [
                Expanded(child: _pane('WebView', _webRoom())),
                Expanded(child: _pane('Flutter', FlutterTeacherRoom(mood: _mood, mouth: _mouth))),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final mood in _moods)
                  ChoiceChip(
                    label: Text(mood),
                    selected: _mood == mood,
                    onSelected: (_) => setState(() => _mood = mood),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              children: [
                const Text('ปาก'),
                Expanded(
                  child: Slider(
                    value: _mouth,
                    onChanged: (value) => setState(() => _mouth = value),
                  ),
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
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: ColoredBox(
                color: const Color(0xFFF7EBCF),
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 1084 / 680,
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _webRoom() {
    final speaking = _mouth > 0.05;
    return UiV2TeacherRoom(
      characterState: speaking
          ? ChatCharacterState.speaking
          : switch (_mood) {
              'listen' => ChatCharacterState.listening,
              'think' => ChatCharacterState.thinking,
              _ => ChatCharacterState.idle,
            },
      mouth: MouthShape.closed,
      previewMood: _mood,
      previewMouth: _mouth,
      expectsUserSpeech: _mood == 'ask',
      teacherTextEn: _mood == 'ask' ? 'How are you?' : 'Hello',
    );
  }
}
