import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/minigame_play_confirm_sheet.dart';
import '../../data/skip_quiz_repository.dart';
import '../../domain/foundation_path.dart';

/// Confirm + charge skip quiz for entering [targetChapter].
Future<void> showSkipChapterQuizSheet({
  required BuildContext context,
  required WidgetRef ref,
  required FoundationPathChapter targetChapter,
}) async {
  final locale = ref.read(contentLocaleProvider);
  final english = ContentLocaleResolver.isEnglish(locale);
  final eligible = targetChapter.skipQuizEligible;
  final profile = ref.read(userProfileProvider).valueOrNull;
  final balance = profile?.bananaBalance ?? 0;
  final canAfford = balance >= 1;
  final canPlay = eligible && canAfford;

  String blurb;
  if (!eligible) {
    blurb = english
        ? 'A skip quiz is not available for this chapter yet (not enough Say It practice).'
        : 'ยังไม่มีแบบทดสอบข้ามบทนี้ (โจทย์ Say It ไม่พอ)';
  } else if (!canAfford) {
    blurb = english
        ? 'You need 1 banana to take the skip quiz.'
        : 'ใช้ 1 กล้วยเพื่อทำแบบทดสอบข้ามบท';
  } else {
    blurb = english
        ? 'Pass a quick quiz to skip this chapter.'
        : 'ทำแบบทดสอบสั้นๆ เพื่อข้ามบทนี้';
  }

  final questionCount = targetChapter.skipQuizQuestionCount;
  final questionsLabel = questionCount > 0
      ? (english ? '$questionCount questions' : '$questionCount ข้อ')
      : (english ? 'Quiz' : 'แบบทดสอบ');
  final playLabel = english ? 'Take Quiz' : 'ทำแบบทดสอบ';

  String? idempotencyKey;
  var starting = false;
  final parentContext = context;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setSheetState) {
          return MinigamePlayConfirmSheet(
            gameName: english ? 'Skip Chapter' : 'ข้ามบท',
            topicTitle: targetChapter.titleFor(english: english),
            blurb: blurb,
            questionsLabel: questionsLabel,
            playLabel:
                starting ? (english ? 'Starting…' : 'กำลังเริ่ม…') : playLabel,
            cost: 1,
            canPlay: canPlay && !starting,
            english: english,
            gameEmoji: '⏭️',
            onPlay: !canPlay || starting
                ? null
                : () async {
                    setSheetState(() => starting = true);
                    idempotencyKey ??= const Uuid().v4();
                    try {
                      final started =
                          await ref.read(skipQuizRepositoryProvider).start(
                                chapterId: targetChapter.id,
                                idempotencyKey: idempotencyKey!,
                              );
                      final refreshed =
                          await ref.refresh(userProfileProvider.future);
                      await hydrateLocalProfileFromServer(
                        ref.read(sharedPreferencesProvider),
                        refreshed,
                      );
                      if (!sheetContext.mounted) return;
                      Navigator.of(sheetContext).pop();
                      if (!parentContext.mounted) return;
                      parentContext.push(
                        '/learn/skip-quiz/${targetChapter.id}/play',
                        extra: SkipQuizSessionArgs(
                          chapterId: targetChapter.id,
                          attemptId: started.attemptId,
                          items: started.items,
                        ),
                      );
                    } on DioException catch (e) {
                      setSheetState(() => starting = false);
                      if (!sheetContext.mounted) return;
                      final msg = e.response?.statusCode == 400
                          ? (english
                              ? 'Could not start skip quiz.'
                              : 'เริ่มแบบทดสอบข้ามบทไม่ได้')
                          : (english ? 'Network error' : 'เครือข่ายมีปัญหา');
                      ScaffoldMessenger.of(sheetContext).showSnackBar(
                        SnackBar(content: Text(msg)),
                      );
                      ref.invalidate(userProfileProvider);
                    } catch (_) {
                      setSheetState(() => starting = false);
                      if (!sheetContext.mounted) return;
                      ScaffoldMessenger.of(sheetContext).showSnackBar(
                        SnackBar(
                          content: Text(
                            english
                                ? 'Could not start skip quiz.'
                                : 'เริ่มแบบทดสอบข้ามบทไม่ได้',
                          ),
                        ),
                      );
                    }
                  },
          );
        },
      );
    },
  );
}
