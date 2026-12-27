import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/entities/entities.dart';
import '../chat_room/domain/chat_character_state.dart';
import '../chat_room/presentation/widgets/emoji_choice_scaffold.dart';
import '../chat_room/presentation/widgets/guided_speaking_scaffold.dart';
import '../chat_room/presentation/widgets/savior_buttons.dart';
import '../chat_room/providers/chat_room_provider.dart';
import 'film_chat.dart';
import '../../core/widgets/mic_side_button.dart';
import 'film_chat_hint.dart';

const _sheet = Color(0xFFFFFBF5);
const _ink = Color(0xFF3A241B);
const _muted = Color(0xFF6E5645);
const _yellow = Color(0xFFFFC62B);

/// Turns [FilmChatRoom] into the level test's: how far it is, a way out, and
/// no help with the answers.
class FilmChatTest {
  const FilmChatTest({required this.progress, this.onSkip})
      : skippable = true,
        leaveLabel = 'ออกจากการวัดระดับ';

  /// The first words before the lessons: nothing to skip.
  const FilmChatTest.hello({required this.progress})
      : skippable = false,
        onSkip = null,
        leaveLabel = 'ออกจากการคุย';

  final bool skippable;
  final String leaveLabel;

  /// 0 to 1.
  final double progress;

  /// Null when this question cannot be skipped.
  final VoidCallback? onSkip;
}

/// The chat over a film's picture: goal bar, the whole conversation as a log,
/// and the microphone. Only the film conversations use it; every other chat
/// keeps its own room. All of the chat's logic stays in [ChatRoomNotifier].
class FilmChatRoom extends StatelessWidget {
  const FilmChatRoom({
    super.key,
    required this.chat,
    required this.goals,
    required this.cueTh,
    required this.closingLabel,
    required this.onLeave,
    required this.onReplay,
    required this.onHints,
    required this.onSubtitles,
    required this.onMicStart,
    required this.onMicEnd,
    required this.onContinue,
    required this.onClose,
    required this.onSelectChoice,
    this.hint,
    this.onGoals,
    this.test,
  });

  final ChatRoomState chat;

  /// One per goal, true once it is met.
  final List<bool> goals;

