import 'package:flutter/material.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/theme/app_theme.dart';

enum LiveTalkHostAction {
  inviteToSpeak,
  moveToListen,
  mute,
  unmute,
  makeCohost,
  removeCohost,
  scoutTrainee,
  kick,
}

Future<LiveTalkHostAction?> showLiveTalkHostSheet({
  required BuildContext context,
  required ContentLocale locale,
  required String name,
  required bool isSpeaker,
  required bool mutedByHost,
  bool canKick = true,
  bool canSetCohost = false,
  bool isCohost = false,
  bool canScout = false,
  bool canInviteToSpeak = false,
  bool canMoveToListen = false,
}) {
  return showModalBottomSheet<LiveTalkHostAction>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      final english = ContentLocaleResolver.isEnglish(locale);
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.paddingOf(sheetContext).bottom,
        ),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: Color(0xFF171B25),
            borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFF303744),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  style: AppTheme.latin(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                if (canInviteToSpeak)
                  _HostAction(
                    icon: Icons.record_voice_over_outlined,
                    label: english ? 'Invite to speak' : 'ให้พูด',
                    english: english,
                    onTap: () => Navigator.of(sheetContext)
                        .pop(LiveTalkHostAction.inviteToSpeak),
                  ),
                if (isSpeaker)
                  _HostAction(
                    icon: mutedByHost
                        ? Icons.mic_none_outlined
                        : Icons.mic_off_outlined,
                    label: mutedByHost
                        ? ContentLocaleResolver.liveTalkHostUnmute(locale)
                        : ContentLocaleResolver.liveTalkHostMute(locale),
                    english: english,
                    onTap: () => Navigator.of(sheetContext).pop(
                      mutedByHost
                          ? LiveTalkHostAction.unmute
                          : LiveTalkHostAction.mute,
                    ),
                  ),
                if (canMoveToListen)
                  _HostAction(
                    icon: Icons.headphones_outlined,
                    label: english ? 'Move to listeners' : 'กลับไปฟัง',
                    english: english,
                    onTap: () => Navigator.of(sheetContext)
                        .pop(LiveTalkHostAction.moveToListen),
                  ),
                if (canSetCohost)
                  _HostAction(
                    icon: isCohost
                        ? Icons.remove_moderator_outlined
                        : Icons.add_moderator_outlined,
                    label: isCohost
                        ? (english ? 'Remove co-host' : 'ยกเลิก co-host')
                        : (english ? 'Make co-host' : 'ตั้งเป็น co-host'),
                    english: english,
                    onTap: () => Navigator.of(sheetContext).pop(
                      isCohost
                          ? LiveTalkHostAction.removeCohost
                          : LiveTalkHostAction.makeCohost,
                    ),
                  ),
                if (canScout)
                  _HostAction(
                    icon: Icons.eco_outlined,
                    label: english
                        ? 'Invite as Host Trainee'
                        : 'ชวนเป็น Host Trainee',
                    english: english,
                    onTap: () => Navigator.of(sheetContext)
                        .pop(LiveTalkHostAction.scoutTrainee),
                  ),
                if (canKick)
                  _HostAction(
                    icon: Icons.person_remove_outlined,
                    label: ContentLocaleResolver.liveTalkHostKick(locale),
                    english: english,
                    destructive: true,
                    onTap: () => Navigator.of(sheetContext)
                        .pop(LiveTalkHostAction.kick),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _HostAction extends StatelessWidget {
  const _HostAction({
    required this.icon,
    required this.label,
    required this.english,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final bool english;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive ? const Color(0xFFFF8B84) : Colors.white;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: const Color(0xFF202530),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(icon, color: color, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: (english ? AppTheme.latin : AppTheme.thai)(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
