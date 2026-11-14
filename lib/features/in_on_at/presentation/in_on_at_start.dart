import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/analytics/user_error_feedback.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/minigame_play_confirm_sheet.dart';
import '../../home/presentation/widgets/out_of_bananas_sheet.dart';
import '../../subscription/subscription_access.dart';
import '../data/in_on_at_repository.dart';
import '../domain/in_on_at_content.dart';
import '../domain/in_on_at_item.dart';

abstract final class InOnAtRoutes {
  static const hub = '/games/in-on-at';
  static String learn(String topicId) => '/games/in-on-at/$topicId/learn';
  static String play(String topicId) => '/games/in-on-at/$topicId';
  static String result(String topicId) => '/games/in-on-at/$topicId/result';
}

/// Charges bananas for one round (same pattern as `startMinigamePlay`).
/// Returns `true` when the caller may navigate into the game.
Future<bool> startInOnAtPlay({
  required BuildContext context,
  required WidgetRef ref,
  required String topicId,
}) async {
  const cost = InOnAtContent.bananaCost;
  final locale = ref.read(contentLocaleProvider);
  final profile = ref.read(homeProfileProvider);

  if (!canAffordBananas(ref, profile.bananaBalance, cost)) {
    unawaited(showOutOfBananasSheet(context, cost: cost));
    return false;
  }

  try {
    await ref.read(inOnAtRepositoryProvider).startTopic(topicId);
    final refreshed = await ref.refresh(userProfileProvider.future);
    await hydrateLocalProfileFromServer(
      ref.read(sharedPreferencesProvider),
      refreshed,
    );
    return true;
  } on DioException catch (e) {
    ref.invalidate(userProfileProvider);
    if (!context.mounted) return false;
    if (e.response?.statusCode == 400) {
      _snack(
        context,
        ContentLocaleResolver.notEnoughBananasLabel(cost, locale),
      );
    } else {
      showUserErrorSnackBar(
        context,
        source: 'in_on_at_start',
        message: ContentLocaleResolver.isEnglish(locale)
            ? 'Could not start — try again'
            : 'เริ่มไม่ได้ — ลองอีกครั้ง',
      );
    }
    return false;
  } catch (_) {
    ref.invalidate(userProfileProvider);
    if (!context.mounted) return false;
    _snack(context, ContentLocaleResolver.notEnoughBananasLabel(cost, locale));
    return false;
  }
}

void _snack(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
  );
}

Future<void> showInOnAtConfirmSheet(
  BuildContext context,
  WidgetRef ref, {
  required InOnAtTopic topic,
}) async {
  final started = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => InOnAtConfirmSheet(topic: topic),
  );
  if (started == true && context.mounted) {
    // Navigate using the caller, after the modal has closed.
    await context.push(InOnAtRoutes.learn(topic.id));
  }
}

class InOnAtConfirmSheet extends ConsumerStatefulWidget {
  const InOnAtConfirmSheet({super.key, required this.topic});

  final InOnAtTopic topic;

  @override
  ConsumerState<InOnAtConfirmSheet> createState() => _InOnAtConfirmSheetState();
}

class _InOnAtConfirmSheetState extends ConsumerState<InOnAtConfirmSheet> {
  bool _starting = false;

  Future<void> _play() async {
    if (_starting) return;
    setState(() => _starting = true);
    final started = await startInOnAtPlay(
      context: context,
      ref: ref,
      topicId: widget.topic.id,
    );
    if (!mounted) return;
    setState(() => _starting = false);
    if (!started) return;
    // Every round opens with the triangle explainer.
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final profile = ref.watch(homeProfileProvider);
    const cost = InOnAtContent.bananaCost;
    final affordable = watchCanAffordBananas(ref, profile.bananaBalance, cost);
    final canPlay = affordable && !_starting;

    return MinigamePlayConfirmSheet(
      gameName: 'In / On / At',
      gameIconAsset: InOnAtContent.gameIconAsset,
      gameEmoji: '🔻',
      topicTitle: widget.topic.titleFor(english: en),
      // The next screen already explains how to play.
      blurb: '',
      questionsLabel: en
          ? '${InOnAtContent.dealCount} questions · About 2 minutes'
          : '${InOnAtContent.dealCount} ข้อ · ประมาณ 2 นาที',
      playLabel: _starting
          ? (en ? 'Starting…' : 'กำลังเริ่ม…')
          : (en ? 'Start practice' : 'เริ่มฝึก'),
      cost: cost,
      canPlay: canPlay,
      insufficientBananas: !affordable && !_starting,
      onPlay: canPlay ? _play : null,
      english: en,
    );
  }
}
