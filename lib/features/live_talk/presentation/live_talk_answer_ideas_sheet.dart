import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/live_talk_room.dart';

/// Bottom sheet for CC "💡 ideas": the host's question + 3 short answers.
Future<void> showLiveTalkAnswerIdeasSheet({
  required BuildContext context,
  required String question,
  required bool english,
  required Future<List<LiveTalkAnswerIdea>> ideas,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF171B25),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => _IdeasSheet(
      question: question,
      english: english,
      ideas: ideas,
    ),
  );
}

class _IdeasSheet extends StatelessWidget {
  const _IdeasSheet({
    required this.question,
    required this.english,
    required this.ideas,
  });

  final String question;
  final bool english;
  final Future<List<LiveTalkAnswerIdea>> ideas;

  static const _gold = Color(0xFFFFD84D);
  static const _muted = Color(0xFF8E98A9);
  static const _card = Color(0xFF20252F);

  @override
  Widget build(BuildContext context) {
    final thai = english ? AppTheme.latin : AppTheme.thai;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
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
              english ? '💡 Answer ideas' : '💡 ไอเดียตอบ',
              style: thai(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: _gold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              question,
              style: AppTheme.latin(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 14),
            FutureBuilder<List<LiveTalkAnswerIdea>>(
              future: ideas,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return Column(
                    children: [
                      for (var i = 0; i < 3; i++)
                        Container(
                          height: 74,
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: _card,
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                    ],
                  );
                }
                final list = snap.data ?? const <LiveTalkAnswerIdea>[];
                if (snap.hasError || list.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    child: Text(
                      english
                          ? 'Couldn’t load ideas. Try again in a moment.'
                          : 'โหลดไอเดียไม่สำเร็จ ลองใหม่อีกครั้งนะ',
                      textAlign: TextAlign.center,
                      style: thai(fontSize: 14, color: _muted),
                    ),
                  );
                }
                return Column(
                  children: [
                    for (final idea in list)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                        decoration: BoxDecoration(
                          color: _card,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (idea.label.isNotEmpty)
                              Text(
                                idea.label,
                                style: AppTheme.thai(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: _gold,
                                ),
                              ),
                            const SizedBox(height: 3),
                            SelectableText(
                              idea.sentenceEn,
                              style: AppTheme.latin(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                height: 1.35,
                              ),
                            ),
                            if ((idea.pronunciation ?? '').isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                idea.pronunciation!,
                                style: AppTheme.thai(
                                  fontSize: 13,
                                  color: _muted,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    Text(
                      english
                          ? 'Tap the mic and try one — your own words are even better!'
                          : 'ลองกดไมค์แล้วพูดตามสักอัน หรือดัดแปลงเป็นคำของตัวเองก็ได้!',
                      textAlign: TextAlign.center,
                      style: thai(fontSize: 12, color: _muted),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Free "💡 ideas" tries are used up: explain + Pro Max upsell.
Future<void> showLiveTalkIdeasLockedSheet({
  required BuildContext context,
  required bool english,
  required int freeTries,
  required VoidCallback onUpgrade,
}) {
  final thai = english ? AppTheme.latin : AppTheme.thai;
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: const Color(0xFF171B25),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (sheetContext) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('💡🔒', style: TextStyle(fontSize: 34)),
            const SizedBox(height: 10),
            Text(
              english
                  ? 'You’ve used your $freeTries free answer ideas'
                  : 'ใช้ไอเดียตอบฟรีครบ $freeTries ครั้งแล้ว',
              textAlign: TextAlign.center,
              style: thai(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              english
                  ? 'Pro Max gets answer ideas and Thai translation for every line in Live Talk.'
                  : 'Pro Max ใช้ไอเดียตอบได้ไม่จำกัด พร้อมคำแปลไทยทุกประโยคใน Live Talk',
              textAlign: TextAlign.center,
              style: thai(fontSize: 13, color: const Color(0xFFAAB2C0), height: 1.4),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: TextButton(
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  onUpgrade();
                },
                style: TextButton.styleFrom(
                  backgroundColor: const Color(0xFFFFD84D),
                  foregroundColor: const Color(0xFF231B00),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  english ? 'Get Pro Max' : 'อัปเป็น Pro Max',
                  style: thai(fontSize: 15, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
