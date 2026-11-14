import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/catalog_avatar.dart';
import '../../../domain/entities/entities.dart' show SubscriptionTier;
import '../domain/live_talk_room.dart';
import '../live_talk_rtc.dart';

const liveTalkCaptionsEnabledKey = 'live_talk_cc_enabled';
const liveTalkCaptionsLargeKey = 'live_talk_cc_large';
const liveTalkCaptionsThaiKey = 'live_talk_cc_thai';

class LiveTalkCaptionLine {
  LiveTalkCaptionLine({
    required this.id,
    required this.speakerId,
    required this.text,
    required this.at,
  });

  final String id;
  final String speakerId;
  String text;
  final DateTime at;

  /// Thai from the captions agent (arrives shortly after the line ends).
  String? th;
}

/// Captions heard in this room session: finished lines + the line being spoken.
class LiveTalkCaptionLog extends ChangeNotifier {
  static const _maxLines = 300;

  final List<LiveTalkCaptionLine> lines = [];
  LiveTalkCaptionLine? live;

  /// Non–Pro Max: lines whose Thai they've seen free in this room (TH on,
  /// like Pro Max, until this many lines — then the Pro Max card).
  static const thaiPreviewLimit = 5;
  final Set<String> thaiPreviewIds = {};
  bool get thaiPreviewExhausted => thaiPreviewIds.length >= thaiPreviewLimit;

  /// Thai that arrived before its line finished (rare race).
  final Map<String, String> _pendingThai = {};

  bool get isEmpty => lines.isEmpty && live == null;

  /// Newest finished line that has Thai.
  LiveTalkCaptionLine? get latestTranslated {
    for (var i = lines.length - 1; i >= 0 && i >= lines.length - 3; i--) {
      if (lines[i].th != null) return lines[i];
    }
    return null;
  }

  void addTranslation(String id, String thai) {
    for (var i = lines.length - 1; i >= 0 && i >= lines.length - 20; i--) {
      if (lines[i].id == id) {
        lines[i].th = thai;
        notifyListeners();
        return;
      }
    }
    _pendingThai[id] = thai;
    if (_pendingThai.length > 20) _pendingThai.remove(_pendingThai.keys.first);
  }

  void add(LiveTalkCaption caption) {
    if (caption.isFinal) {
      lines.add(LiveTalkCaptionLine(
        id: caption.id,
        speakerId: caption.speakerId,
        text: caption.text,
        at: live?.id == caption.id ? live!.at : DateTime.now(),
      )..th = _pendingThai.remove(caption.id));
      if (lines.length > _maxLines) lines.removeAt(0);
      if (live?.id == caption.id) live = null;
    } else if (lines.isNotEmpty && lines.last.id == caption.id) {
      return; // late interim for a line that already finished
    } else if (live?.id == caption.id) {
      live!.text = caption.text;
    } else {
      live = LiveTalkCaptionLine(
        id: caption.id,
        speakerId: caption.speakerId,
        text: caption.text,
        at: DateTime.now(),
      );
    }
    notifyListeners();
  }
}

abstract final class _CC {
  static const box = Color(0xE6111520);
  static const border = Color(0xFF2C3440);
  static const tag = Color(0xFFFFD84D);
  static const tagInk = Color(0xFF231B00);
  static const text = Colors.white;
  static const past = Color(0xFF9BA5B6);
  static const muted = Color(0xFF8E98A9);
  static const thai = Color(0xFFC9CFDA);
  static const gold = Color(0xFFFFD84D);
}

/// Caption box above the controls: last finished line (grey) + the line being
/// spoken (white). Tap = full transcript. Aa = bigger text.
class LiveTalkCaptionBox extends StatefulWidget {
  const LiveTalkCaptionBox({
    super.key,
    required this.log,
    required this.english,
    required this.speakerName,
    this.speakerPerson,
    required this.agentReady,
    required this.large,
    required this.onToggleLarge,
    required this.onOpenHistory,
    required this.proMax,
    required this.thaiOn,
    required this.onToggleThai,
    required this.onUpsell,
    this.onAnswerIdeas,
    this.ideasTrialLeft,
  });

