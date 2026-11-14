import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/game_leaderboard.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../domain/entities/entities.dart';
import '../../events/presentation/event_leaderboard_tabs.dart';
import '../data/word_cards_leaderboard.dart';
import 'speak_card_theme.dart';

Future<void> showWordCardsLeaderboardSheet(
  BuildContext context, {
  bool initialEvent = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => WordCardsLeaderboardSheet(initialEvent: initialEvent),
  );
}

class WordCardsLeaderboardSheet extends ConsumerWidget {
  const WordCardsLeaderboardSheet({super.key, this.initialEvent = false});

  final bool initialEvent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        16 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.creamBackground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.cardBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            WordCardsLeaderboardCard(
              locale: locale,
              english: en,
              initialEvent: initialEvent,
            ),
          ],
        ),
      ),
    );
  }
}

class WordCardsLeaderboardCard extends ConsumerWidget {
  const WordCardsLeaderboardCard({
    super.key,
    required this.locale,
    required this.english,
    this.initialEvent = false,
  });

  final ContentLocale locale;
  final bool english;
  final bool initialEvent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textStyle = english ? AppTheme.latin : AppTheme.thai;
    final boardAsync = ref.watch(wordCardsLeaderboardProvider);
    final board = boardAsync.asData?.value;
    final top = board?.top ?? const <EmojiSpeakEndlessLeaderboardEntry>[];
    final me = board?.me;
    final youInTop = top.any((row) => row.isYou);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Text('🏆', style: TextStyle(fontSize: 16)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  ContentLocaleResolver.wordCardsLeaderboardTitle(locale),
                  style: textStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.headingBrown,
                  ),
                ),
              ),
              Text(
                ContentLocaleResolver.wordCardsLeaderboardDemo(locale),
                style: textStyle(fontSize: 11, color: AppColors.mutedGray),
              ),
            ],
          ),
          const SizedBox(height: 10),
          EventOrClassicBoard(
            english: english,
            eventLabel: english ? 'Event' : 'อีเวนต์',
            classicLabel: english ? 'All-time' : 'ตลอดกาล',
            initialEvent: initialEvent,
            eventTab: EventBoardList(
              gameKey: 'word_cards_endless',
              english: english,
              accent: SpeakCardColors.primary,
              textStyle: textStyle,
            ),
            classicTab: Column(
              children: [
                if (boardAsync.isLoading && board == null)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                else if (boardAsync.hasError && board == null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Column(
                      children: [
                        Text(
                          ContentLocaleResolver.wordCardsLeaderboardLoadError(
                            locale,
                          ),
                          textAlign: TextAlign.center,
                          style: textStyle(
                            fontSize: 13,
                            color: AppColors.mutedGray,
                          ),
                        ),
                        TextButton(
                          onPressed: () =>
                              ref.invalidate(wordCardsLeaderboardProvider),
                          child: Text(
                            ContentLocaleResolver.wordCardsRetry(locale),
                            style: textStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: SpeakCardColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else if (top.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      ContentLocaleResolver.wordCardsLeaderboardEmpty(locale),
                      textAlign: TextAlign.center,
                      style: textStyle(
                        fontSize: 13,
                        color: AppColors.mutedGray,
                      ),
                    ),
                  )
                else
                  for (final row in top)
                    GameLeaderboardRow(
                      name: row.name,
                      score: '${row.score}',
                      rank: row.rank,
                      avatar: row.isYou
                          ? const UserAvatar(
                              size: 32,
                              borderWidth: 1.5,
                              showShadow: false,
                              showMembershipFrame: true,
                            )
                          : GameLeaderboardAvatar(
                              avatarId: row.avatarId ?? 'bogy',
                              size: 32,
                              membership: row.subscriptionTier,
                            ),
                      textStyle: textStyle,
                      highlight: row.isYou,
                      accent: SpeakCardColors.primary,
                      youLabel: row.isYou,
                    ),
                if (!youInTop)
                  me != null
                      ? GameLeaderboardRow(
                          name: me.name,
                          score: '${me.score}',
                          rank: me.rank,
                          avatar: const UserAvatar(
                            size: 32,
                            borderWidth: 1.5,
                            showShadow: false,
                            showMembershipFrame: true,
                          ),
                          textStyle: textStyle,
                          highlight: true,
                          accent: SpeakCardColors.primary,
                          youLabel: true,
                        )
                      : Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            ContentLocaleResolver.wordCardsLeaderboardPlayHint(
                              locale,
                            ),
                            textAlign: TextAlign.center,
                            style: textStyle(
                              fontSize: 13,
                              color: AppColors.mutedGray,
                            ),
                          ),
                        ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
