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
import 'in_on_at_start.dart';
import 'widgets/in_on_at_triangle.dart';

/// Triangle explainer. Shown before the first round of a topic, and before
/// "Play again" from the result screen. [preview] = opened from the sheet's
/// "see the triangle again" (no round was paid for, so it returns).
class InOnAtLearnScreen extends ConsumerWidget {
  const InOnAtLearnScreen({
    super.key,
    required this.topicId,
    this.preview = false,
  });

  final String topicId;
  final bool preview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final topic = InOnAtContent.topicById(topicId);
    final copy = InOnAtTierCopy.forTopic(topicId);

    void close() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(InOnAtRoutes.hub);
      }
    }

    Future<void> go() async {
      if (preview) {
        close();
        return;
      }
      await ref.read(inOnAtProgressProvider.notifier).markIntroSeen(topicId);
      if (!context.mounted) return;
      context.pushReplacement(InOnAtRoutes.play(topicId));
    }

    final exceptionStyle = AppTheme.latin(
      fontSize: 14,
      fontWeight: FontWeight.w700,
      color: InOnAtColors.navy,
    );

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: close,
                  tooltip: en ? 'Back' : 'กลับ',
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    size: 26,
                    color: InOnAtColors.navy,
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: AppSpacing.sm),
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: AppColors.cardBorder),
                          ),
                          child: Text(
                            topic == null
                                ? 'IN · ON · AT'
                                : '${topic.titleTh}  ${topic.titleEn}',
                            style: AppTheme.thai(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: InOnAtColors.navy,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'ยิ่งกว้าง ยิ่งอยู่บน',
                        textAlign: TextAlign.center,
                        style: AppTheme.thai(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: InOnAtColors.navy,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        copy.leadTh,
                        textAlign: TextAlign.center,
                        style: AppTheme.thai(
                          fontSize: 15,
                          color: AppColors.mutedGray,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Container(
                        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Column(
                          children: [
                            InOnAtTriangle(
                              copy: copy,
                              tierHeight: 104,
                              gap: 6,
                              atCategoryBelow: true,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final ex in copy.examples)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: InOnAtColors.fill(
                                        ex.split(' ').first,
                                      ).withValues(alpha: 0.22),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      ex,
                                      style: AppTheme.latin(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: InOnAtColors.navy,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF6DA),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text.rich(
                          TextSpan(
                            style: AppTheme.thai(
                              fontSize: 14,
                              color: AppColors.textBody,
                            ),
                            children: [
                              const TextSpan(text: 'ข้อยกเว้น  '),
                              TextSpan(
                                text: copy.exceptionA,
                                style: exceptionStyle,
                              ),
                              const TextSpan(text: '  แต่  '),
                              TextSpan(
                                text: copy.exceptionB,
                                style: exceptionStyle,
                              ),
                            ],
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                height: 56,
                child: ElevatedButton(
                  onPressed: go,
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: AppColors.bananaYellow,
                    foregroundColor: AppColors.charcoal,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  child: Text(
                    preview
                        ? (en ? 'Got it' : 'เข้าใจแล้ว')
                        : (en ? 'Got it, let’s go' : 'เข้าใจแล้ว ไปเลย'),
                    style: AppTheme.thai(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.charcoal,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
