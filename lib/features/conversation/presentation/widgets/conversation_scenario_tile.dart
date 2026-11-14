import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/conversation_cover_image.dart';
import '../../../../domain/entities/entities.dart';
import '../../../../domain/simulation_display.dart';
import '../../../journey/presentation/widgets/star_rating.dart';

class ConversationScenarioTile extends ConsumerWidget {
  const ConversationScenarioTile({
    super.key,
    required this.simulation,
    required this.locale,
    required this.isCompleted,
    required this.onTap,
  });

  final SimulationConfig simulation;
  final ContentLocale locale;
  final bool isCompleted;
  final VoidCallback onTap;

  /// Mission banners are 1024×512.
  static const imageAspectRatio = 2.0;
  static const titleFontSize = 13.0;
  static const titleMaxLines = 2;
  static const titleLineHeight = 1.25;
  static const titlePaddingTop = 8.0;
  static const titlePaddingBottom = 8.0;
  static const titleHorizontalPadding = 8.0;
  static const starSize = 12.0;
  static const starGap = 4.0;

  /// 10% less saturation so mission thumbs sit quieter on the cream page.
  static const _desaturate = ColorFilter.matrix(<double>[
    0.92126,
    0.07152,
    0.00722,
    0,
    0,
    0.02126,
    0.97152,
    0.00722,
    0,
    0,
    0.02126,
    0.07152,
    0.90722,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
  ]);

  static double titleBlockHeightOf(BuildContext context) {
    final line = MediaQuery.textScalerOf(context).scale(titleFontSize);
    return titlePaddingTop +
        line * titleLineHeight * titleMaxLines +
        starGap +
        starSize +
        titlePaddingBottom;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final briefing = simulation.withBriefing;
    final isEnglish = ContentLocaleResolver.isEnglish(locale);
    final titleEn = briefing.displayEnglishMissionTitle.trim();
    final titleTh = briefing.displayMissionTitle.trim();
    final title = isEnglish
        ? (titleEn.isNotEmpty ? titleEn : titleTh)
        : (titleTh.isNotEmpty ? titleTh : titleEn);
    final titleStyle = isEnglish ? AppTheme.latin : AppTheme.thai;
    final activityAsync = isCompleted
        ? ref.watch(
            latestActivityBySimulationProvider(simulation.simulationId),
          )
        : null;
    final rating = activityAsync?.valueOrNull?.starRating ?? 0;

    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      elevation: 0,
      shadowColor: AppColors.landingBrown.withValues(alpha: 0.12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardBorder),
            boxShadow: [
              BoxShadow(
                color: AppColors.landingBrown.withValues(alpha: 0.06),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(16),
                  ),
                  child: ColoredBox(
                    color: AppColors.landingCream,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final dpr = MediaQuery.devicePixelRatioOf(context);
                        return ColorFiltered(
                          colorFilter: _desaturate,
                          child: ConversationCoverImage(
                            simulationId: simulation.simulationId,
                            localAsset: briefing.bannerAsset,
                            fit: BoxFit.cover,
                            alignment: Alignment.center,
                            width: constraints.maxWidth,
                            height: constraints.maxHeight,
                            cacheWidth: (constraints.maxWidth * dpr)
                                .round()
                                .clamp(160, 640),
                            filterQuality: FilterQuality.medium,
                            fallback: Center(
                              child: Text(
                                briefing.bannerEmoji,
                                style: AppTheme.emoji(28),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  titleHorizontalPadding,
                  titlePaddingTop,
                  titleHorizontalPadding,
                  titlePaddingBottom,
                ),
                child: Column(
                  children: [
                    SizedBox(
                      height: MediaQuery.textScalerOf(context)
                              .scale(titleFontSize) *
                          titleLineHeight *
                          titleMaxLines,
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        maxLines: titleMaxLines,
                        overflow: TextOverflow.ellipsis,
                        style: titleStyle(
                          fontSize: titleFontSize,
                          fontWeight: FontWeight.w800,
                          color: AppColors.headingBrown,
                          height: titleLineHeight,
                        ),
                      ),
                    ),
                    const SizedBox(height: starGap),
                    SizedBox(
                      height: starSize,
                      child: rating > 0
                          ? Center(
                              child: StarRating(
                                rating: rating,
                                size: starSize,
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