  /// What to say next, in Thai.
  final String? cueTh;
  final String closingLabel;
  final VoidCallback onLeave;
  final VoidCallback onReplay;
  final VoidCallback onHints;
  final VoidCallback onSubtitles;
  final VoidCallback onMicStart;
  final VoidCallback onMicEnd;
  final VoidCallback onContinue;
  final VoidCallback onClose;
  final ValueChanged<int> onSelectChoice;
  final FilmChatHint? hint;
  final VoidCallback? onGoals;
  final FilmChatTest? test;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          top: media.viewPadding.top,
          left: 0,
          right: 0,
          height: FilmChat.headerHeight,
          child: FilmChatFade(child: _header()),
        ),
        Positioned(
          top: FilmChat.sheetTop(media),
          left: 0,
          right: 0,
          bottom: 0,
          child: FilmChatRise(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                color: _sheet,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x26463019),
                    blurRadius: 24,
                    offset: Offset(0, -6),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Column(
                      children: [
                        Expanded(
                          child: _Log(
                            chat: chat,
                            cueTh: cueTh,
                            hint: hint,
                            onReplay: onReplay,
                            onSelectChoice: onSelectChoice,
                          ),
                        ),
                        _controls(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _header() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            _RoundButton(
              icon: test == null
                  ? Icons.chevron_left_rounded
                  : Icons.close_rounded,
              size: test == null ? 28 : 22,
              label: test?.leaveLabel ?? 'ออกจากบทสนทนา',
              onTap: chat.isEndingSession ? null : onLeave,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: switch (test) {
                final test? => _ProgressBar(value: test.progress),
                _ => _GoalBar(goals: goals),
              },
            ),
            if (onGoals != null) ...[
              const SizedBox(width: 10),
              _RoundButton(
                icon: Icons.info_outline_rounded,
                label: 'ดูภารกิจ',
                size: 20,
                onTap: onGoals,
              ),
            ],
          ],
        ),
      );

  Widget _controls() {
    final state = chat.characterState;
    final busy = state == ChatCharacterState.thinking;
    final closing = chat.isClosingTurn;
    if (closing || !chat.expectsUserSpeech) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
        child: _WideButton(
          label: closing ? closingLabel : 'แตะเพื่อไปต่อ',
          onTap: chat.isEndingSession || (!closing && busy)
              ? null
              : closing
                  ? onClose
                  : onContinue,
        ),
      );
    }
    final listening = state == ChatCharacterState.listening ||
        state == ChatCharacterState.preparingMic;
    final tip = chat.micNotice ??
        (listening
            ? 'ปล่อยเมื่อพูดจบ'
            : busy
                ? ''
                : 'กดค้างไว้เพื่อพูด');
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: test != null
                    ? const SizedBox.shrink()
                    : MicSideButton(
                        icon: Icons.lightbulb_outline_rounded,
                        label: hint != null && !hint!.full ? 'ดูเฉลย' : 'คำใบ้',
                        hidden: listening,
                        onTap: busy ||
                                chat.isEndingSession ||
                                (hint?.full ?? false)
                            ? null
                            : onHints,
                      ),
              ),
              AnimatedOpacity(
                duration: const Duration(milliseconds: 180),
                opacity: busy ? .4 : 1,
                child: MicButton(
                  state: state,
                  onLongPressStart: chat.isEndingSession ? () {} : onMicStart,
                  onLongPressEnd: chat.isEndingSession ? () {} : onMicEnd,
                  size: 76,
                  color: _yellow,
                  iconColor: _ink,
                  inkBorder: true,
                ),
              ),
              Expanded(
                child: switch (test) {
                  FilmChatTest(skippable: false) => const SizedBox.shrink(),
                  final test? => MicSideButton(
                      icon: Icons.skip_next_rounded,
                      label: 'ข้ามข้อนี้',
                      hidden: listening,
                      onTap:
                          busy || chat.isEndingSession ? null : test.onSkip,
                    ),
                  _ => MicSideButton(
                      icon: chat.showTranslation
                          ? Icons.subtitles_rounded
                          : Icons.subtitles_off_outlined,
                      label: chat.showTranslation ? 'ซ่อนคำแปล' : 'ดูคำแปล',
                      hidden: listening,
                      onTap: onSubtitles,
                    ),
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            tip,
            textAlign: TextAlign.center,
            style: AppTheme.thai(fontSize: 13, color: _muted),
          ),
        ],
      ),
    );
  }
}

class _Log extends StatefulWidget {
  const _Log({
    required this.chat,
    required this.cueTh,
    required this.hint,
    required this.onReplay,
    required this.onSelectChoice,
  });

  final ChatRoomState chat;
  final String? cueTh;
  final FilmChatHint? hint;
  final VoidCallback onReplay;
  final ValueChanged<int> onSelectChoice;

  @override
  State<_Log> createState() => _LogState();
}

class _LogState extends State<_Log> {
  final _scroll = ScrollController();

  /// How long the log was when the learner's last words came in. They are
  /// shown here until the log has them.
  int? _saidAt;

