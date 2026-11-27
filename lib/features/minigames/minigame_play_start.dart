import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/analytics/user_error_feedback.dart';
import '../../core/config/content_locale.dart';
import '../../core/providers/app_providers.dart';
import '../../core/router/app_router.dart';
import '../describe_it/data/describe_it_providers.dart';
import '../say_it_in_english/data/say_it_providers.dart';
import '../say_it_in_english/domain/say_it_progress.dart';
import 'domain/minigame_play_intro.dart';
import '../home/presentation/widgets/out_of_bananas_sheet.dart';
import '../subscription/subscription_access.dart';

/// Charges bananas and records the start. Caller navigates on `true`.
Future<bool> startMinigamePlay({
  required BuildContext context,
  required WidgetRef ref,
  required MinigamePlayKind kind,
  required String itemId,
  required int cost,
  bool fromHub = false,
}) async {
  final locale = ref.read(contentLocaleProvider);
  final profile = ref.read(homeProfileProvider);

  if (!canAffordBananas(ref, profile.bananaBalance, cost)) {
    unawaited(showOutOfBananasSheet(context, cost: cost));
    return false;
  }

  try {
    switch (kind) {
      case MinigamePlayKind.sayIt:
        await ref
            .read(sayItRepositoryProvider)
            .startTopic(itemId, fromHub: fromHub);
        await ref
            .read(sayItPlayedProvider.notifier)
            .markPlayed(topicId: itemId);
      case MinigamePlayKind.emojiSpeak:
        await ref
            .read(miniGameRepositoryProvider)
            .startEmojiSpeakPack(itemId, fromHub: fromHub);
      case MinigamePlayKind.newWords:
        await ref.read(miniGameRepositoryProvider).startNewWordsPack(itemId);
      case MinigamePlayKind.describeIt:
        await ref
            .read(describeItRepositoryProvider)
            .startPool(itemId, fromHub: fromHub);
      case MinigamePlayKind.listenUp:
        await ref.read(miniGameRepositoryProvider).startListenUpPack(itemId);
      case MinigamePlayKind.listenDrill:
        await ref
            .read(dioProvider)
            .post<void>('/mini-games/listen-drill/$itemId/start');
      case MinigamePlayKind.timeHop:
        await ref.read(dioProvider).post<void>('/mini-games/time-hop/start');
    }
    // Pro Max spends 0 bananas — skip the blocking profile refresh that used
    // to flash ProGameGate white on the intro before push.
    if (!ref.read(effectiveSubscriptionProvider).isProMax) {
      try {
        final refreshed = await ref.refresh(userProfileProvider.future);
        await hydrateLocalProfileFromServer(
          ref.read(sharedPreferencesProvider),
          refreshed,
        );
      } catch (_) {
        // Charge already succeeded — open the game with a stale balance.
      }
    }
    return true;
  } on DioException catch (e) {
    ref.invalidate(userProfileProvider);
    if (!context.mounted) return false;
    if (e.response?.statusCode == 400) {
      _showPlayError(
        context,
        ContentLocaleResolver.notEnoughBananasLabel(cost, locale),
      );
    } else {
      showUserErrorSnackBar(
        context,
        source: 'minigame_start',
        message: _genericStartError(locale),
      );
    }
    return false;
  } catch (_) {
    ref.invalidate(userProfileProvider);
    if (!context.mounted) return false;
    showUserErrorSnackBar(
      context,
      source: 'minigame_start',
      message: _genericStartError(locale),
    );
    return false;
  }
}

String _genericStartError(ContentLocale locale) =>
    ContentLocaleResolver.isEnglish(locale)
        ? 'Could not start — try again'
        : 'เริ่มไม่ได้ — ลองอีกครั้ง';

void _showPlayError(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
  );
}
