import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/widgets/minigame_play_confirm_sheet.dart';
import '../../../minigames/domain/minigame_play_intro.dart';
import '../../../minigames/minigame_play_start.dart';
import '../../domain/describe_it_pools.dart';
import '../../domain/describe_it_progress.dart';
import '../../domain/describe_it_topics.dart';
import 'describe_it_deal_prep.dart';
import '../../../subscription/subscription_access.dart';

Future<void> showDescribeItTopicConfirmSheet(
  BuildContext context,
  WidgetRef ref, {
  required DescribeItTopic topic,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) => DescribeItTopicConfirmSheet(topic: topic),
  );
}

class DescribeItTopicConfirmSheet extends ConsumerStatefulWidget {
  const DescribeItTopicConfirmSheet({super.key, required this.topic});

  final DescribeItTopic topic;

  @override
  ConsumerState<DescribeItTopicConfirmSheet> createState() =>
      _DescribeItTopicConfirmSheetState();
}

class _DescribeItTopicConfirmSheetState
    extends ConsumerState<DescribeItTopicConfirmSheet>
    with DescribeItDealPrep<DescribeItTopicConfirmSheet> {
  bool _starting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(prepareDescribeItDeal(widget.topic.id));
    });
  }

  int get _cost => DescribeItPools.bananaCost;

  Future<void> _play() async {
    if (_starting) return;

    final cost = _cost;
    setState(() => _starting = true);
    final started = await startMinigamePlay(
      context: context,
      ref: ref,
      kind: MinigamePlayKind.describeIt,
      itemId: widget.topic.id,
      cost: cost,
      fromHub: true,
    );
    if (!mounted) return;
    setState(() => _starting = false);
    if (!started) return;

    await ref
        .read(describeItPlayedProvider.notifier)
        .markPlayed(poolId: widget.topic.id);

    if (!mounted) return;
    Navigator.of(context).pop();
    context.push('/games/describe-it/${widget.topic.id}');
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final profile = ref.watch(homeProfileProvider);
    final cost = _cost;
    final canPlay = watchCanAffordBananas(ref, profile.bananaBalance, cost) && dealPrepDone && !_starting;
    final topic = widget.topic;

    return MinigamePlayConfirmSheet(
      gameName: MinigameConfirmCopy.describeItGameName(locale),
      gameIconAsset: DescribeItPools.iconAsset,
      gameEmoji: DescribeItPools.emoji,
      topicTitle: topic.titleFor(english: en),
      blurb: MinigameConfirmCopy.describeItBlurb(locale),
      questionsLabel: ContentLocaleResolver.sayItQuestionsCount(
        locale,
        DescribeItPools.dealCountFor(topic.id),
      ),
      playLabel: ContentLocaleResolver.sayItPlayCta(locale),
      cost: cost,
      canPlay: canPlay,
      insufficientBananas: !watchCanAffordBananas(ref, profile.bananaBalance, cost) && !_starting,
      onPlay: canPlay ? _play : null,
      english: en,
      aboveButton: dealPrepDone
          ? null
          : DescribeItDealPrepProgress(
              loaded: dealPrepLoaded,
              total: dealPrepTotal,
              failed: dealPrepFailed,
              english: en,
              onRetry: () => unawaited(prepareDescribeItDeal(topic.id)),
            ),
    );
  }
}