  @override
  void didUpdateWidget(_Log old) {
    super.didUpdateWidget(old);
    final now = widget.chat, was = old.chat;
    if (now.lastTranscript == null) {
      _saidAt = null;
    } else if (now.lastTranscript != was.lastTranscript) {
      _saidAt = was.conversationHistory.length;
    }
    final moved = now.characterState != was.characterState ||
        now.conversationHistory.length != was.conversationHistory.length ||
        widget.hint != old.hint;
    if (moved && _scroll.hasClients && _scroll.offset > 0) {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chat = widget.chat;
    final state = chat.characterState;
    final history = chat.conversationHistory;
    final last = history.lastIndexWhere((t) => t.speaker == ChatSpeaker.ai);
    final said = chat.lastTranscript?.trim() ?? '';
    final pending = said.isNotEmpty && _saidAt == history.length;
    final listening = state == ChatCharacterState.listening ||
        state == ChatCharacterState.preparingMic;
    final thinking = state == ChatCharacterState.thinking;
    final speaking = state == ChatCharacterState.speaking;
    // The words are here; their voice is still loading.
    final preparing = state == ChatCharacterState.preparingSpeech;
    final myTurn = chat.expectsUserSpeech &&
        !chat.isClosingTurn &&
        !chat.simulationSessionComplete &&
        !listening &&
        !thinking &&
        !speaking &&
        !preparing;
    final hint = chat.expectsUserSpeech && !thinking ? widget.hint : null;

    return Stack(
      children: [
        LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            controller: _scroll,
            reverse: true,
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (box.maxHeight - 28).clamp(0.0, double.infinity),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, turn) in history.indexed)
                    if (turn.speaker == ChatSpeaker.ai)
                      _TheirLine(
                        turn: turn,
                        current: i == last,
                        speaking: i == last && speaking,
                        showThai: chat.showTranslation,
                        onReplay: i == last && !listening && !thinking
                            ? widget.onReplay
                            : null,
                      )
                    else
                      _MyLine.said(
                        turn.textEn.trim() == '[skip]'
                            ? 'ข้ามข้อนี้'
                            : turn.originalTextEn ?? turn.textEn,
                      ),
                  if (pending) _MyLine.said(said),
                  if (!pending && chat.guidedSpeaking != null)
                    GuidedSpeakingScaffold(
                      prompt: chat.guidedSpeaking!,
                      selectedIndex: chat.selectedEmojiChoiceIndex,
                      onSelect: widget.onSelectChoice,
                    )
                  else if (!pending && chat.emojiChoice != null)
                    EmojiChoiceScaffold(
                      prompt: chat.emojiChoice!,
                      selectedIndex: chat.selectedEmojiChoiceIndex,
                      onSelect: widget.onSelectChoice,
                    ),
                  // Stays while they speak: that is when they need it.
                  if (hint != null)
                    hint.full
                        ? _MyLine(
                            text: hint.sentence,
                            note: hint.sentence.contains(hintBlank)
                                ? 'เติมคำของคุณ แล้วพูดได้เลย'
                                : 'พูดตามนี้ได้เลย',
                            color: const Color(0xFFFFF0BF),
                            ink: _ink,
                          )
                        : _HintWords(hint: hint, cueTh: widget.cueTh),
                  if (listening)
                    const _MyLine(
                      text: 'กำลังฟังคุณพูด...',
                      color: Color(0xFFFFE7E3),
                      ink: Color(0xFF8E2F24),
                      dots: true,
                    )
                  else if (thinking && !pending)
                    const _MyLine(
                      text: 'กำลังแปลงเสียง...',
                      color: Color(0xFFE3EDFB),
                      ink: Color(0xFF234A8C),
                      dots: true,
                    )
                  else if (thinking || preparing)
                    const _Waiting()
                  else if (myTurn && hint == null && widget.cueTh != null)
                    _MyLine(
                      text: widget.cueTh!,
                      color: const Color(0xFFF4EBDD),
                      ink: _muted,
                    ),
                ],
              ),
            ),
          ),
        ),
        // Older lines fade out under the sheet's round top.
        const Positioned(
          top: 0,
          left: 28,
          right: 28,
          height: 18,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [_sheet, Color(0x00FFFBF5)],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TheirLine extends StatelessWidget {
  const _TheirLine({
    required this.turn,
    required this.current,
    required this.speaking,
    required this.showThai,
    required this.onReplay,
  });

  final ChatTurn turn;
  final bool current;
  final bool speaking;
  final bool showThai;
  final VoidCallback? onReplay;

  @override
  Widget build(BuildContext context) {
    final th = turn.textTh?.trim() ?? '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Flexible(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                  bottom: Radius.circular(20),
                ).copyWith(bottomLeft: const Radius.circular(6)),
                border: Border.all(
                  width: 1.5,
                  color: speaking
                      ? const Color(0xFF7FA6E0)
                      : const Color(0xFFEFE3D0),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (turn.hideNpcTranscript)
                    // A question to listen to: its words would give it away.
                    Text(
                      '🎧 ฟังแล้วตอบ',
                      style: AppTheme.thai(
                        fontSize: current ? 19 : 16,
                        fontWeight: FontWeight.w600,
                        color: _ink,
                        height: 1.3,
                      ),
                    )
                  else
                    Text(
                      turn.textEn,
                      style: AppTheme.content(
                        text: turn.textEn,
                        fontSize: current ? 19 : 16,
                        fontWeight: FontWeight.w600,
                        color: _ink,
                        height: 1.3,
                      ),
                    ),
                  if (showThai && th.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      th,
                      style: AppTheme.thai(
                        fontSize: 14,
                        color: const Color(0xFF7A6353),
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (current)
            IconButton(
              onPressed: onReplay,
              tooltip: 'ฟังอีกครั้ง',
              icon: const Icon(Icons.volume_up_rounded, size: 22),
              color: const Color(0xFF7A6353),
              disabledColor: const Color(0x667A6353),
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            )
          else
            const SizedBox(width: 44),
        ],
      ),
    );
  }
}

