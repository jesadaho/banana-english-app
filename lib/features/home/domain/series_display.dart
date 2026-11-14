import 'package:flutter/material.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/entities.dart';

abstract final class SeriesDisplay {
  /// Canonical Mission-tab catalog order (Social first).
  static const catalogOrder = <String>[
    'social',
    'everyday_life',
    'work_career',
    'survival',
  ];

  /// Retired series IDs → current catalog (featured prefs / deep links).
  static const legacySeriesIdAliases = <String, String>{
    'everyday_english': 'everyday_life',
    'daily_life': 'everyday_life',
    'travel': 'everyday_life',
    'travel_essentials': 'everyday_life',
    'business_basics': 'work_career',
    'social_english': 'social',
    'survival_english': 'survival',
  };

  static String resolveSeriesId(String seriesId) =>
      legacySeriesIdAliases[seriesId] ?? seriesId;

  /// Re-sort and re-number [order] so Social is always chapter 1 on device,
  /// even if a remote API still returns the old catalog order.
  static List<Series> normalizeCatalogOrder(List<Series> seriesList) {
    if (seriesList.isEmpty) return seriesList;

    final byId = {
      for (final s in seriesList) resolveSeriesId(s.seriesId): s,
    };
    final ordered = <Series>[];

    for (final id in catalogOrder) {
      final series = byId.remove(id);
      if (series != null) ordered.add(series);
    }
    // Keep any unknown series at the end, stable by incoming order.
    final extras = byId.values.toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    ordered.addAll(extras);

    return [
      for (var i = 0; i < ordered.length; i++)
        Series(
          seriesId: resolveSeriesId(ordered[i].seriesId),
          titleEn: ordered[i].titleEn,
          titleTh: ordered[i].titleTh,
          subtitleTh: ordered[i].subtitleTh,
          order: i,
          coverImage: ordered[i].coverImage,
          isUnlocked: ordered[i].isUnlocked ||
              ordered[i].isCompleted ||
              ordered[i].completedMissions > 0 ||
              i == 0,
          isCompleted: ordered[i].isCompleted,
          completedMissions: ordered[i].completedMissions,
          totalMissions: ordered[i].totalMissions,
          currentSimulationId: ordered[i].currentSimulationId,
          missions: ordered[i].missions,
        ),
    ];
  }

  /// Localized series title for the active content locale.
  static String titleFor(Series series, ContentLocale locale) {
    return ContentLocaleResolver.pickLocalized(
      th: series.titleTh,
      en: series.titleEn,
      locale: locale,
    );
  }

  /// Circular icon wash behind chapter / series thumbnails.
  static Color iconBackgroundFor(String coverImage) {
    return switch (coverImage) {
      'category_daily_life' => AppColors.categoryGreen,
      'category_travel' => AppColors.categoryYellow,
      'category_business' => AppColors.categoryPurple,
      'category_survival' => AppColors.categoryPink,
      'category_social' => AppColors.categoryBlue,
      _ => AppColors.landingCream,
    };
  }

  static String coverAssetFor(String coverImage) {
    return switch (coverImage) {
      'category_daily_life' => 'assets/images/home/category_daily_life.webp',
      'category_travel' => 'assets/images/home/category_travel.webp',
      'category_business' => 'assets/images/home/category_business.webp',
      'category_survival' => 'assets/images/home/category_survival.webp',
      'category_social' => 'assets/images/home/category_social.webp',
      _ => 'assets/images/home/practice_folder_icon.webp',
    };
  }

  /// Small round icon shown next to the series title on the home progress card.
  static String iconAssetFor(String coverImage) {
    return switch (coverImage) {
      'category_daily_life' => 'assets/images/home/daily_mission_coffee.webp',
      'category_travel' => 'assets/images/home/category_travel.webp',
      'category_business' => 'assets/images/home/category_business.webp',
      'category_survival' => 'assets/images/home/category_survival.webp',
      'category_social' => 'assets/images/home/category_social.webp',
      _ => 'assets/images/home/practice_folder_icon.webp',
    };
  }

  /// The series to feature in the home hero.
  ///
  /// Prefers an unlocked series with remaining missions. When everything is
  /// finished we fall back to the first series so learners can always replay
  /// instead of hitting a dead-end.
  static Series? activeSeries(List<Series> seriesList) {
    if (seriesList.isEmpty) return null;

    for (final series in seriesList) {
      if (series.isUnlocked && !series.isCompleted) return series;
    }

    // Recover from inconsistent progress flags from the API.
    for (final series in seriesList) {
      if (series.isUnlocked &&
          series.completedMissions < series.totalMissions) {
        return series;
      }
    }

    // Replay fallback: keep the first series available for new/finished users.
    final firstSeries =
        seriesList.where((series) => series.order == 0).firstOrNull;
    return firstSeries ?? seriesList.first;
  }

  static bool allSeriesCompleted(List<Series> seriesList) {
    if (seriesList.isEmpty) return false;
    return seriesList.every((series) => series.isCompleted);
  }

  static String? effectiveCurrentSimulationId(Series series) {
    for (final mission in series.missions) {
      if (!mission.isCompleted) return mission.simulationId;
    }
    if (series.currentSimulationId != null) {
      return series.currentSimulationId;
    }
    return series.missions.isNotEmpty
        ? series.missions.first.simulationId
        : null;
  }

  static Series? nextLockedSeries(List<Series> seriesList) {
    for (final series in seriesList) {
      if (!series.isUnlocked) return series;
    }
    return null;
  }

  /// The chapter immediately after [current] in catalog order.
  static Series? nextChapterAfter(List<Series> seriesList, Series current) {
    for (final series in seriesList) {
      if (series.order == current.order + 1) return series;
    }
    return null;
  }

  static Series? previousSeries(
    List<Series> seriesList,
    Series lockedSeries,
  ) {
    for (final series in seriesList) {
      if (series.order == lockedSeries.order - 1) return series;
    }
    return null;
  }

  static int currentStep(Series series) {
    if (series.currentSimulationId == null) {
      return series.totalMissions;
    }
    for (final mission in series.missions) {
      if (mission.simulationId == series.currentSimulationId) {
        return mission.order;
      }
    }
    return series.completedMissions + 1;
  }
}
