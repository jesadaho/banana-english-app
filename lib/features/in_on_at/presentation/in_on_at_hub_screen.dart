import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../data/in_on_at_repository.dart';
import '../domain/in_on_at_content.dart';
import '../domain/in_on_at_item.dart';
import 'in_on_at_start.dart';
import 'widgets/in_on_at_triangle.dart';

/// Games tab → in · on · at: pick Time / Place / Mix.
class InOnAtHubScreen extends ConsumerWidget {
  const InOnAtHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final progress = ref.watch(inOnAtProgressProvider);
    final topics =
        ref.watch(inOnAtTopicsProvider).valueOrNull ?? InOnAtContent.topics;

    void onTap(InOnAtTopic topic) {
      if (!progress.isUnlocked(topic)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              en ? 'Finish Time and Place first' : 'เล่นจบเวลาและสถานที่ก่อนนะ',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      showInOnAtConfirmSheet(context, ref, topic: topic);
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FC),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
                      color: InOnAtColors.navy,
                      size: 26,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      ContentLocaleResolver.navGames(locale),
                      textAlign: TextAlign.center,
                      style: (en ? AppTheme.latin : AppTheme.thai)(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: InOnAtColors.navy,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.xxl,
                ),
                children: [
                  _Banner(english: en),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    en ? 'Choose a topic' : 'เลือกหมวดฝึก',
                    style: (en ? AppTheme.latin : AppTheme.thai)(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.mutedGray,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  for (var i = 0; i < topics.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    _TopicCard(
                      topic: topics[i],
                      english: en,
                      locked: !progress.isUnlocked(topics[i]),
                      discovered: progress.discoveredCount(topics[i].id),
                      onTap: () => onTap(topics[i]),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.english});
  final bool english;

  @override
  Widget build(BuildContext context) {
    final style = english ? AppTheme.latin : AppTheme.thai;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF345D87), InOnAtColors.navy],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: InOnAtColors.navy.withValues(alpha: 0.16),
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
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'IN · ON · AT',
                    style: AppTheme.latin(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  english ? 'Small words. Big difference.' : 'จำง่าย ใช้เป็น',
                  style: style(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  english
                      ? 'Practise talking about time and places'
                      : 'ฝึกใช้กับเวลาและสถานที่',
                  style: style(
                    fontSize: 13,
                    height: 1.5,
                    color: const Color(0xFFDDEAF7),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Image.asset(
            'assets/images/in_on_at/hero_triangle_v2.png',
            width: 104,
            height: 116,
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
    required this.locked,
    required this.discovered,
    required this.onTap,
  });
  final InOnAtTopic topic;
  final bool english;
  final bool locked;
  final int discovered;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = english ? AppTheme.latin : AppTheme.thai;
    final total = topic.poolSize < 0 ? 0 : topic.poolSize;
    final count = discovered.clamp(0, total);
    final progress = total == 0 ? 0.0 : count / total;
    final asset = switch (topic.id) {
      InOnAtContent.time => 'time',
      InOnAtContent.place => 'place',
      _ => 'mix',
    };
    final status = locked
        ? (english
              ? 'Finish Time and Place to unlock'
              : 'เล่นจบเวลาและสถานที่เพื่อปลดล็อก')
        : (english ? 'Seen $count / $total' : 'เจอแล้ว $count / $total');
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Opacity(
                opacity: locked ? 0.5 : 1,
                child: Image.asset(
                  'assets/images/in_on_at/pack_${asset}_v2.png',
                  width: 58,
                  height: 58,
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      english ? topic.titleEn : topic.titleTh,
                      style: style(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: locked ? AppColors.mutedGray : InOnAtColors.navy,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      status,
                      style: style(fontSize: 12, color: AppColors.mutedGray),
                    ),
                    if (!locked) ...[
                      const SizedBox(height: 10),
                      LinearProgressIndicator(
                        value: progress,
                        minHeight: 5,
                        borderRadius: BorderRadius.circular(99),
                        color: const Color(0xFF559CCB),
                        backgroundColor: const Color(0xFFEAF0F7),
                        semanticsLabel: status,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(
                locked
                    ? Icons.lock_outline_rounded
                    : Icons.chevron_right_rounded,
                size: 21,
                color: AppColors.mutedGray,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
