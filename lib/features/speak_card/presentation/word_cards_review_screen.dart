import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../emoji_speak/domain/emoji_speak_endless_pools.dart';
import '../domain/speak_card_rules.dart';
import 'speak_card_play_screen.dart';
import 'speak_card_theme.dart';

/// `GET /mini-games/word-cards/:poolId/deal` — every New Words + Emoji Speak
/// word of a learning-path chapter.
final wordCardsReviewItemsProvider =
    FutureProvider.autoDispose.family<List<EndlessItem>, String>(
  (ref, poolId) async {
    final response = await ref
        .read(dioProvider)
        .get<Map<String, dynamic>>('/mini-games/word-cards/$poolId/deal');
    return [
      for (final raw in response.data?['items'] as List<dynamic>? ?? const [])
        if (raw is Map<String, dynamic>)
          EndlessItem(
            emoji: raw['emoji'] as String? ?? '',
            answer: raw['answer'] as String? ?? '',
            meaningTh: raw['meaningTh'] as String? ?? '',
            acceptedAnswers: [
              for (final a in raw['acceptedAnswers'] as List<dynamic>? ?? const [])
                a.toString(),
            ],
          ),
    ].where((i) => i.emoji.isNotEmpty && i.answer.isNotEmpty).toList();
  },
);

/// Learning-path Word Cards node: load the chapter's words, then play.
class WordCardsReviewScreen extends ConsumerWidget {
  const WordCardsReviewScreen({super.key, required this.poolId});

  final String poolId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final items = ref.watch(wordCardsReviewItemsProvider(poolId));
    return items.when(
      data: (list) => list.length < 3
          ? _Message(
              locale: locale,
              text: ContentLocaleResolver.wordCardsReviewEmpty(locale),
              onRetry: null,
            )
          : SpeakCardPlayScreen(
              mode: SpeakCardMode.classic,
              items: list,
              reviewPoolId: poolId,
            ),
      loading: () => const Scaffold(
        backgroundColor: SpeakCardColors.previewBg,
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (_, __) => _Message(
        locale: locale,
        text: ContentLocaleResolver.wordCardsReviewLoadError(locale),
        onRetry: () => ref.invalidate(wordCardsReviewItemsProvider(poolId)),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.locale,
    required this.text,
    required this.onRetry,
  });

  final ContentLocale locale;
  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final textStyle = ContentLocaleResolver.isEnglish(locale)
        ? AppTheme.latin
        : AppTheme.thai;
    return Scaffold(
      backgroundColor: SpeakCardColors.previewBg,
      appBar: AppBar(
        backgroundColor: SpeakCardColors.previewBg,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/train'),
        ),
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              style: textStyle(fontSize: 16, color: AppColors.mutedGray),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              FilledButton(
                onPressed: onRetry,
                style: FilledButton.styleFrom(
                  backgroundColor: SpeakCardColors.primary,
                ),
                child: Text(
                  ContentLocaleResolver.wordCardsRetry(locale),
                  style: textStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
