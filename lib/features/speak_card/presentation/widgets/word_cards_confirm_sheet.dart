import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/minigame_play_confirm_sheet.dart';
import '../../../home/presentation/widgets/out_of_bananas_sheet.dart';
import '../../../subscription/subscription_access.dart';
import '../../domain/speak_card_rules.dart';
import '../speak_card_routes.dart';

Future<void> showWordCardsConfirmSheet(
  BuildContext context,
  WidgetRef ref, {
  required SpeakCardPack pack,
  bool replacePlay = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => WordCardsConfirmSheet(
      pack: pack,
      replacePlay: replacePlay,
    ),
  );
}

class WordCardsConfirmSheet extends ConsumerStatefulWidget {
  const WordCardsConfirmSheet({
    super.key,
    required this.pack,
    this.replacePlay = false,
  });

  final SpeakCardPack pack;
  final bool replacePlay;

  @override
  ConsumerState<WordCardsConfirmSheet> createState() =>
      _WordCardsConfirmSheetState();
}

class _WordCardsConfirmSheetState extends ConsumerState<WordCardsConfirmSheet> {
  bool _starting = false;

  Future<void> _play() async {
    if (_starting) return;
    const cost = SpeakCardRules.bananaCost;
    final locale = ref.read(contentLocaleProvider);
    final profile = ref.read(homeProfileProvider);
    if (!canAffordBananas(ref, profile.bananaBalance, cost)) {
      await showOutOfBananasSheet(context, cost: cost);
      return;
    }

    setState(() => _starting = true);
    try {
      await ref.read(miniGameRepositoryProvider).startWordCardsPack(
            widget.pack.id,
            fromHub: true,
          );
      final refreshed = await ref.refresh(userProfileProvider.future);
      await hydrateLocalProfileFromServer(
        ref.read(sharedPreferencesProvider),
        refreshed,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _starting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ContentLocaleResolver.isEnglish(locale)
                ? 'Could not start — try again'
                : 'เริ่มไม่ได้ — ลองอีกครั้ง',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (!mounted) return;
    setState(() => _starting = false);
    Navigator.of(context).pop();
    final play = SpeakCardRoutes.classic(widget.pack.id);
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
    const cost = SpeakCardRules.bananaCost;
    final affordable = watchCanAffordBananas(ref, profile.bananaBalance, cost);
    final canPlay = affordable && !_starting;

    return MinigamePlayConfirmSheet(
      gameName: MinigameConfirmCopy.wordCardsGameName(locale),
      gameIconAsset: 'assets/images/speak_card/game_icon.webp',
      gameEmoji: '🃏',
      topicTitle: widget.pack.titleFor(english: en),
      blurb: MinigameConfirmCopy.wordCardsBlurb(locale),
      questionsLabel: en ? '6–7 rounds' : '6–7 รอบ',
      playLabel: ContentLocaleResolver.sayItPlayCta(locale),
      cost: cost,
      canPlay: canPlay,
      insufficientBananas: !affordable && !_starting,
      onPlay: canPlay ? _play : null,
      english: en,
    );
  }
}
