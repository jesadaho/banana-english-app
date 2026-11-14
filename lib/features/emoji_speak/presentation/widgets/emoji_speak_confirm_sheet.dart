import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/widgets/minigame_play_confirm_sheet.dart';
import '../../../minigames/domain/minigame_play_intro.dart';
import '../../../minigames/minigame_play_start.dart';
import '../../domain/emoji_speak_economy.dart';
import '../../domain/emoji_speak_endless_rules.dart';
import '../../domain/emoji_speak_pools.dart';
import '../../../subscription/subscription_access.dart';

/// Bottom sheet before starting a Games-hub Emoji Speak pack (costs bananas).
Future<void> showFoundationEmojiSpeakConfirmSheet(
  BuildContext context,
  WidgetRef ref, {
  required String poolId,
  required String titleEn,
  required String titleTh,
  bool replacePlay = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) => EmojiSpeakConfirmSheet(
      poolId: poolId,
      titleEn: titleEn,
      titleTh: titleTh,
      replacePlay: replacePlay,
    ),
  );
}

/// Endless pool id: the API's hub start charges it like any pack.
const emojiSpeakEndlessPoolId = 'endless';

/// Same banana popup as packs, before an Emoji Speak Endless run.
Future<void> showEmojiSpeakEndlessConfirmSheet(
  BuildContext context,
  WidgetRef ref,
) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) => const EmojiSpeakConfirmSheet(
      poolId: emojiSpeakEndlessPoolId,
      titleEn: 'Endless',
      titleTh: 'โหมด Endless',
      endless: true,
    ),
  );
}

class EmojiSpeakConfirmSheet extends ConsumerStatefulWidget {
  const EmojiSpeakConfirmSheet({
    super.key,
    required this.poolId,
    required this.titleEn,
    required this.titleTh,
    this.replacePlay = false,
    this.endless = false,
  });

  final String poolId;
  final String titleEn;
  final String titleTh;
  final bool replacePlay;

  /// Endless run: no fixed question count, opens the endless screen.
  final bool endless;

  @override
  ConsumerState<EmojiSpeakConfirmSheet> createState() =>
      _EmojiSpeakConfirmSheetState();
}

class _EmojiSpeakConfirmSheetState
    extends ConsumerState<EmojiSpeakConfirmSheet> {
  bool _starting = false;

  int get _cost => EmojiSpeakEconomy.bananaCost;

  Future<void> _play() async {
    if (_starting) return;

    final cost = _cost;
    setState(() => _starting = true);
    final started = await startMinigamePlay(
      context: context,
      ref: ref,
      kind: MinigamePlayKind.emojiSpeak,
      itemId: widget.poolId,
      cost: cost,
      fromHub: true,
    );
    if (!mounted) return;
    setState(() => _starting = false);
    if (!started) return;

    Navigator.of(context).pop();
    final play = widget.endless
        ? '/games/emoji-speak/endless'
        : '/learn/emoji-speak/${widget.poolId}?from=world-map';
    if (widget.replacePlay) {
      context.go(play);
    } else {
      context.push(play);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final profile = ref.watch(homeProfileProvider);
    final cost = _cost;
    final canPlay = watchCanAffordBananas(ref, profile.bananaBalance, cost) && !_starting;
    final count = EmojiSpeakPools.dealCountFor(widget.poolId);

    return MinigamePlayConfirmSheet(
      gameName: MinigameConfirmCopy.emojiSpeakGameName(locale),
      gameIconAsset: 'assets/images/emoji_speak/game_icon.webp',
      gameEmoji: '😊',
      topicTitle: en ? widget.titleEn : widget.titleTh,
      blurb: MinigameConfirmCopy.emojiSpeakBlurb(locale),
      questionsLabel: widget.endless
          ? (en
              ? 'Endless · ${EmojiSpeakEndlessRules.startingLives} lives'
              : 'เล่นไม่จำกัด · ${EmojiSpeakEndlessRules.startingLives} ชีวิต')
          : ContentLocaleResolver.sayItQuestionsCount(locale, count),
      playLabel: ContentLocaleResolver.sayItPlayCta(locale),
      cost: cost,
      canPlay: canPlay,
      insufficientBananas: !watchCanAffordBananas(ref, profile.bananaBalance, cost) && !_starting,
      onPlay: canPlay ? _play : null,
      english: en,
    );
  }
}
