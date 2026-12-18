import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_page_header.dart';
import '../../home/presentation/widgets/home_hero_section.dart';
import '../../learn/data/foundation_path_providers.dart';
import '../../learn/domain/learn_categories.dart';
import '../../learn/domain/selected_learn_course_tab.dart';
import '../../learn/presentation/widgets/basics_course_card.dart';
import '../../learn/presentation/widgets/everyday_english_course_card.dart';
import '../../learn/presentation/widgets/foundation_map/foundation_path_map_view.dart';
import '../../learn/presentation/widgets/foundation_map/path_tutorial.dart';
import '../../learn/presentation/widgets/foundation_map/path_tutorial_overlay.dart';
import '../../learn/presentation/widgets/learn_category_card.dart';
import '../../learn/presentation/widgets/learn_course_dropdown.dart';
import '../../membership/domain/presale_config.dart';
import '../../membership/membership_providers.dart';
import '../../membership/presentation/presale_offer_host.dart';
import '../../membership/presentation/widgets/settings_membership_entry.dart';
import '../../live_talk/presentation/live_talk_path_pill.dart';
import '../../year_recap/year_recap.dart';

class TrainScreen extends ConsumerStatefulWidget {
  const TrainScreen({super.key});

  @override
  ConsumerState<TrainScreen> createState() => _TrainScreenState();
}

class _TrainScreenState extends ConsumerState<TrainScreen> {
  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final profile = ref.watch(homeProfileProvider);
    final prefs = ref.watch(sharedPreferencesProvider);
    // Prefer live streak; fall back to prefs warmed during splash (no topbar shimmer).
    final streakDays = ref.watch(streakProvider).valueOrNull ??
        prefs.getInt(AppConstants.streakPrefsKey) ??
        0;
    final progress = ref.watch(lessonProgressProvider).valueOrNull;
    final selectedId = ref.watch(selectedLearnCourseTabProvider);
    final pagePadding = AppPageHeaderMetrics.pagePaddingOf(context);

    final category = learnCategories.firstWhere(
      (c) => c.id == selectedId,
      orElse: () => learnCategories.first,
    );
    final mapCourseId = ref.watch(learnMapCourseIdForTabProvider(category.id));
    final showFoundationMap = mapCourseId != null;

    final presalePhase = ref.watch(presalePhaseProvider);
    // A live Live Talk room takes the Pro Max slot until it ends.
    final liveTalkLive = ref.watch(liveTalkLiveRoomsProvider).isNotEmpty;
    final header = Padding(
      padding: pagePadding.copyWith(bottom: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HomeHeroSection(
            userName: profile.userName,
            bananaBalance: profile.bananaBalance,
            bananaSeedBalance: profile.bananaSeedBalance,
            streakDays: streakDays,
            bananaChipWrap: (child) => PathTutorialBananaAnchor(child: child),
            headerTrailing: LearnCourseDropdown(locale: locale),
          ),
          // Always mounted so it keeps listening for rooms opening/ending.
          const LiveTalkPathPill(),
          const YearRecapEntry(),
          if ((presalePhase == PresalePhase.earlyBird ||
                  presalePhase == PresalePhase.specialOffer) &&
              !liveTalkLive) ...[
            const SizedBox(height: AppSpacing.md),
            const SettingsMembershipEntry(gap: 0, compact: true),
          ],
          SizedBox(height: showFoundationMap ? 4 : AppSpacing.md),
        ],
      ),
    );

    if (showFoundationMap) {
      return PathTutorialHost(
        child: ColoredBox(
          color: AppColors.creamBackground,
          child: SafeArea(
            child: ClipRect(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ColoredBox(
                    color: AppColors.creamBackground,
                    child: header,
                  ),
                  Expanded(
                    child: PresaleOfferHost(
                      courseId: mapCourseId,
                      child: FoundationPathMapView(
                        key: ValueKey(mapCourseId),
                        courseId: mapCourseId,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final courseCard = switch (category.id) {
      'basics' => BasicsCourseCard(
          locale: locale,
          progress: progress,
          initiallyExpanded: true,
        ),
      'everyday_english' => EverydayEnglishCourseCard(
          locale: locale,
          progress: progress,
          initiallyExpanded: true,
        ),
      _ => LearnCategoryCard(
          category: category,
          locale: locale,
          onTap: category.isAvailable
              ? () => navigateToLearnCategory(context, category)
              : null,
        ),
    };

    return ColoredBox(
      color: AppColors.creamBackground,
      child: SafeArea(
        child: CustomScrollView(
          cacheExtent: 400,
          slivers: [
            SliverToBoxAdapter(child: header),
            SliverPadding(
              padding: pagePadding.copyWith(top: 0),
              sliver: SliverToBoxAdapter(
                child: RepaintBoundary(child: courseCard),
              ),
            ),
            const SliverToBoxAdapter(
              child: SizedBox(height: AppSpacing.xl),
            ),
          ],
        ),
      ),
    );
  }
}
