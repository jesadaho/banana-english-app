import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import 'live_talk_game.dart';
import 'live_talk_game_controller.dart';
import 'live_talk_game_views.dart';

// ---------------------------------------------------------------------------
// Word Chain: the player whose turn it is, under the seats (like Who Am I?).
// Big "P…" letter, the previous word, live captions, the host's "นับให้".

class LiveTalkChainSpotlight extends StatelessWidget {
  const LiveTalkChainSpotlight({
    super.key,
    required this.ctl,
    required this.selfId,
    required this.english,
    required this.playerAvatar,
    required this.micOn,
  });

  final LiveTalkGameController ctl;
  final String? selfId;
  final bool english;
  final Widget playerAvatar;

  /// My room mic: answers are spoken, so a closed mic means no answer.
  final bool micOn;

  static const _card = Color(0xFF203858);
  static const _cardBorder = Color(0xFF5369B3);
  static const _chip = Color(0xFF2A4670);

  @override
  Widget build(BuildContext context) {
    final game = ctl.game!;
    final turn = game.turn;
    final chain = game.chain;
    if (turn == null || chain == null) return const SizedBox.shrink();
    final player = game.playerOf(turn.userId);
    final me = turn.userId == selfId;
    final inTurn = game.phase == LiveTalkGamePhase.turn;
    final hearts = chain.heartsOf(turn.userId);
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 12, 14, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        border: Border.all(
          color: me && inTurn ? GameColors.score : _cardBorder,
          width: me && inTurn ? 1.5 : 1,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 76,
            child: Column(
              children: [
                playerAvatar,
                const SizedBox(height: 5),
                Text(
                  me ? (english ? 'You' : 'คุณ') : (player?.name ?? ''),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.thai(fontSize: 12.5, fontWeight: FontWeight.w800, color: Colors.white),
                ),
                const SizedBox(height: 2),
                ChainHearts(left: hearts, max: chain.maxHearts, size: 13),
                Text('${player?.score ?? 0} pts',
                    style: AppTheme.latin(fontSize: 11, fontWeight: FontWeight.w800, color: GameColors.score)),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        inTurn
                            ? (me ? (english ? 'YOUR TURN' : 'ตาคุณ') : (english ? 'ANSWERING' : 'กำลังตอบ'))
                            : (english ? 'RESULT' : 'ผลตานี้'),
                        style: AppTheme.thai(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: me && inTurn ? GameColors.score : const Color(0xFFBBD9FF),
                        ),
                      ),
                    ),
                    _Chip(
                      english ? 'This round ${chain.seconds}s' : 'รอบนี้ ${chain.seconds} วิ',
                      color: _chip,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (inTurn && turn.pendingWord != null)
                  ..._pending(game, turn, me)
                else if (inTurn)
                  ..._turn(game, chain, me)
                else
                  ..._result(game, chain, turn),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- turn: previous word → big letter → what we hear ----------------------

  List<Widget> _turn(LiveTalkGame game, LiveTalkChainState chain, bool me) {
    final letter = chain.letter.toUpperCase();
    final prev = chain.prevWord;
    final prevName = chain.prevUserId == selfId
        ? (english ? 'You' : 'คุณ')
        : (game.playerOf(chain.prevUserId)?.name ?? '');
    final live = ctl.chainLive;
    final feed = game.feed.isEmpty ? null : game.feed.last;
    String? note;
    if (live == null && feed != null && feed.userId == game.turn?.userId) {
      note = switch (feed.note) {
        'used' => english ? '“${feed.text}” was already said' : '“${feed.text}” ใช้ไปแล้ว',
        'letter' => english ? 'Needs a word starting with $letter' : 'ต้องเป็นคำที่ขึ้นต้นด้วย $letter',
        _ => null,
      };
    }
    return [
      if (prev == null)
        Text(english ? 'First word — go!' : 'คำแรก เริ่มเลย!',
            style: AppTheme.thai(fontSize: 13, color: GameColors.subtitle))
      else if (chain.rerolledFrom != null)
        Text(
          english
              ? '“$prev” ends with ${chain.rerolledFrom!.toUpperCase()} · new letter'
              : '“$prev” ลงท้าย ${chain.rerolledFrom!.toUpperCase()} ยากไป · สุ่มตัวใหม่',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.thai(fontSize: 13, color: GameColors.subtitle),
        )
      else
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: '$prevName ${english ? 'said' : 'ตอบ'} '),
              TextSpan(
                text: prev.substring(0, prev.length - 1),
                style: AppTheme.latin(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white),
              ),
              TextSpan(
                text: prev.substring(prev.length - 1),
                style: AppTheme.latin(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: GameColors.score,
                ).copyWith(
                  decoration: TextDecoration.underline,
                  decorationColor: GameColors.score,
                ),
              ),
            ],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.thai(fontSize: 13, color: GameColors.subtitle),
        ),
      const SizedBox(height: 2),
      Text(
        '$letter…',
        style: AppTheme.latin(fontSize: 64, height: 1.05, fontWeight: FontWeight.w900, color: GameColors.score),
      ),
      const SizedBox(height: 4),
      if (live != null)
        Text(
          '${english ? 'Heard' : 'ได้ยิน'}: $live',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.latin(fontSize: 13, fontStyle: FontStyle.italic, color: GameColors.ink),
        )
      else if (note != null)
        Text(note, style: AppTheme.thai(fontSize: 12.5, fontWeight: FontWeight.w700, color: GameColors.red))
      else if (me && !micOn && !chain.typing)
        _Chip(
          english ? 'Your mic is off · turn it on to answer' : 'ไมค์ปิดอยู่ · เปิดไมค์เพื่อตอบ',
          color: const Color(0xFF4A2A2A),
          fg: GameColors.red,
        )
      else
        Text(
          me
              ? (english ? 'Say an English word' : 'พูดคำภาษาอังกฤษได้เลย · ห้ามซ้ำ')
              : (english ? 'No repeats' : 'ห้ามซ้ำคำเดิม'),
          style: AppTheme.thai(fontSize: 12, color: GameColors.subtitle),
        ),
      if (me && chain.typing) ...[
        const SizedBox(height: 8),
        _ChainTypeField(
          key: ValueKey('${game.id}:${game.turnNumber}'),
          ctl: ctl,
          letter: letter,
          english: english,
        ),
      ],
    ];
  }

