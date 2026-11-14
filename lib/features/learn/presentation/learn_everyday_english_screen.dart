import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../subscription/subscription_access.dart';
import '../learn_navigation.dart';
import 'widgets/everyday_english_course_card.dart';

class LearnEverydayEnglishScreen extends ConsumerWidget {
  const LearnEverydayEnglishScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final profile = ref.watch(homeProfileProvider);
    final progress = ref.watch(lessonProgressProvider).valueOrNull;
    final showBanana = !ref.watch(effectiveSubscriptionProvider).isProMax;
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;

    return PopScope(
      canPop: learnOverlayCanPop(context),
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        leaveLearnChapter(context);
      },
      child: Scaffold(
        backgroundColor: AppColors.creamBackground,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.sm,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => leaveLearnChapter(context),
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.white,
                        foregroundColor: AppColors.charcoal,
                        minimumSize: const Size(40, 40),
                        shape: const CircleBorder(
                          side: BorderSide(color: AppColors.cardBorder),
                        ),
                      ),
                      icon: const Icon(Icons.arrow_back_rounded, size: 22),
                    ),
                    const Spacer(),
                    if (showBanana)
                      _BananaPill(balance: profile.bananaBalance),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    AppSpacing.xxl,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        ContentLocaleResolver.learnChapterEverydayEnglish(
                          locale,
                        ),
                        style: textStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: AppColors.charcoal,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        ContentLocaleResolver.learnEverydayEnglishSubtitle(
                          locale,
                        ),
                        style: textStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: AppColors.mutedGray,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      EverydayEnglishCourseCard(
                        locale: locale,
                        progress: progress,
                      ),
                    ],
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

class _BananaPill extends StatelessWidget {
  const _BananaPill({required this.balance});

  final int balance;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/images/home/banana_icon.webp',
            height: 28,
            width: 28,
            errorBuilder: (_, __, ___) => Text('🍌', style: AppTheme.emoji(22)),
          ),
          const SizedBox(width: 6),
          Text(
            '$balance',
            style: AppTheme.latin(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.charcoal,
            ),
          ),
        ],
      ),
    );
  }
}
