import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/widgets/minigame_play_confirm_sheet.dart';
import '../../../minigames/domain/minigame_play_intro.dart';
import '../../../minigames/minigame_play_start.dart';
import '../../domain/say_it_pools.dart';
import '../../domain/say_it_topics.dart';
import '../../../subscription/subscription_access.dart';

Future<void> showSayItTopicConfirmSheet(
  BuildContext context,
  WidgetRef ref, {
  required SayItTopic topic,
  bool fromFoundation = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) => SayItTopicConfirmSheet(
      topic: topic,
      fromFoundation: fromFoundation,
    ),
  );
}

class SayItTopicConfirmSheet extends ConsumerStatefulWidget {
  const SayItTopicConfirmSheet({
    super.key,
    required this.topic,
    this.fromFoundation = false,
  });

  final SayItTopic topic;
  final bool fromFoundation;

  @override
  ConsumerState<SayItTopicConfirmSheet> createState() =>
      _SayItTopicConfirmSheetState();
}

class _SayItTopicConfirmSheetState
    extends ConsumerState<SayItTopicConfirmSheet> {
  bool _starting = false;

  Future<void> _play() async {
    if (_starting) return;

    final cost = SayItTopics.bananaCost;
    setState(() => _starting = true);
    final started = await startMinigamePlay(
      context: context,
      ref: ref,
      kind: MinigamePlayKind.sayIt,
      itemId: widget.topic.id,
      cost: cost,
      fromHub: !widget.fromFoundation,
    );
    if (!mounted) return;
    setState(() => _starting = false);
    if (!started) return;

    Navigator.of(context).pop();
    final from = widget.fromFoundation ? '?from=foundation' : '';
    context.push('/games/say-it-in-english/${widget.topic.id}$from');
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final profile = ref.watch(homeProfileProvider);
    final cost = SayItTopics.bananaCost;
    final canPlay = watchCanAffordBananas(ref, profile.bananaBalance, cost) && !_starting;
    final topic = widget.topic;

    return MinigamePlayConfirmSheet(
      gameName: MinigameConfirmCopy.sayItGameName(locale),
      gameIconAsset: 'assets/images/say_it_in_english/game_icon.webp',
      gameEmoji: '🎙️',
      topicTitle: topic.titleFor(english: en),
      blurb: MinigameConfirmCopy.sayItBlurb(locale),
      questionsLabel: ContentLocaleResolver.sayItQuestionsCount(
        locale,
        SayItPools.dealCount,
      ),
      playLabel: ContentLocaleResolver.sayItPlayCta(locale),
      cost: cost,
      canPlay: canPlay,
      insufficientBananas: !watchCanAffordBananas(ref, profile.bananaBalance, cost) && !_starting,
      onPlay: canPlay ? _play : null,
      english: en,
    );
  }
}
