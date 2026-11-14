import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/analytics/analytics_events.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_page_header.dart';
import '../../learn/domain/basics_lessons.dart';
import '../../learn/presentation/widgets/basics_continue_card.dart';
import 'widgets/home_hero_section.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(analyticsServiceProvider).log(AnalyticsEvents.homeViewed);
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(homeProfileProvider);
    final locale = ref.watch(contentLocaleProvider);
    final progress = ref.watch(lessonProgressProvider).valueOrNull;
    final currentLesson =
        progress == null ? null : BasicsLessons.currentLesson(progress);

    return ColoredBox(
      color: AppColors.creamBackground,
      child: SafeArea(
        child: RefreshIndicator(
          color: AppColors.bananaYellow,
          onRefresh: () async {
            ref.invalidate(streakProvider);
            ref.invalidate(userProfileProvider);
            ref.invalidate(lessonProgressProvider);
            await Future.wait([
              ref.read(streakProvider.future).catchError((_) => 0),
              ref.read(lessonProgressProvider.future),
            ]);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: AppPageHeaderMetrics.pagePaddingOf(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                HomeHeroSection(
                  userName: profile.userName,
                  bananaBalance: profile.bananaBalance,
                  bananaSeedBalance: profile.bananaSeedBalance,
                ),
                if (currentLesson != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  BasicsContinueSection(
                    lesson: currentLesson,
                    locale: locale,
                    onContinue: () {
                      ref.read(analyticsServiceProvider).log(
                        AnalyticsEvents.lessonCardClicked,
                        {
                          AnalyticsParams.lessonId: currentLesson.id,
                          AnalyticsParams.chapterId: 'basics',
                        },
                      );
                      context.push('/learn/lesson/${currentLesson.id}');
                    },
                    onSeeAll: () => context.go('/train'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