  // --- unknown word: clock stopped, host may count it -----------------------

  List<Widget> _pending(LiveTalkGame game, LiveTalkGameTurn turn, bool me) {
    // The host decides; when the host is the one playing, the others do.
    final hostPlaying = turn.userId == game.hostUserId;
    final canCount = !me && (hostPlaying ? game.isPlaying(selfId) : selfId == game.hostUserId);
    final left = ctl.chainOverrideSecondsLeft;
    return [
      Text(english ? 'Heard' : 'ระบบได้ยินว่า', style: AppTheme.thai(fontSize: 12.5, color: GameColors.subtitle)),
      Text(
        turn.pendingWord!,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTheme.latin(fontSize: 28, fontWeight: FontWeight.w900, color: Colors.white),
      ),
      Text(
        english ? 'Not in the word list · clock stopped' : 'ไม่พบในคลังคำ · เวลาหยุด',
        style: AppTheme.thai(fontSize: 12, fontWeight: FontWeight.w700, color: GameColors.red),
      ),
      const SizedBox(height: 8),
      if (canCount)
        _CountItButton(
          key: ValueKey('${game.id}:${game.turnNumber}:${turn.pendingWord}'),
          ctl: ctl,
          seconds: left,
          english: english,
        )
      else
        Text(
          english ? 'Waiting for the host… $left' : 'รอโฮสต์ตัดสิน… $left',
          style: AppTheme.thai(fontSize: 12.5, fontWeight: FontWeight.w700, color: const Color(0xFFBBD9FF)),
        ),
    ];
  }

  // --- reveal: the word / time up, then next player or a new round ----------

  List<Widget> _result(LiveTalkGame game, LiveTalkChainState chain, LiveTalkGameTurn turn) {
    final correct = turn.result == 'correct';
    final out = chain.isOut(turn.userId);
    final next = game.nextUserId;
    final nextName = next == null
        ? ''
        : next == selfId
            ? (english ? 'You' : 'คุณ')
            : (game.playerOf(next)?.name ?? '');
    return [
      if (correct)
        Text.rich(
          TextSpan(children: [
            TextSpan(text: turn.word ?? ''),
            TextSpan(
              text: '  +${turn.points ?? 10}',
              style: AppTheme.latin(fontSize: 16, fontWeight: FontWeight.w900, color: GameColors.score),
            ),
          ]),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.latin(fontSize: 26, fontWeight: FontWeight.w900, color: GameColors.green),
        )
      else if (turn.result == 'timeup')
        Text(
          out
              ? (english ? "Time's up! Out" : 'หมดเวลา! ตกรอบ')
              : (english ? "Time's up! −1 heart" : 'หมดเวลา! เสียหัวใจ 1 ดวง'),
          style: AppTheme.thai(fontSize: 18, fontWeight: FontWeight.w900, color: GameColors.red),
        )
      else
        Text(english ? 'Turn skipped' : 'ข้ามตา', style: AppTheme.thai(fontSize: 16, fontWeight: FontWeight.w800, color: GameColors.subtitle)),
      const SizedBox(height: 8),
      if (chain.nextSeconds != null)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: GameColors.whoStrip,
            border: Border.all(color: GameColors.score, width: 1.5),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ROUND ${chain.round + 1}',
                        style: AppTheme.latin(fontSize: 10, fontWeight: FontWeight.w900, color: GameColors.whoAccent, letterSpacing: 1)),
                    Text(english ? 'Faster!' : 'เร็วขึ้นอีก!',
                        style: AppTheme.thai(fontSize: 15, fontWeight: FontWeight.w900, color: Colors.white)),
                  ],
                ),
              ),
              Text('${chain.nextSeconds}',
                  style: AppTheme.latin(fontSize: 30, fontWeight: FontWeight.w900, color: GameColors.score)),
              const SizedBox(width: 4),
              Text(english ? 's / turn' : 'วิ/ตา',
                  style: AppTheme.thai(fontSize: 12, fontWeight: FontWeight.w700, color: GameColors.score)),
            ],
          ),
        )
      else
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: GameColors.whoStrip,
            border: Border.all(color: GameColors.whoBorder),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  nextName.isEmpty ? (english ? 'Results next' : 'สรุปคะแนน') : '${english ? 'Next' : 'คนต่อไป'} · $nextName',
                  style: AppTheme.thai(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.white),
                ),
              ),
              Text('${ctl.phaseSecondsLeft}',
                  style: AppTheme.latin(fontSize: 20, fontWeight: FontWeight.w900, color: GameColors.whoAccent)),
            ],
          ),
        ),
    ];
  }
}