  /// Non–Pro Max free tries left for "💡 ideas" (null = unlimited).
  final int? ideasTrialLeft;

  /// "💡 ideas" chip under a question from the host; null hides it.
  final void Function(LiveTalkCaptionLine question)? onAnswerIdeas;

  /// Pro Max: Thai under every line. Others get a one-line preview + upsell.
  final bool proMax;
  final bool thaiOn;
  final VoidCallback onToggleThai;
  final VoidCallback onUpsell;

  final LiveTalkCaptionLog log;
  final bool english;
  final String Function(String speakerId) speakerName;

  /// Speaker's profile (avatar) by user id; null = no avatar.
  final LiveTalkPerson? Function(String speakerId)? speakerPerson;
  final bool agentReady;
  final bool large;
  final VoidCallback onToggleLarge;
  final VoidCallback onOpenHistory;

  @override
  State<LiveTalkCaptionBox> createState() => _LiveTalkCaptionBoxState();
}

class _LiveTalkCaptionBoxState extends State<LiveTalkCaptionBox> {
  /// Non–Pro Max: TH switched on (free lines left in this room).
  bool _trialOn = false;

  /// Preview budget used up: show the upsell card instead of Thai.
  bool _showLocked = false;

  LiveTalkCaptionLog get log => widget.log;
  bool get english => widget.english;
  bool get large => widget.large;

