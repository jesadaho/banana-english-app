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
import '../../../domain/entities/entities.dart' show SubscriptionTier;
import '../../home/presentation/widgets/out_of_bananas_sheet.dart';
import '../../membership/presentation/membership_routes.dart';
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

/// The topic a free learner started from the learning path. The topic's
/// learn / play / result routes sit behind [ProGameGate]; this lets that
/// one path round through (the Games tab stays Pro).
final inOnAtPathPassProvider = StateProvider<String?>((ref) => null);

/// Games tab: Banana Pro / Pro Max only. Path node: open to everyone.
bool inOnAtLockedFor(WidgetRef ref, String topicId, {bool fromPath = false}) {
  if (ref.read(effectiveSubscriptionProvider).tier != SubscriptionTier.free) {
    return false;
  }
  // Path nodes stay open for everyone for now (banana cost only) so a lock
  // can never block the learning path. Games tab / Mix stay Pro.
  // The free-round flag is still recorded, to switch back to "1 free round"
  // later: return the flag instead of false.
  if (fromPath && topicId != InOnAtContent.mix) return false;
  return true;
}

String _freeRoundKey(WidgetRef ref, String topicId) =>
    'in_on_at_free_round_${ref.read(anonymousUserIdProvider)}_$topicId';

/// Opens the Banana Pro paywall (page 08) for a locked in · on · at round.
void openInOnAtPaywall(BuildContext context, WidgetRef ref, String topicId) {
  unawaited(ref.read(analyticsServiceProvider).log(
    'in_on_at_locked',
    {'topic': topicId, 'screen': 'in_on_at'},
  ));
  // Sales page shows both Pro and Pro Max; preselect Pro to match the badge.
  unawaited(context.push(MembershipRoutes.plansFor(proMax: false)));
}

/// Charges bananas for one round (same pattern as `startMinigamePlay`).
/// Returns `true` when the caller may navigate into the game.
Future<bool> startInOnAtPlay({
  required BuildContext context,
  required WidgetRef ref,
  required String topicId,
  bool fromPath = false,
}) async {
  const cost = InOnAtContent.bananaCost;
  final locale = ref.read(contentLocaleProvider);
  final profile = ref.read(homeProfileProvider);

  if (inOnAtLockedFor(ref, topicId, fromPath: fromPath)) {
    openInOnAtPaywall(context, ref, topicId);
    return false;
  }

  if (!canAffordBananas(ref, profile.bananaBalance, cost)) {
    unawaited(showOutOfBananasSheet(context, cost: cost));
    return false;
  }

  try {
    await ref.read(inOnAtRepositoryProvider).startTopic(topicId);
    if (ref.read(effectiveSubscriptionProvider).tier == SubscriptionTier.free) {
      await ref.read(sharedPreferencesProvider).setBool(_freeRoundKey(ref, topicId), true);
    }
    final refreshed = await ref.refresh(userProfileProvider.future);
    await hydrateLocalProfileFromServer(
      ref.read(sharedPreferencesProvider),
      refreshed,
    );
    ref.read(inOnAtPathPassProvider.notifier).state = fromPath ? topicId : null;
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
  bool fromPath = false,
}) async {
  final started = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => InOnAtConfirmSheet(topic: topic, fromPath: fromPath),
  );
  if (started == true && context.mounted) {
    // Navigate using the caller, after the modal has closed.
    await context.push(InOnAtRoutes.learn(topic.id));
  }
}

class InOnAtConfirmSheet extends ConsumerStatefulWidget {
  const InOnAtConfirmSheet({super.key, required this.topic, this.fromPath = false});

  final InOnAtTopic topic;

  /// Opened from the learning path (free users get one trial round).
  final bool fromPath;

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
      fromPath: widget.fromPath,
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
    ref.watch(effectiveSubscriptionProvider);
    final locked = inOnAtLockedFor(ref, widget.topic.id, fromPath: widget.fromPath);
    final affordable = watchCanAffordBananas(ref, profile.bananaBalance, cost);
    final canPlay = (affordable || locked) && !_starting;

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
          : locked
              ? (en ? 'Unlock with Banana Pro' : 'ปลดล็อกด้วย Banana Pro')
              : (en ? 'Start practice' : 'เริ่มฝึก'),
      cost: cost,
      canPlay: canPlay,
      insufficientBananas: !affordable && !locked && !_starting,
      onPlay: !canPlay
          ? null
          : locked
              ? () {
                  final router = GoRouter.of(context);
                  unawaited(ref.read(analyticsServiceProvider).log(
                    'in_on_at_locked',
                    {'topic': widget.topic.id, 'screen': 'in_on_at'},
                  ));
                  Navigator.of(context).pop(false);
                  unawaited(router.push(MembershipRoutes.plansFor(proMax: false)));
                }
              : _play,
      english: en,
    );
  }
}