/// ♥♥ / ♥♡ for Word Chain (seats and spotlight).
class ChainHearts extends StatelessWidget {
  const ChainHearts({super.key, required this.left, required this.max, this.size = 12});

  final int left;
  final int max;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$left of $max hearts',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < max; i++)
            Icon(
              i < left ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              size: size,
              color: i < left ? GameColors.heart : GameColors.muted,
            ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.label, {required this.color, this.fg});

  final String label;
  final Color color;
  final Color? fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(99)),
      child: Text(label, style: AppTheme.thai(fontSize: 11, fontWeight: FontWeight.w800, color: fg ?? GameColors.ink)),
    );
  }
}

/// Host: "นับให้ (3)" — counts the word the list did not know.
class _CountItButton extends StatefulWidget {
  const _CountItButton({super.key, required this.ctl, required this.seconds, required this.english});

  final LiveTalkGameController ctl;
  final int seconds;
  final bool english;

  @override
  State<_CountItButton> createState() => _CountItButtonState();
}

class _CountItButtonState extends State<_CountItButton> {
  bool _sending = false;

  @override
  Widget build(BuildContext context) {
    final en = widget.english;
    return FilledButton(
      onPressed: _sending
          ? null
          : () async {
              setState(() => _sending = true);
              await widget.ctl.confirmCorrect();
              if (mounted) setState(() => _sending = false);
            },
      style: FilledButton.styleFrom(
        backgroundColor: GameColors.whoAccent,
        foregroundColor: GameColors.bg,
        minimumSize: const Size.fromHeight(44),
      ),
      child: Text(
        '${en ? 'Count it' : 'นับให้'} (${widget.seconds})',
        style: AppTheme.thai(fontSize: 15, fontWeight: FontWeight.w900, color: GameColors.bg),
      ),
    );
  }
}

/// Word Chain: type the answer instead of saying it (host's option).
class _ChainTypeField extends StatefulWidget {
  const _ChainTypeField({super.key, required this.ctl, required this.letter, required this.english});

  final LiveTalkGameController ctl;
  final String letter;
  final bool english;

  @override
  State<_ChainTypeField> createState() => _ChainTypeFieldState();
}

class _ChainTypeFieldState extends State<_ChainTypeField> {
  final _text = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final word = _text.text.trim();
    if (word.isEmpty || _sending) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    final error = await widget.ctl.chainType(word);
    if (!mounted) return;
    final en = widget.english;
    setState(() {
      _sending = false;
      if (error == null) {
        _text.clear();
      } else {
        _error = switch (error) {
          'too_long' => en ? 'One word only' : 'พิมพ์คำเดียวพอ',
          'typing_off' => en ? 'Typing is off this game' : 'เกมนี้ต้องพูดตอบ',
          _ => en ? 'Could not send' : 'ส่งไม่สำเร็จ',
        };
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final en = widget.english;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _text,
                maxLength: 24,
                textInputAction: TextInputAction.send,
                autocorrect: false,
                enableSuggestions: false,
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r"[a-zA-Z '-]"))],
                onSubmitted: (_) => _send(),
                style: AppTheme.latin(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
                decoration: InputDecoration(
                  isDense: true,
                  counterText: '',
                  hintText: en ? 'Or type: ${widget.letter}…' : 'หรือพิมพ์: ${widget.letter}…',
                  hintStyle: AppTheme.thai(fontSize: 13, color: GameColors.muted),
                  filled: true,
                  fillColor: const Color(0xFF16263D),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF5369B3)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF5369B3)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: GameColors.score, width: 1.5),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            SizedBox(
              width: 44,
              height: 44,
              child: IconButton.filled(
                tooltip: en ? 'Send' : 'ส่ง',
                onPressed: _sending ? null : _send,
                style: IconButton.styleFrom(
                  backgroundColor: GameColors.score,
                  foregroundColor: GameColors.bg,
                ),
                icon: const Icon(Icons.send_rounded, size: 20),
              ),
            ),
          ],
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(_error!, style: AppTheme.thai(fontSize: 11.5, color: GameColors.red)),
          ),
      ],
    );
  }
}