  void _onThaiTap() {
    HapticFeedback.selectionClick();
    if (widget.proMax) {
      widget.onToggleThai();
      return;
    }
    // No 🔒 up front: TH works like Pro Max until the free lines run out,
    // then the Pro Max card shows instead.
    setState(() {
      if (_trialOn || _showLocked) {
        _trialOn = false;
        _showLocked = false;
      } else if (log.thaiPreviewExhausted) {
        _showLocked = true;
      } else {
        _trialOn = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final speakerName = widget.speakerName;
    final agentReady = widget.agentReady;
    final onToggleLarge = widget.onToggleLarge;
    final onOpenHistory = widget.onOpenHistory;
    return ListenableBuilder(
      listenable: log,
      builder: (context, _) {
        if (log.isEmpty && !agentReady) return const SizedBox.shrink();
        final size = large ? 19.0 : 15.0;
        final current = log.live ?? (log.lines.isNotEmpty ? log.lines.last : null);
        final previous = log.live != null
            ? (log.lines.isNotEmpty ? log.lines.last : null)
            : (log.lines.length > 1 ? log.lines[log.lines.length - 2] : null);
        final speaker = current == null ? null : speakerName(current.speakerId);
        final person = current == null
            ? null
            : widget.speakerPerson?.call(current.speakerId);
        LiveTalkCaptionLine? thaiLine;
        if (widget.proMax) {
          thaiLine = widget.thaiOn ? log.latestTranslated : null;
        } else if (_trialOn) {
          final latest = log.latestTranslated;
          if (latest != null && !log.thaiPreviewIds.contains(latest.id)) {
            if (log.thaiPreviewExhausted) {
              // Free lines used up: switch off, show the Pro Max card.
              _trialOn = false;
              _showLocked = true;
            } else {
              log.thaiPreviewIds.add(latest.id);
            }
          }
          if (_trialOn) thaiLine = latest;
        }
        final lastFinal = log.lines.isEmpty ? null : log.lines.last;
        final question = widget.onAnswerIdeas != null &&
                lastFinal != null &&
                DateTime.now().difference(lastFinal.at) <
                    const Duration(minutes: 2) &&
                liveTalkLooksLikeQuestion(lastFinal.text)
            ? lastFinal
            : null;
        final thaiActive =
            widget.proMax ? widget.thaiOn : (_trialOn || _showLocked);

        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: Semantics(
            liveRegion: true,
            label: current?.text,
            child: Material(
              color: _CC.box,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: _CC.border),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: log.isEmpty ? null : onOpenHistory,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 4, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          const _CcTag(),
                          const SizedBox(width: 8),
                          if (person != null) ...[
                            CatalogAvatar(
                              avatarId: person.avatarId,
                              size: 22,
                              membership: person.subscriptionTier,
                            ),
                            const SizedBox(width: 6),
                          ],
                          Expanded(
                            child: Text(
                              speaker ??
                                  (english
                                      ? 'Captions on · waiting for the host'
                                      : 'เปิดซับแล้ว · รอ host พูด'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: (english ? AppTheme.latin : AppTheme.thai)(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: _CC.muted,
                              ),
                            ),
                          ),
                          if (!log.isEmpty)
                            const Padding(
                              padding: EdgeInsets.only(right: 2),
                              child: Icon(Icons.notes_rounded,
                                  size: 18, color: _CC.muted),
                            ),
                          SizedBox(
                            width: 40,
                            height: 32,
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              tooltip: english ? 'Text size' : 'ขนาดตัวอักษร',
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                onToggleLarge();
                              },
                              icon: Text(
                                'Aa',
                                style: AppTheme.latin(
                                  fontSize: large ? 15 : 13,
                                  fontWeight: FontWeight.w900,
                                  color: large ? _CC.tag : _CC.muted,
                                ),
                              ),
                            ),
                          ),
                          // Translation last: the main toggle (and Pro Max
                          // upsell) sits at the thumb-friendly right edge.
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: _ThaiChip(
                              on: thaiActive,
                              locked: !widget.proMax,
                              english: english,
                              onTap: _onThaiTap,
                            ),
                          ),
                        ],
                      ),
                      if (current != null) ...[
                        const SizedBox(height: 4),
                        // Newest text at the bottom; older words scroll off the top.
                        // Exactly 3 whole lines (with the user's text scale),
                        // so the top line is never cut in half.
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight:
                                MediaQuery.textScalerOf(context).scale(size) *
                                        1.35 *
                                        3 +
                                    1,
                          ),
                          child: SingleChildScrollView(
                            reverse: true,
                            physics: const NeverScrollableScrollPhysics(),
                            padding: const EdgeInsets.only(right: 8),
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  if (previous != null &&
                                      previous.speakerId == current.speakerId)
                                    // Previous sentence on its own line,
                                    // not run into the one being spoken.
                                    TextSpan(
                                      text: '${previous.text}\n',
                                      style: const TextStyle(color: _CC.past),
                                    ),
                                  TextSpan(text: current.text),
                                  if (log.live != null)
                                    const TextSpan(
                                      text: ' ▍',
                                      style: TextStyle(color: _CC.tag),
                                    ),
                                ],
                              ),
                              style: AppTheme.latin(
                                fontSize: size,
                                fontWeight: FontWeight.w600,
                                color: _CC.text,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (thaiLine?.th != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          thaiLine!.th!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.thai(
                            fontSize: size - 2,
                            color: _CC.thai,
                            height: 1.4,
                          ),
                        ),
                      ],
                      if (!widget.proMax && _trialOn)
                        Padding(
                          padding: const EdgeInsets.only(top: 2, right: 8),
                          child: Text(
                            english
                                ? 'Free ${log.thaiPreviewIds.length}/${LiveTalkCaptionLog.thaiPreviewLimit}'
                                : 'แปลฟรี ${log.thaiPreviewIds.length}/${LiveTalkCaptionLog.thaiPreviewLimit}',
                            style: AppTheme.thai(
                              fontSize: 11,
                              color: const Color(0xFFBFA75A),
                            ),
                          ),
                        ),
                      if (question != null)
                        Align(
                          alignment: Alignment.centerRight,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 8, right: 8),
                            child: _IdeasChip(
                              english: english,
                              trialLeft: widget.ideasTrialLeft,
                              onTap: () => widget.onAnswerIdeas!(question),
                            ),
                          ),
                        ),
                      if (!widget.proMax && _showLocked)
                        _ThaiPreview(
                          line: null,
                          locked: true,
                          used: log.thaiPreviewIds.length,
                          english: english,
                          size: size,
                          onUpsell: widget.onUpsell,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// "TH" next to Aa. No lock icon: non–Pro Max get free lines first, then
/// the Pro Max card.
class _ThaiChip extends StatelessWidget {
  const _ThaiChip({
    required this.on,
    required this.locked,
    required this.english,
    required this.onTap,
  });

  final bool on;
  final bool locked;
  final bool english;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = english ? 'Thai translation' : 'แปลไทย';
    return Semantics(
      button: true,
      toggled: on,
      label: locked ? '$label (Pro Max)' : label,
      child: InkResponse(
        radius: 22,
        onTap: onTap,
        child: SizedBox(
          height: 32,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: on ? _CC.gold.withValues(alpha: 0.16) : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: on ? _CC.gold : const Color(0xFF4A5262),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'TH',
                    style: AppTheme.latin(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: on ? _CC.gold : _CC.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Non–Pro Max: Thai for one line, then the upsell.
class _ThaiPreview extends StatelessWidget {
  const _ThaiPreview({
    required this.line,
    required this.english,
    required this.size,
    required this.onUpsell,
    this.locked = false,
    this.used = 0,
  });

  /// Preview budget for this room is used up.
  final bool locked;
  final int used;
  final LiveTalkCaptionLine? line;
  final bool english;
  final double size;
  final VoidCallback onUpsell;

  @override
  Widget build(BuildContext context) {
    final th = line?.th;
    return Container(
      margin: const EdgeInsets.only(top: 8, right: 8),
      padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
      decoration: BoxDecoration(
        color: const Color(0xFF241F10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF4F4213)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            locked
                ? (english
                    ? 'You’ve used ${LiveTalkCaptionLog.thaiPreviewLimit} free translations in this room'
                    : 'ดูคำแปลฟรีครบ ${LiveTalkCaptionLog.thaiPreviewLimit} ประโยคในห้องนี้แล้ว')
                : th ??
                    (english
                        ? 'Translating the next line…'
                        : 'กำลังแปลประโยคถัดไป…'),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.thai(
              fontSize: size - 2,
              color: locked || th != null ? _CC.thai : _CC.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  locked
                      ? (english
                          ? 'Pro Max translates every line'
                          : 'Pro Max แปลให้ทุกประโยค')
                      : (english
                          ? 'Free $used/${LiveTalkCaptionLog.thaiPreviewLimit} · Pro Max translates every line'
                          : 'ฟรี $used/${LiveTalkCaptionLog.thaiPreviewLimit} · Pro Max แปลให้ทุกประโยค'),
                  style: AppTheme.thai(fontSize: 11, color: const Color(0xFFBFA75A)),
                ),
              ),
              TextButton(
                onPressed: onUpsell,
                style: TextButton.styleFrom(
                  backgroundColor: _CC.gold,
                  foregroundColor: const Color(0xFF231B00),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  minimumSize: const Size(0, 32),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
                child: Text(
                  english ? 'Get Pro Max' : 'อัปเป็น Pro Max',
                  style: AppTheme.thai(fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// STT often drops the "?", so also look at how the line starts.
bool liveTalkLooksLikeQuestion(String text) {
  final t = text.trim().toLowerCase();
  if (t.isEmpty) return false;
  if (t.endsWith('?')) return true;
  if (t.contains('how about you') || t.contains('what about you')) return true;
  const starts = [
    'what', 'where', 'when', 'why', 'who', 'whose', 'which', 'how',
    'do ', 'does ', 'did ', 'are ', 'is ', 'was ', 'were ', 'can ', 'could ',
    'would ', 'will ', 'have ', 'has ', 'should ', 'shall ', 'may ',
  ];
  final words = t.split(RegExp(r'\s+'));
  // Short fillers like "so," / "okay," before the question word.
  final start = words.length > 1 &&
          const {'so', 'so,', 'okay', 'okay,', 'ok,', 'and', 'now,', 'now'}
              .contains(words.first)
      ? words.skip(1).join(' ')
      : t;
  return words.length >= 3 && starts.any(start.startsWith);
}

class _IdeasChip extends StatelessWidget {
  const _IdeasChip({
    required this.english,
    required this.onTap,
    this.trialLeft,
  });

  final bool english;
  final VoidCallback onTap;

  /// Free tries left (null = unlimited, 0 = locked).
  final int? trialLeft;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: english ? 'Answer ideas' : 'ไอเดียตอบ',
      child: InkWell(
        borderRadius: BorderRadius.circular(99),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 32),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: _CC.gold.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: _CC.gold.withValues(alpha: 0.6)),
          ),
          child: Text(
            (english ? '💡 Answer ideas' : '💡 ไอเดียตอบ') +
                switch (trialLeft) {
                  null => '',
                  0 => ' 🔒',
                  final n => english ? ' · $n free' : ' · ฟรี $n',
                },
            style: AppTheme.thai(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: _CC.gold,
            ),
          ),
        ),
      ),
    );
  }
}

class _CcTag extends StatelessWidget {
  const _CcTag();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: _CC.tag,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        'CC',
        style: AppTheme.latin(
          fontSize: 10,
          fontWeight: FontWeight.w900,
          color: _CC.tagInk,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

/// Header toggle (top right): captions on / off for me only.
class LiveTalkCaptionToggle extends StatelessWidget {
  const LiveTalkCaptionToggle({
    super.key,
    required this.on,
    required this.english,
    required this.onChanged,
    this.onLongPress,
  });

  final bool on;
  final bool english;
  final ValueChanged<bool> onChanged;

  /// Testers: opens the Live Talk debug view.
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final label = english
        ? (on ? 'Captions on' : 'Captions off')
        : (on ? 'ซับเปิดอยู่' : 'ซับปิดอยู่');
    return Semantics(
      button: true,
      toggled: on,
      label: label,
      // No Tooltip here: its long-press trigger would swallow [onLongPress]
      // (the debug view).
      child: InkResponse(
          radius: 26,
          onTap: () {
            HapticFeedback.selectionClick();
            onChanged(!on);
          },
          onLongPress: onLongPress == null
              ? null
              : () {
                  HapticFeedback.mediumImpact();
                  onLongPress!();
                },
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: on ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: on ? Colors.white : const Color(0xFF6F7888),
                    width: 1.5,
                  ),
                ),
                child: Text(
                  'CC',
                  style: AppTheme.latin(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: on ? const Color(0xFF0D1017) : const Color(0xFF8E98A9),
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ),
          ),
        ),
    );
  }
}

/// Everything captioned since I joined (newest at the bottom).
Future<void> showLiveTalkCaptionHistory({
  required BuildContext context,
  required LiveTalkCaptionLog log,
  required bool english,
  required String Function(String speakerId) speakerName,
  LiveTalkPerson? Function(String speakerId)? speakerPerson,
  bool showThai = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF171B25),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (sheetContext) {
      final style = english ? AppTheme.latin : AppTheme.thai;
      return SizedBox(
        height: MediaQuery.sizeOf(sheetContext).height * 0.7,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFF303744),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Row(
                children: [
                  const _CcTag(),
                  const SizedBox(width: 8),
                  Text(
                    english ? 'Transcript' : 'ซับย้อนหลัง',
                    style: style(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: log,
                builder: (context, _) {
                  final items = [...log.lines, if (log.live != null) log.live!];
                  return ListView.separated(
                    reverse: true,
                    padding: EdgeInsets.fromLTRB(
                      20,
                      8,
                      20,
                      16 + MediaQuery.paddingOf(context).bottom,
                    ),
                    itemCount: items.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      final line = items[items.length - 1 - i];
                      final t = line.at;
                      final time =
                          '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
                      final person = speakerPerson?.call(line.speakerId);
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 2, right: 10),
                            child: CatalogAvatar(
                              avatarId: person?.avatarId,
                              size: 30,
                              membership: person?.subscriptionTier ??
                                  SubscriptionTier.free,
                            ),
                          ),
                          Expanded(
                            child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${speakerName(line.speakerId)} · $time',
                            style: style(fontSize: 11, color: _CC.muted),
                          ),
                          const SizedBox(height: 3),
                          SelectableText(
                            line.text,
                            style: AppTheme.latin(
                              fontSize: 15,
                              color: identical(line, log.live)
                                  ? _CC.past
                                  : Colors.white,
                              height: 1.4,
                            ),
                          ),
                          if (showThai && line.th != null) ...[
                            const SizedBox(height: 2),
                            SelectableText(
                              line.th!,
                              style: AppTheme.thai(
                                fontSize: 13,
                                color: _CC.thai,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ],
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      );
    },
  );
}
