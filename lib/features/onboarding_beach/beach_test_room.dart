import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../chat_room/domain/chat_character_state.dart';
import '../chat_room/domain/mouth_shape.dart';
import '../chat_room/providers/chat_room_provider.dart';
import '../../domain/entities/entities.dart';
import 'beach_stage.dart';
import 'beach_widgets.dart';

/// Answers a first level can be told from.
const beachAnswersForLevel = 3;

/// What the learner has answered; a skipped question is not an answer.
int beachAnswers(ChatRoomState chat) => chat.conversationHistory
    .where((t) =>
        t.speaker == ChatSpeaker.user &&
        t.textEn.trim().isNotEmpty &&
        t.textEn.trim() != '[skip]')
    .length;

/// Teacher Bee above the level test's chat, on the same deck.
class BeachTeacher extends StatefulWidget {
  const BeachTeacher({
    super.key,
    required this.screen,
    this.characterState = ChatCharacterState.idle,
    this.mouth = MouthShape.closed,
    this.finished = false,
  });

  final Size screen;
  final ChatCharacterState characterState;
  final MouthShape mouth;
  final bool finished;

  @override
  State<BeachTeacher> createState() => _BeachTeacherState();
}

class _BeachTeacherState extends State<BeachTeacher> {
  final _stage = BeachStage.instance;
  double _mouth = 0;

  @override
  void initState() {
    super.initState();
    if (!_stage.onDeck) {
      _stage
        ..start()
        ..deck();
    }
    _stage.setChat(true);
    _pose();
  }

  @override
  void didUpdateWidget(BeachTeacher old) {
    super.didUpdateWidget(old);
    if (old.characterState != widget.characterState ||
        old.finished != widget.finished) {
      _pose();
    }
  }

  void _pose() => _stage.pose(widget.finished
      ? 'thumb'
      : switch (widget.characterState) {
          ChatCharacterState.speaking => 'talk',
          ChatCharacterState.preparingMic ||
          ChatCharacterState.listening =>
            'listen',
          _ => 'wait',
        });

  void _frame(double dt) {
    final open = switch (widget.mouth) {
      MouthShape.closed => 0.0,
      MouthShape.small => .35,
      MouthShape.open => .7,
      MouthShape.wide => 1.0,
    };
    _mouth += (open - _mouth) * (dt * 26).clamp(0, 1);
    _stage.mouth = _mouth < .04 ? 0 : _mouth;
  }

  @override
  Widget build(BuildContext context) =>
      BeachView(screen: widget.screen, slow: true, onFrame: _frame);
}

/// Asked at the ✕. True to leave the test.
Future<bool> confirmBeachLeave(BuildContext context, int answers) async {
  final (title, body, leave) = answers >= beachAnswersForLevel
      ? (
          'พอแค่นี้ก่อนไหมครับ?',
          'ผมสรุประดับจากข้อที่ตอบมาแล้วให้ได้เลย',
          'ดูผลเลย'
        )
      : (
          'ยังวัดระดับไม่เสร็จนะครับ',
          'ออกตอนนี้จะยังไม่รู้ระดับของคุณ',
          'เริ่มจากพื้นฐานแทน'
        );
  final out = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: 500),
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: BeachCard(children: [
          Text(title,
              textAlign: TextAlign.center,
              style: beachText(21, weight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(body,
              textAlign: TextAlign.center,
              style: beachText(15, color: const Color(0xFF5D5D5D))),
          const SizedBox(height: 18),
          BeachButton(
              label: 'วัดต่อ', onPressed: () => Navigator.pop(context, false)),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            child: Text(leave,
                style: beachText(15, color: const Color(0xFF5D5D5D))),
          ),
        ]),
      ),
    ),
  );
  return out ?? false;
}

/// The room could not open: try again, or the first word without a test.
class BeachTestError extends StatelessWidget {
  const BeachTestError({
    super.key,
    required this.onRetry,
    required this.onBasics,
  });

  final VoidCallback onRetry;
  final VoidCallback onBasics;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.bottomCenter,
        child: SafeArea(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: BeachCard(children: [
                Text('เปิดห้องวัดระดับไม่ได้ครับ',
                    textAlign: TextAlign.center,
                    style: beachText(20, weight: FontWeight.w600)),
                Text('เช็คอินเทอร์เน็ตแล้วลองอีกครั้งนะครับ',
                    textAlign: TextAlign.center,
                    style: AppTheme.thai(
                        fontSize: 15, color: const Color(0xFF5D5D5D))),
                const SizedBox(height: 16),
                BeachButton(label: 'ลองอีกครั้ง', onPressed: onRetry),
                const SizedBox(height: 8),
                BeachButton(
                    label: 'เริ่มจากพื้นฐานแทน',
                    white: true,
                    onPressed: onBasics),
              ]),
            ),
          ),
        ),
      );
}
