import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/config/api_config.dart';
import '../../../core/theme/app_theme.dart';
import '../live_talk_rtc.dart';
import 'live_talk_captions.dart';

/// Who may open the debug view: debug builds, staging/local API, or hosts.
bool liveTalkDebugAllowed({required bool isHostLike}) {
  if (kDebugMode || isHostLike) return true;
  final env = ApiEnvironment.fromUrl(ApiConfig.baseUrl);
  return env != ApiEnvironment.production;
}

/// Live Talk debug view: LiveKit connection, who is in the media room
/// (incl. the captions agent) and what data packets arrived. "Copy" puts it
/// all on the clipboard to paste into a bug report.
Future<void> showLiveTalkDebugSheet({
  required BuildContext context,
  required LiveTalkRtc rtc,
  required LiveTalkCaptionLog captions,
  required String roomId,
  required String role,
  required bool ccOn,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF0F131B),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (_) => _DebugSheet(
      rtc: rtc,
      captions: captions,
      roomId: roomId,
      role: role,
      ccOn: ccOn,
    ),
  );
}

class _DebugSheet extends StatefulWidget {
  const _DebugSheet({
    required this.rtc,
    required this.captions,
    required this.roomId,
    required this.role,
    required this.ccOn,
  });

  final LiveTalkRtc rtc;
  final LiveTalkCaptionLog captions;
  final String roomId;
  final String role;
  final bool ccOn;

  @override
  State<_DebugSheet> createState() => _DebugSheetState();
}

class _DebugSheetState extends State<_DebugSheet> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  String _ago(DateTime? t) {
    if (t == null) return '—';
    final s = DateTime.now().difference(t).inSeconds;
    return s < 60 ? '${s}s ago' : '${s ~/ 60}m ${s % 60}s ago';
  }

  List<(String, String)> _rows() {
    final rtc = widget.rtc;
    final remotes = rtc.debugRemoteParticipants;
    final agents = remotes.entries.where((e) => e.value == 'agent');
    final topics = rtc.debugDataByTopic.entries
        .map((e) => '${e.key}: ${e.value}')
        .join(', ');
    return [
      ('API', ApiConfig.baseUrl),
      ('Room id', widget.roomId),
      ('LiveKit room', rtc.debugRoomName.isEmpty ? '—' : rtc.debugRoomName),
      ('Connection', rtc.debugConnectionState),
      ('Connected', _ago(rtc.debugConnectedAt)),
      ('Me', '${rtc.localIdentity ?? '—'} · ${widget.role}'
          ' · canPublish ${rtc.canPublish}'),
      ('CC toggle', widget.ccOn ? 'on' : 'off'),
      (
        'Captions agent',
        agents.isEmpty
            ? 'NOT in room'
            : agents.map((e) => e.key).join(', '),
      ),
      ('Caption packets', '${rtc.debugCaptionCount}'
          ' · last ${_ago(rtc.debugLastCaptionAt)}'),
      ('Last caption', rtc.debugLastCaption ?? '—'),
      ('Caption lines', '${widget.captions.lines.length}'
          '${widget.captions.live != null ? ' + 1 live' : ''}'),
      ('Data by topic', topics.isEmpty ? '—' : topics),
      ('Remote people', '${remotes.length - agents.length}'),
      for (final e in remotes.entries) ('  · ${e.key}', e.value),
      ('Last disconnect', rtc.debugLastDisconnect ?? '—'),
      ('Last error', rtc.debugLastError ?? '—'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows();
    final agentMissing =
        !widget.rtc.debugRemoteParticipants.containsValue('agent');
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'Live Talk debug',
                  style: AppTheme.latin(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () {
                    final text = rows.map((r) => '${r.$1}: ${r.$2}').join('\n');
                    Clipboard.setData(ClipboardData(text: text));
                    HapticFeedback.selectionClick();
                    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                      const SnackBar(content: Text('Copied')),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: const Text('Copy'),
                ),
              ],
            ),
            if (agentMissing)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF3A2320),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Captions agent is not in this room → API dispatch failed '
                  '(check Railway logs for "CreateDispatch") or the agent '
                  'is not running (lk agent logs).',
                  style: AppTheme.latin(
                    fontSize: 12,
                    color: const Color(0xFFFFC2B8),
                    height: 1.4,
                  ),
                ),
              ),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.6,
              ),
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final (k, v) in rows)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 128,
                            child: Text(
                              k,
                              style: AppTheme.latin(
                                fontSize: 12,
                                color: const Color(0xFF8E98A9),
                              ),
                            ),
                          ),
                          Expanded(
                            child: SelectableText(
                              v,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 12,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
