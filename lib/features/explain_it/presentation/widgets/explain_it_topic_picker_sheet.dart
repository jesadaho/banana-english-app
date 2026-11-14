import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/explain_it_progress.dart';
import '../../domain/explain_it_topics.dart';
import 'explain_it_topic_confirm_sheet.dart';

Future<void> showExplainItTopicPickerSheet(
  BuildContext context,
  WidgetRef ref, {
  required List<ExplainItTopic> topics,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) => ExplainItTopicPickerSheet(topics: topics),
  );
}

class ExplainItTopicPickerSheet extends ConsumerWidget {
  const ExplainItTopicPickerSheet({super.key, required this.topics});

  final List<ExplainItTopic> topics;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final discovered = ref.watch(explainItDiscoveredProvider);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.82;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.creamBackground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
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
          const SizedBox(height: AppSpacing.lg),
          Text(
            ContentLocaleResolver.explainItChooseTopic(locale),
            textAlign: TextAlign.center,
            style: textStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.charcoal,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            ContentLocaleResolver.explainItChooseTopicSubtitle(locale),
            textAlign: TextAlign.center,
            style: textStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.mutedGray,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Flexible(
            child: GridView.builder(
              shrinkWrap: true,
              itemCount: topics.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.15,
              ),
              itemBuilder: (context, index) {
                final topic = topics[index];
                return _TopicGridCard(
                  topic: topic,
                  english: en,
                  textStyle: textStyle,
                  locale: locale,
                  mastered: discovered[topic.id] ?? 0,
                  onTap: () {
                    Navigator.of(context).pop();
                    showExplainItTopicConfirmSheet(
                      context,
                      ref,
                      topic: topic,
                    );
                  },
                );
              },
            ),
          ),
        ],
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

class _TopicGridCard extends StatelessWidget {
  const _TopicGridCard({
    required this.topic,
    required this.english,
    required this.textStyle,
    required this.locale,
    required this.mastered,
    required this.onTap,
  });

  final ExplainItTopic topic;
  final bool english;
  final _TextStyleBuilder textStyle;
  final ContentLocale locale;
  final int mastered;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final difficultyColor = Color(
      ExplainItTopics.difficultyColorValue(topic.tier),
    );
    final difficultyLabel = ExplainItTopics.difficultyLabel(
      topic.tier,
      english: english,
    );

    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: topic.locked ? null : onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: difficultyColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  difficultyLabel,
                  style: textStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: difficultyColor,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                topic.emoji,
                style: AppTheme.emoji(28),
              ),
              const SizedBox(height: 6),
              Text(
                topic.titleFor(english: english),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.charcoal,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                ContentLocaleResolver.explainItMastered(
                  locale,
                  mastered,
                  topic.poolSize,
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
      ),
    );
  }
}
