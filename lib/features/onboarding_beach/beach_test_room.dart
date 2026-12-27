import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../chat_room/domain/chat_character_state.dart';
import '../chat_room/domain/intro_script.dart';
import '../chat_room/domain/mouth_shape.dart';
import '../chat_room/providers/chat_room_provider.dart';
import '../../domain/entities/entities.dart';
import '../ui_v2/domain/ui_v2_teacher_pose.dart';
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

/// Teacher Bee above the level test's chat, on the same beach.
class BeachTeacher extends StatefulWidget {
  const BeachTeacher({
    super.key,
    required this.screen,
    this.characterState = ChatCharacterState.idle,
    this.mouth = MouthShape.closed,
    this.finished = false,
    this.scores,
    this.opening = false,
    this.aside = false,
  });

  /// A question's picture is up beside him.
  final bool aside;

  /// The test's scores so far, one place for each question.
  final List<int?>? scores;

  /// Nothing has been answered yet.
  final bool opening;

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
    if (!_stage.chat || _stage.onDeck) _stage.chatScene();
    if (widget.aside) _stage.aside(true);
    _pose();
  }

  /// How he meets an answer, as in the lessons.
  UiV2AnswerReaction? _pending;
  String? _mood;
  String? _lastCheer;
  int _streak = 0;
  bool _reacted = false;
  Timer? _moodTimer;

  @override
  void dispose() {
    _moodTimer?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(BeachTeacher old) {
    super.didUpdateWidget(old);
    if (old.aside != widget.aside) _stage.aside(widget.aside);
    final scores = widget.scores ?? const <int?>[];
    final before = old.scores ?? const <int?>[];
    for (var i = 0; i < scores.length; i++) {
      final score = scores[i];
      if (score == null ||
          score < 0 ||
          (i < before.length && before[i] != null)) {
        continue;
      }
      final met = uiV2ReactionForTier(
        const ['incorrect', 'close', 'correct'][score.clamp(0, 2)],
        _streak,
        lastCheer: _lastCheer,
      );
      _streak = met.correctStreak;
      if (met.mood == 'yay' || met.mood == 'thumb') _lastCheer = met.mood;
      _pending = met;
    }
    final was = _mood;
    _react();
    if (was != _mood ||
        old.characterState != widget.characterState ||
        old.finished != widget.finished) {
      _pose();
    }
  }

  bool get _busy => switch (widget.characterState) {
        ChatCharacterState.preparingMic ||
        ChatCharacterState.listening ||
        ChatCharacterState.thinking =>
          true,
        _ => false,
      };

  void _react() {
    if (_busy) {
      _moodTimer?.cancel();
      _mood = null;
      _reacted = false;
      return;
    }
    final met = _pending;
    if (met == null) return;
    _pending = null;
    _reacted = true;
    _mood = met.mood;
    _moodTimer?.cancel();
    _moodTimer =
        Timer(Duration(milliseconds: met.mood == 'combo' ? 2600 : 2200), () {
      _mood = null;
      if (mounted) _pose();
    });
    if (met.mood == 'yay') _stage.hop(1, 46);
    if (met.mood == 'combo') _stage.hop(2, 60);
  }

  String? _shown;

  void _pose() {
    final next = widget.finished
        ? 'thumb'
        : switch (widget.characterState) {
            ChatCharacterState.preparingMic ||
            ChatCharacterState.listening =>
              'listen',
            ChatCharacterState.thinking => 'think',
            _ when _mood != null => _mood!,
            ChatCharacterState.speaking => 'talk',
            // Still thinking until he speaks.
            ChatCharacterState.preparingSpeech
                when !_reacted && !widget.opening =>
              'think',
            _ => 'wait',
          };
    if (next == _shown) return;
    _shown = next;
    next == 'combo' ? _stage.combo(_streak) : _stage.pose(next);
  }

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

/// The hello talk as the room shows it: the long opening comes phrase by
/// phrase with his voice, and the last line has a way on instead of a mic.
class BeachHelloWords extends StatefulWidget {
  const BeachHelloWords({super.key, required this.chat, required this.builder});

  final ChatRoomState chat;
  final Widget Function(BuildContext context, ChatRoomState chat) builder;

  @override
  State<BeachHelloWords> createState() => _BeachHelloWordsState();
}

class _BeachHelloWordsState extends State<BeachHelloWords> {
  static const _phrases = IntroScript.turn1OpeningCaptions;

  int _shown = 1;
  final _timers = <Timer>[];

  @override
  void initState() {
    super.initState();
    _follow();
  }

  @override
  void didUpdateWidget(BeachHelloWords old) {
    super.didUpdateWidget(old);
    if (old.chat.characterState != widget.chat.characterState) _follow();
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  void _stop() {
    for (final timer in _timers) {
      timer.cancel();
    }
    _timers.clear();
  }

  void _follow() {
    if (_shown == _phrases.length) return;
    switch (widget.chat.characterState) {
      case ChatCharacterState.speaking:
        _stop();
        for (var i = 1; i < _phrases.length; i++) {
          _timers.add(Timer(Duration(milliseconds: _phrases[i].startMs), () {
            if (mounted) setState(() => _shown = i + 1);
          }));
        }
      case ChatCharacterState.preparingSpeech:
        _stop();
      case ChatCharacterState.idle:
        // Said to the end, unless the voice only starts over.
        if (_timers.isEmpty) return;
        _stop();
        _timers.add(Timer(const Duration(milliseconds: 1500), () {
          if (mounted) setState(() => _shown = _phrases.length);
        }));
      default:
        // Cut short: it is all there to read.
        _stop();
        _shown = _phrases.length;
    }
  }

  ChatTurn _their(ChatTurn turn) => ChatTurn(
        speaker: turn.speaker,
        // His words are Thai already.
        textEn: turn.textEn == IntroScript.turn1Opening.textEn
            ? _phrases.take(_shown).map((p) => p.text).join('\n')
            : turn.textEn,
      );

  @override
  Widget build(BuildContext context) {
    final chat = widget.chat;
    final now = chat.currentTurn;
    final said = chat.conversationHistory;
    final history = [
      ...said,
      // A line that came because nobody answered is not in the log.
      if (now != null && !said.any((t) => t.textEn == now.textEn)) now,
    ];
    return widget.builder(
      context,
      chat.copyWith(
        conversationHistory: [
          for (final turn in history)
            turn.speaker == ChatSpeaker.ai ? _their(turn) : turn,
        ],
        isClosingTurn: chat.introUserTurnCount >= 2 &&
            history.lastOrNull?.speaker == ChatSpeaker.ai,
      ),
    );
  }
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
