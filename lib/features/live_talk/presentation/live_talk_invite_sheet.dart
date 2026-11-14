import 'package:flutter/material.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/catalog_avatar.dart';
import '../domain/live_talk_room.dart';

/// In-room invite card: become a Host Trainee (with the 3 rules) or co-host.
/// Returns true = accept, false/null = later.
Future<bool?> showLiveTalkInviteSheet({
  required BuildContext context,
  required ContentLocale locale,
  required LiveTalkInvite invite,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => _InviteSheet(invite: invite, locale: locale),
  );
}

class _InviteSheet extends StatelessWidget {
  const _InviteSheet({required this.invite, required this.locale});

  final LiveTalkInvite invite;
  final ContentLocale locale;

  static const _bg = Color(0xFF171B25);
  static const _muted = Color(0xFFAAB2C0);
  static const _trainee = Color(0xFF7BC67E);
  static const _accent = Color(0xFF7660C9);

  @override
  Widget build(BuildContext context) {
    final english = ContentLocaleResolver.isEnglish(locale);
    final style = english ? AppTheme.latin : AppTheme.thai;
    final trainee = invite.isTrainee;
    final title = trainee
        ? (english
            ? '${invite.inviterName} invites you to be a Host Trainee 🌱'
            : '${invite.inviterName} ชวนคุณเป็น Host Trainee 🌱')
        : (english
            ? '${invite.inviterName} invites you to co-host'
            : '${invite.inviterName} ชวนคุณเป็น co-host');
    final rules = english
        ? const [
            'Help quiet people get a turn to speak',
            'Be kind — no selling or promoting',
            'You can mute someone who disrupts the room',
          ]
        : const [
            'ช่วยชวนคนที่เงียบให้ได้พูด',
            'สุภาพ ไม่ขายของ ไม่โปรโมต',
            'ปิดไมค์คนที่ป่วนห้องได้',
          ];

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: _bg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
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
              const SizedBox(height: 18),
              Center(
                child: CatalogAvatar(
                  avatarId: invite.inviterAvatarId,
                  size: 56,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: style(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                trainee
                    ? (english
                        ? 'Co-host this room now. 3 passed sessions make you a Host who can open rooms.'
                        : 'เป็น co-host ห้องนี้ได้เลย ผ่าน 3 ครั้ง ได้เป็น Host เปิดห้องเองได้')
                    : (english
                        ? 'Help run this room: you can mute and bring people up to speak.'
                        : 'ช่วยดูแลห้อง: ปิดไมค์ และชวนคนขึ้นพูดได้'),
                textAlign: TextAlign.center,
                style: style(fontSize: 13, color: _muted, height: 1.4),
              ),
              if (trainee) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF20252F),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        english ? 'Host rules' : 'กติกา host',
                        style: style(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: _trainee,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final rule in rules)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 2),
                                child: Icon(
                                  Icons.check_circle_outline,
                                  size: 15,
                                  color: _trainee,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  rule,
                                  style: style(
                                    fontSize: 13,
                                    color: Colors.white,
                                    height: 1.35,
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
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: const Color(0xFF20252F),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        english ? 'Not now' : 'ไว้ก่อน',
                        style: style(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _muted,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: trainee ? _trainee : _accent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        trainee
                            ? (english
                                ? "I'm in · Accept rules"
                                : 'สนใจ · ยอมรับกติกา')
                            : (english ? 'Accept' : 'รับ'),
                        style: style(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
