import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../data/say_it_providers.dart';
import '../domain/say_it_progress.dart';
import '../domain/say_it_topics.dart';
import 'widgets/say_it_topic_confirm_sheet.dart';

abstract final class _Colors {
  static const background = Color(0xFFF3F7FD);
  static const navy = Color(0xFF1E3A5F);
  static const blue = Color(0xFF3879D7);
  static const track = Color(0xFFE5EEF9);
}

/// Topic hub: localized hero, illustrated packs and discovered-phrase progress.
class SayItIntroScreen extends ConsumerWidget {
  const SayItIntroScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final english = ContentLocaleResolver.isEnglish(locale);
    final style = english ? AppTheme.latin : AppTheme.thai;
    final discovered = ref.watch(sayItDiscoveredProvider);
    final perfect = ref.watch(sayItPerfectProvider);
    final topicsAsync = ref.watch(sayItTopicsProvider);

    void openTopic(SayItTopic topic) {
      if (topic.locked) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ContentLocaleResolver.sayItTopicLocked(locale)),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 1),
          ),
        );
        return;
      }
      showSayItTopicConfirmSheet(context, ref, topic: topic);
    }

    Widget packs(List<SayItTopic> topics) => ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        _Hero(english: english),
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 24, 2, 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  english ? 'Everyday phrases' : 'วลีในชีวิตประจำวัน',
                  style: style(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: _Colors.navy,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                english ? '${topics.length} topics' : '${topics.length} หมวด',
                style: style(fontSize: 12, color: AppColors.mutedGray),
              ),
            ],
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = 12.0;
            final columns =
                constraints.maxWidth < 300 ||
                    MediaQuery.textScalerOf(context).scale(14) > 20
                ? 1
                : 2;
            final width =
                (constraints.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final topic in topics)
                  SizedBox(
                    width: width,
                    child: _TopicCard(
                      topic: topic,
                      english: english,
                      discovered: discovered[topic.id] ?? 0,
                      perfect: perfect.contains(topic.id),
                      onTap: () => openTopic(topic),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );

    return Scaffold(
      backgroundColor: _Colors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () =>
                        context.canPop() ? context.pop() : context.go('/games'),
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      size: 26,
                      color: _Colors.navy,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      ContentLocaleResolver.navGames(locale),
                      textAlign: TextAlign.center,
                      style: style(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: _Colors.navy,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Expanded(
              child: topicsAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: _Colors.blue),
                ),
                error: (_, __) => packs(SayItTopics.all),
                data: packs,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.english});
  final bool english;

  @override
  Widget build(BuildContext context) {
    final style = english ? AppTheme.latin : AppTheme.thai;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF629CEB), _Colors.blue, Color(0xFF2860BA)],
        ),
        boxShadow: [
          BoxShadow(
            color: _Colors.blue.withValues(alpha: 0.18),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Say It',
                  style: AppTheme.latin(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                Text(
                  'IN ENGLISH',
                  style: AppTheme.latin(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFDDEBFF),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  english
                      ? 'Read Thai. Say it in English.'
                      : 'เห็นภาษาไทย\nแล้วพูดเป็นอังกฤษ',
                  style: style(fontSize: 14, height: 1.5, color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Image.asset(
            'assets/images/say_it_in_english/hero_v2.png',
            width: 112,
            height: 120,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          ),
        ],
      ),
    );
  }
}

class _TopicCard extends StatelessWidget {
  const _TopicCard({
    required this.topic,
    required this.english,
    required this.discovered,
    required this.perfect,
    required this.onTap,
  });
  final SayItTopic topic;
  final bool english;
  final int discovered;
  final bool perfect;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = english ? AppTheme.latin : AppTheme.thai;
    final total = topic.poolSize < 0 ? 0 : topic.poolSize;
    final count = discovered.clamp(0, total);
    final fraction = total == 0 ? 0.0 : count / total;
    final progressLabel = english
        ? 'Seen $count/$total phrases'
        : 'เจอแล้ว $count/$total วลี';
    const illustratedTopics = {
      'directions',
      'time_expressions',
      'where',
      'every_any',
      'reactions_expressions',
      'thats',
      'what',
      'who',
      'when',
      'why',
      'tion',
      'port',
    };
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Opacity(
            opacity: topic.locked ? 0.55 : 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (illustratedTopics.contains(topic.id))
                      Image.asset(
                        'assets/images/say_it_in_english/pack_${topic.id}_v2.png',
                        width: 52,
                        height: 52,
                        fit: BoxFit.contain,
                        excludeFromSemantics: true,
                      )
                    else
                      SizedBox(
                        width: 52,
                        height: 52,
                        child: Center(
                          child: Text(topic.emoji, style: AppTheme.emoji(32)),
                        ),
                      ),
                    const Spacer(),
                    if (perfect && !topic.locked) ...[
                      Tooltip(
                        message: english
                            ? 'Perfect round achieved'
                            : 'เคยตอบถูกครบทั้งรอบ',
                        child: const Icon(
                          Icons.star_rounded,
                          color: Color(0xFFE8AD18),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 4),
                    ],
                    Icon(
                      topic.locked
                          ? Icons.lock_outline_rounded
                          : Icons.chevron_right_rounded,
                      size: 20,
                      color: AppColors.mutedGray,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: MediaQuery.textScalerOf(context).scale(14) * 2.8,
                  child: Text(
                    topic.titleFor(english: english),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: style(
                      fontSize: 14,
                      height: 1.4,
                      fontWeight: FontWeight.w800,
                      color: _Colors.navy,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  progressLabel,
                  style: style(fontSize: 11, color: AppColors.mutedGray),
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: fraction,
                  minHeight: 5,
                  borderRadius: BorderRadius.circular(99),
                  color: _Colors.blue,
                  backgroundColor: _Colors.track,
                  semanticsLabel: progressLabel,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
