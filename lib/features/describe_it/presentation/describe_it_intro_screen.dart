import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/currency_chip_row.dart';
import '../../learn/learn_navigation.dart';
import '../../main_shell/presentation/main_tab_currency.dart';
import '../data/describe_it_providers.dart';
import '../domain/describe_it_pools.dart';
import '../domain/describe_it_progress.dart';
import '../domain/describe_it_topics.dart';
import 'widgets/describe_it_topic_confirm_sheet.dart';

/// Games hub for See & Say — pick a picture pack.
class DescribeItIntroScreen extends ConsumerWidget {
  const DescribeItIntroScreen({super.key});

  static const _titleNavy = Color(0xFF1E3A5F);

  void _onTopicTap(
    BuildContext context,
    WidgetRef ref,
    ContentLocale locale,
    DescribeItTopic topic,
  ) {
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
    showDescribeItTopicConfirmSheet(context, ref, topic: topic);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final profile = ref.watch(homeProfileProvider);
    final perfect = ref.watch(describeItPerfectProvider);
    final played = ref.watch(describeItPlayedProvider);
    final poolsAsync = ref.watch(describeItPoolsProvider);

    return poolsAsync.when(
      loading: () => const Scaffold(
        backgroundColor: AppColors.creamBackground,
        body: SafeArea(child: Center(child: CircularProgressIndicator())),
      ),
      error: (_, __) => _buildBody(
        context: context,
        ref: ref,
        locale: locale,
        en: en,
        textStyle: textStyle,
        bananaBalance: profile.bananaBalance,
        perfect: perfect,
        played: played,
        topics: DescribeItTopics.all,
      ),
      data: (topics) => _buildBody(
        context: context,
        ref: ref,
        locale: locale,
        en: en,
        textStyle: textStyle,
        bananaBalance: profile.bananaBalance,
        perfect: perfect,
        played: played,
        topics: topics.isEmpty ? DescribeItTopics.all : topics,
      ),
    );
  }

  Widget _buildBody({
    required BuildContext context,
    required WidgetRef ref,
    required ContentLocale locale,
    required bool en,
    required _TextStyleBuilder textStyle,
    required int bananaBalance,
    required Set<String> perfect,
    required Set<String> played,
    required List<DescribeItTopic> topics,
  }) {
    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.md + AppSpacing.sm - 10,
              ),
              child: _GameHubHeader(
                title: 'SEE & SAY',
                titleColor: _titleNavy,
                textStyle: textStyle,
                leading: Image.asset(
                  DescribeItPools.iconAsset,
                  width: 28,
                  height: 28,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) =>
                      Text(DescribeItPools.emoji, style: AppTheme.emoji(22)),
                ),
                bananaBalance: bananaBalance,
                onBananaTap: () => openMainTabBananaSheet(context),
                onBack: () {
                  if (learnOverlayCanPop(context)) {
                    context.pop();
                  } else {
                    context.go('/games');
                  }
                },
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.charcoal.withValues(alpha: 0.10),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: AspectRatio(
                          aspectRatio: 1024 / 392,
                          child: Image.asset(
                            DescribeItPools.headerBannerAsset,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            filterQuality: FilterQuality.medium,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.lg,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          ContentLocaleResolver.sayItChooseTopic(locale),
                          textAlign: TextAlign.center,
                          style: textStyle(
                            fontSize: 13,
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
                            textStyle: textStyle,
                            locale: locale,
                            showStar: perfect.contains(topics[i].id),
                            showNew: topics[i].isNew &&
                                !played.contains(topics[i].id),
                            onTap: () => _onTopicTap(
                              context,
                              ref,
                              locale,
                              topics[i],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

typedef _TextStyleBuilder = TextStyle Function({
  double? fontSize,
  FontWeight? fontWeight,
  Color? color,
  double? height,
});

class _GameHubHeader extends StatelessWidget {
  const _GameHubHeader({
    required this.title,
    required this.titleColor,
    required this.textStyle,
    required this.leading,
    required this.bananaBalance,
    required this.onBananaTap,
    required this.onBack,
  });

  final String title;
  final Color titleColor;
  final _TextStyleBuilder textStyle;
  final Widget leading;
  final int bananaBalance;
  final VoidCallback onBananaTap;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Row(
            children: [
              _HeaderBackButton(onTap: onBack),
              const Spacer(),
              CurrencyChip(
                leading: Image.asset(
                  'assets/images/home/banana_icon.webp',
                  height: 22,
                  width: 22,
                  errorBuilder: (_, __, ___) =>
                      Text('🍌', style: AppTheme.emoji(18)),
                ),
                label: '$bananaBalance',
                onTap: onBananaTap,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 56),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                leading,
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: titleColor,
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

class _HeaderBackButton extends StatelessWidget {
  const _HeaderBackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      style: IconButton.styleFrom(
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.charcoal,
        minimumSize: const Size(40, 40),
        maximumSize: const Size(40, 40),
        padding: EdgeInsets.zero,
        shape: const CircleBorder(
          side: BorderSide(color: AppColors.cardBorder),
        ),
      ),
      icon: const Icon(Icons.arrow_back_rounded, size: 22),
    );
  }
}

class _TopicCard extends StatelessWidget {
  const _TopicCard({
    required this.topic,
    required this.english,
    required this.textStyle,
    required this.locale,
    required this.showStar,
    required this.showNew,
    required this.onTap,
  });

  final DescribeItTopic topic;
  final bool english;
  final _TextStyleBuilder textStyle;
  final ContentLocale locale;
  final bool showStar;
  final bool showNew;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Color(topic.accentColor);
    final locked = topic.locked;

    final card = Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardBorder),
            boxShadow: [
              BoxShadow(
                color: AppColors.charcoal.withValues(alpha: 0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: locked ? 0.12 : 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(topic.emoji, style: AppTheme.emoji(27)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            topic.titleFor(english: english),
                            style: textStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: locked
                                  ? AppColors.mutedGray
                                  : AppColors.charcoal,
                            ),
                          ),
                        ),
                        if (showNew && !locked)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF2ECC71),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              ContentLocaleResolver.sayItNewBadge(locale),
                              style: AppTheme.latin(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: AppColors.white,
                              ),
                            ),
                          ),
                        if (locked)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8E0D4),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.lock_rounded,
                                  size: 12,
                                  color: AppColors.mutedGray,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  ContentLocaleResolver.sayItLockedBadge(
                                    locale,
                                  ),
                                  style: textStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.mutedGray,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      ContentLocaleResolver.sayItDiscovered(
                        locale,
                        0,
                        topic.poolSize,
                        showStar: showStar,
                      ),
                      style: textStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.mutedGray,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F0E8),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 22,
                  color: locked ? AppColors.mutedGray : AppColors.charcoal,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (!locked) return card;

    return ColorFiltered(
      colorFilter: const ColorFilter.matrix(<double>[
        0.2126,
        0.7152,
        0.0722,
        0,
        0,
        0.2126,
        0.7152,
        0.0722,
        0,
        0,
        0.2126,
        0.7152,
        0.0722,
        0,
        0,
        0,
        0,
        0,
        1,
        0,
      ]),
      child: Opacity(opacity: 0.85, child: card),
    );
  }
}
