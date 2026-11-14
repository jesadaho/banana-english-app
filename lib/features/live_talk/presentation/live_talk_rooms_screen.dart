import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../data/live_talk_repository.dart';
import '../domain/live_talk_room.dart';
import '../live_talk_access.dart';
import 'live_talk_auto_refresh.dart';
import 'live_talk_cards.dart';
import 'live_talk_create_sheet.dart';
import 'live_talk_join_sheet.dart';

class LiveTalkRoomsScreen extends ConsumerWidget {
  const LiveTalkRoomsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flags = ref.watch(featureFlagsProvider);
    if (!flags.isLoading &&
        !liveTalkVisible(flags.valueOrNull)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go('/missions');
      });
      return const SizedBox.shrink();
    }
    final locale = ref.watch(contentLocaleProvider);
    final canCreate = liveTalkCanCreate(
      ref.watch(userProfileProvider).valueOrNull,
      environment: ref.watch(apiEnvironmentProvider),
    );
    final roomsAsync = ref.watch(liveTalkRoomsProvider);
    final empty = roomsAsync.hasValue && (roomsAsync.valueOrNull?.isEmpty ?? true);

    return LiveTalkAutoRefresh(
      child: Scaffold(
      backgroundColor: AppColors.creamBackground,
      appBar: AppBar(
        backgroundColor: AppColors.creamBackground,
        elevation: 0,
        foregroundColor: LiveTalkColors.ink,
        title: Text(
          ContentLocaleResolver.liveTalkSectionTitle(locale),
          style: AppTheme.latin(fontSize: 18, fontWeight: FontWeight.w800),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(userProfileProvider);
          ref.invalidate(liveTalkRoomsProvider);
          await Future.wait([
            ref.read(userProfileProvider.future),
            ref.read(liveTalkRoomsProvider.future).catchError((_) => const <LiveTalkRoom>[]),
          ]);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            if (!empty) Row(
              children: [
                Text(
                  ContentLocaleResolver.liveTalkLiveNow(
                    locale,
                    roomsAsync.valueOrNull?.length ?? 0,
                  ),
                  style: AppTheme.thai(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: LiveTalkColors.purple,
                  ),
                ),
                const Spacer(),
                if (canCreate)
                  TextButton(
                    onPressed: () => showLiveTalkCreateSheet(context),
                    style: TextButton.styleFrom(
                      foregroundColor: LiveTalkColors.purple,
                      textStyle: AppTheme.thai(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: Text(ContentLocaleResolver.liveTalkCreateTitle(locale)),
                  ),
              ],
            ),
            if (!empty) const SizedBox(height: AppSpacing.sm),
            ...roomsAsync.when(
              loading: () => const [Center(child: CircularProgressIndicator())],
              error: (_, __) => [
                Text(
                  ContentLocaleResolver.liveTalkEmpty(locale),
                  style: AppTheme.thai(color: AppColors.mutedGray),
                ),
              ],
              data: (rooms) {
                if (rooms.isEmpty) {
                  return [
                    SizedBox(
                      height: MediaQuery.sizeOf(context).height * 0.68,
                      child: _EmptyLive(
                        canCreate: canCreate,
                        english: ContentLocaleResolver.isEnglish(locale),
                      ),
                    ),
                  ];
                }
                return [
                  for (final room in rooms) ...[
                    LiveTalkLargeCard(
                      room: room,
                      locale: locale,
                      onTap: () => showLiveTalkJoinSheet(context, room: room),
                    ),
                    const SizedBox(height: 14),
                  ],
                ];
              },
            ),
          ],
        ),
      ),
    ),
    );
  }
}

/// Overview panels 07 (learner) and 08 (Community Admin).
class _EmptyLive extends StatelessWidget {
  const _EmptyLive({required this.canCreate, required this.english});

  final bool canCreate;
  final bool english;

  static const _purple = LiveTalkColors.purple;

  @override
  Widget build(BuildContext context) {
    final style = english ? AppTheme.latin : AppTheme.thai;
    final title = canCreate
        ? (english ? 'Start the first conversation?' : 'เริ่มบทสนทนาแรกกันไหม?')
        : (english ? 'No Live rooms right now' : 'ตอนนี้ยังไม่มีห้อง Live');
    final body = canCreate
        ? (english
            ? 'No Live rooms yet\nOpen one and invite everyone to talk in English'
            : 'ตอนนี้ยังไม่มีห้อง Live\nเปิดห้องแล้วชวนทุกคนมาคุยอังกฤษด้วยกัน')
        : (english
            ? 'Check back soon\nMeanwhile, practise with AI first'
            : 'แวะมาดูใหม่ได้อีกนะ\nระหว่างนี้ ลองฝึกคุยกับ AI กันก่อน');
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Transform.rotate(
              angle: -0.087,
              child: Container(
                width: 104,
                height: 104,
                decoration: BoxDecoration(
                  color: const Color(0xFFF3EDFF),
                  borderRadius: BorderRadius.circular(32),
                ),
                child: Transform.rotate(
                  angle: 0.087,
                  child: Icon(
                    canCreate ? Icons.mic_none_rounded : Icons.headphones_outlined,
                    size: 48,
                    color: LiveTalkColors.purple,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              textAlign: TextAlign.center,
              style: style(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF372F2B),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 9),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 280),
              child: Text(
                body,
                textAlign: TextAlign.center,
                style: style(
                  fontSize: 13,
                  color: const Color(0xFF817B88),
                  height: 1.7,
                ),
              ),
            ),
            const SizedBox(height: 26),
            SizedBox(
              width: 260,
              height: 46,
              child: FilledButton(
                onPressed: () => canCreate
                    ? showLiveTalkCreateSheet(context)
                    : context.go('/missions'),
                style: FilledButton.styleFrom(
                  backgroundColor: _purple,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                child: Text(
                  canCreate
                      ? (english ? '+ Create Live Talk room' : '+  สร้างห้อง Live Talk')
                      : (english ? 'Go to Conversation' : 'ไปหน้า Conversation'),
                  style: style(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            if (canCreate)
              TextButton(
                onPressed: () => context.go('/missions'),
                style: TextButton.styleFrom(foregroundColor: LiveTalkColors.purple),
                child: Text(
                  english ? 'Back to Conversation' : 'กลับไป Conversation',
                  style: style(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