class _MyLine extends StatelessWidget {
  const _MyLine({
    required this.text,
    required this.color,
    required this.ink,
    this.note,
    this.dots = false,
  });

  const _MyLine.said(this.text)
      : color = const Color(0xFFE3EDFB),
        ink = const Color(0xFF234A8C),
        note = null,
        dots = false;

  final String text;
  final String? note;

  /// Something is going on: the same moving dots as in Teacher B's chat.
  final bool dots;
  final Color color;
  final Color ink;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 48, bottom: 10),
        child: Align(
          alignment: Alignment.centerRight,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(20)
                  .copyWith(bottomRight: const Radius.circular(6)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text,
                  style: AppTheme.content(
                    text: text,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: ink,
                    height: 1.35,
                  ),
                ),
                if (note != null)
                  Text(note!,
                      style: AppTheme.thai(fontSize: 12.5, color: _muted)),
                if (dots) ...[
                  const SizedBox(height: 6),
                  _Dots(color: ink),
                ],
              ],
            ),
          ),
        ),
      );
}

/// The answer's words out of order.
class _HintWords extends StatelessWidget {
  const _HintWords({required this.hint, required this.cueTh});

  final FilmChatHint hint;
  final String? cueTh;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Align(
          alignment: Alignment.centerRight,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF0BF),
              borderRadius: BorderRadius.circular(20)
                  .copyWith(bottomRight: const Radius.circular(6)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  cueTh ?? 'เรียงคำแล้วลองพูดดู',
                  style: AppTheme.thai(
                      fontSize: 14, fontWeight: FontWeight.w600, color: _muted),
                ),
                for (final row in scrambleWords(hint.sentence)) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 5,
                    runSpacing: 5,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    alignment: WrapAlignment.end,
                    children: [for (final word in row) _word(word)],
                  ),
                ],
              ],
            ),
          ),
        ),
      );

  Widget _word(String word) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          color: word == hintBlank ? null : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE8CF85), width: 1.2),
        ),
        child: Text(
          word == hintBlank ? 'คำของคุณ' : word,
          style: word == hintBlank
              ? AppTheme.thai(fontSize: 14, color: _muted)
              : AppTheme.latin(
                  fontSize: 16, fontWeight: FontWeight.w600, color: _ink),
        ),
      );
}

/// Dots on the character's side until their voice starts.
class _Waiting extends StatelessWidget {
  const _Waiting();

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(width: 1.5, color: const Color(0xFFEFE3D0)),
          ),
          child: const _Dots(color: _muted),
        ),
      );
}

class _Dots extends StatefulWidget {
  const _Dots({required this.color});

  final Color color;

  @override
  State<_Dots> createState() => _DotsState();
}

class _DotsState extends State<_Dots> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100))
    ..repeat();

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _time,
        builder: (_, __) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++)
              Container(
                width: 8,
                height: 8,
                margin: EdgeInsets.only(left: i == 0 ? 0 : 6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color.withValues(
                    alpha: (_time.value * 3).floor() == i ? .9 : .3,
                  ),
                ),
              ),
          ],
        ),
      );
}

class _GoalBar extends StatelessWidget {
  const _GoalBar({required this.goals});

  final List<bool> goals;

  @override
  Widget build(BuildContext context) {
    if (goals.isEmpty) return const SizedBox.shrink();
    return Semantics(
      label: '${goals.where((g) => g).length} / ${goals.length}',
      child: Container(
        height: 24,
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
        decoration: const ShapeDecoration(
          color: Color(0xEBFFFDF6),
          shape: StadiumBorder(),
        ),
        child: Row(
          children: [
            for (final (i, met) in goals.indexed) ...[
              if (i > 0) const SizedBox(width: 3),
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  decoration: BoxDecoration(
                    color:
                        met ? const Color(0xFF2F9E63) : const Color(0xFFE3D8C8),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(end: value.clamp(.04, 1)),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
        builder: (_, v, __) => ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: v,
            minHeight: 11,
            borderRadius: BorderRadius.circular(99),
            backgroundColor: const Color(0xC9FFFFFF),
            color: const Color(0xFFFFDA3D),
            semanticsLabel: 'ความคืบหน้า',
          ),
        ),
      );
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.size = 28,
  });

  final IconData icon;
  final String label;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => IconButton(
        onPressed: onTap,
        tooltip: label,
        icon: Icon(icon, size: size),
        style: IconButton.styleFrom(
          backgroundColor: const Color(0xEBFFFDF6),
          disabledBackgroundColor: const Color(0xEBFFFDF6),
          foregroundColor: _ink,
          fixedSize: const Size(44, 44),
          padding: EdgeInsets.zero,
        ),
      );
}

class _WideButton extends StatelessWidget {
  const _WideButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(color: Color(0xFFD99A0B), offset: Offset(0, 4)),
          ],
        ),
        child: FilledButton(
          onPressed: onTap,
          style: FilledButton.styleFrom(
            backgroundColor: _yellow,
            disabledBackgroundColor: const Color(0xFFFFE08A),
            foregroundColor: _ink,
            disabledForegroundColor: _muted,
            minimumSize: const Size.fromHeight(56),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          ),
          child: Text(label,
              style: AppTheme.thai(
                  fontSize: 18, fontWeight: FontWeight.w700, color: _ink)),
        ),
      );
}

/// Asked before leaving halfway: true to leave without finishing.
Future<bool> confirmFilmChatLeave(BuildContext context) async {
  final end = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: _sheet,
    // No wider than the phone-shaped column of an iPad.
    constraints:
        BoxConstraints(maxWidth: MediaQuery.sizeOf(context).height * 9 / 16),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 26, 22, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'ออกกลางคันเลยไหม?',
              textAlign: TextAlign.center,
              style: AppTheme.thai(
                  fontSize: 20, fontWeight: FontWeight.w700, color: _ink),
            ),
            const SizedBox(height: 6),
            Text(
              'ยังคุยไม่จบ ถ้าออกตอนนี้จะยังไม่ผ่าน\nครั้งหน้าต้องเริ่มใหม่ตั้งแต่ต้น',
              textAlign: TextAlign.center,
              style: AppTheme.thai(fontSize: 15, color: _muted, height: 1.45),
            ),
            const SizedBox(height: 18),
            _WideButton(
              label: 'คุยต่อ',
              onTap: () => Navigator.pop(context, false),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                foregroundColor: _muted,
              ),
              child: Text(
                'ออก',
                style: AppTheme.thai(
                    fontSize: 16, fontWeight: FontWeight.w600, color: _muted),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  return end ?? false;
}
