import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/foundation_path_providers.dart';
import '../../domain/foundation_path.dart';
import '../../domain/learn_categories.dart';
import '../../domain/selected_learn_course_tab.dart';

Future<void> showLearnCoursePickerSheet(BuildContext context) {
  final sheetContext = rootNavigatorKey.currentContext ?? context;
  return showModalBottomSheet<void>(
    context: sheetContext,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => const LearnCoursePickerSheet(),
  );
}

/// Compact course switcher pill: current course + chevron, opens a picker sheet.
class LearnCourseDropdown extends ConsumerWidget {
  const LearnCourseDropdown({
    super.key,
    required this.locale,
  });

  final ContentLocale locale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedLearnCourseTabProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final courseLabel =
        ContentLocaleResolver.learnCourseTabLabel(selected, locale);
    final mapCourseId = ref.watch(learnMapCourseIdForTabProvider(selected));
    final zoneCount = mapCourseId == null
        ? 0
        : ref
                .watch(learnPathProviderFor(mapCourseId))
                .valueOrNull
                ?.zones
                .length ??
            0;
    final visibleZone = mapCourseId == null
        ? null
        : ref.watch(learnPathVisibleZoneProvider(mapCourseId));
    final label = zoneCount > 1 && visibleZone != null
        ? '$courseLabel · $visibleZone'
        : courseLabel;
    final emoji = ContentLocaleResolver.learnCourseTabEmoji(selected);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;

    return Semantics(
      button: true,
      label: ContentLocaleResolver.learnCoursePickerTitle(locale),
      child: Material(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            showLearnCoursePickerSheet(context);
          },
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.fromLTRB(9, 5, 6, 5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.cardBorder),
              boxShadow: [
                BoxShadow(
                  color: AppColors.charcoal.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(emoji, style: AppTheme.emoji(15)),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: textStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.headingBrown,
                    height: 1.2,
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: AppColors.headingBrown.withValues(alpha: 0.72),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class LearnCoursePickerSheet extends ConsumerStatefulWidget {
  const LearnCoursePickerSheet({super.key});

  static const _selectedFill = Color(0xFFFFF6E4);

  @override
  ConsumerState<LearnCoursePickerSheet> createState() =>
      _LearnCoursePickerSheetState();
}

class _LearnCoursePickerSheetState
    extends ConsumerState<LearnCoursePickerSheet> {
  late final Set<String> _expanded = {ref.read(selectedLearnCourseTabProvider)};

  void _pick(String courseId, {String? mapCourseId, int? zoneNumber}) {
    HapticFeedback.selectionClick();
    ref.read(selectedLearnCourseTabProvider.notifier).select(courseId);
    if (mapCourseId != null && zoneNumber != null) {
      ref.read(learnPathZoneRequestProvider(mapCourseId).notifier).state =
          zoneNumber;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final selected = ref.watch(selectedLearnCourseTabProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final titleStyle = en ? AppTheme.latin : AppTheme.thai;
    final forceUnlock = ref.watch(debugUnlockAllLessonsProvider);

    final cards = <Widget>[];
    for (final id in learnCourseTabIds) {
      final course = learnCategories.firstWhere((c) => c.id == id);
      final mapCourseId = ref.watch(learnMapCourseIdForTabProvider(id));
      final path = mapCourseId == null
          ? null
          : ref.watch(learnPathProviderFor(mapCourseId)).valueOrNull;
      final zones = path?.zones ?? const <FoundationZone>[];
      final hasSections =
          course.isAvailable && path != null && zones.length > 1;
      final expanded = hasSections && _expanded.contains(id);
      final visibleZone = hasSections
          ? ref.watch(learnPathVisibleZoneProvider(mapCourseId!)) ?? 1
          : null;

      cards.add(
        _CoursePickerCard(
          course: course,
          locale: locale,
          isSelected: id == selected,
          hasSections: hasSections,
          expanded: expanded,
          onTap: !course.isAvailable
              ? null
              : hasSections
                  ? () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        final wasOpen = _expanded.contains(id);
                        _expanded.clear();
                        if (!wasOpen) _expanded.add(id);
                      });
                    }
                  : () => _pick(id),
          sections: [
            if (expanded)
              for (final zone in zones)
                _SectionPickerRow(
                  title: zone.sectionTitle(english: en),
                  range: _chapterRange(zone, en),
                  english: en,
                  locked: !path.isZoneUnlocked(zone, forceUnlock: forceUnlock),
                  isSelected: id == selected && visibleZone == zone.number,
                  onTap: () => _pick(
                    id,
                    mapCourseId: mapCourseId,
                    zoneNumber: zone.number,
                  ),
                ),
          ],
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.md + MediaQuery.paddingOf(context).bottom,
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
              const SizedBox(height: AppSpacing.md),
              Text(
                ContentLocaleResolver.learnCoursePickerTitle(locale),
                style: titleStyle(
                  fontSize: 18,
                  fontWeight: AppTheme.sectionHeaderWeight,
                  color: AppTheme.h2Color,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      for (var i = 0; i < cards.length; i++) ...[
                        if (i > 0) const SizedBox(height: 12),
                        cards[i],
                      ],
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

String _chapterRange(FoundationZone zone, bool english) {
  final first = zone.firstChapterNumber;
  final last = zone.lastChapterNumber;
  if (first == last) return english ? 'Chapter $first' : 'บทที่ $first';
  return english ? 'Chapters $first–$last' : 'บทที่ $first–$last';
}

class _CoursePickerCard extends StatelessWidget {
  const _CoursePickerCard({
    required this.course,
    required this.locale,
    required this.isSelected,
    required this.hasSections,
    required this.expanded,
    required this.onTap,
    required this.sections,
  });

  final LearnCategory course;
  final ContentLocale locale;
  final bool isSelected;
  final bool hasSections;
  final bool expanded;
  final VoidCallback? onTap;
  final List<Widget> sections;

  static const _grayscaleMatrix = <double>[
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0, 0, 0, 1, 0,
  ];

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final locked = !course.isAvailable;
    final title = ContentLocaleResolver.learnCourseTabLabel(course.id, locale);
    final subtitle =
        ContentLocaleResolver.learnCoursePickerSubtitle(course.id, locale);
    final emoji = ContentLocaleResolver.learnCourseTabEmoji(course.id);
    final emojiChild = Text(emoji, style: AppTheme.emoji(26));

    final Widget? trailing;
    if (locked) {
      trailing = Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F1F1),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          en ? 'Coming soon' : 'เร็ว ๆ นี้',
          style: textStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.mutedGray,
          ),
        ),
      );
    } else if (hasSections) {
      trailing = Icon(
        expanded
            ? Icons.keyboard_arrow_up_rounded
            : Icons.keyboard_arrow_down_rounded,
        size: 24,
        color: AppColors.charcoal,
      );
    } else if (isSelected) {
      trailing = const Icon(
        Icons.check_rounded,
        size: 22,
        color: AppColors.charcoal,
      );
    } else {
      trailing = null;
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
      ),
      padding: const EdgeInsets.all(6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                child: Row(
                  children: [
                    if (locked)
                      ColorFiltered(
                        colorFilter: const ColorFilter.matrix(_grayscaleMatrix),
                        child: emojiChild,
                      )
                    else
                      emojiChild,
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: textStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: locked
                                  ? AppColors.mutedGray
                                  : AppColors.charcoal,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: textStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                              color: locked
                                  ? AppColors.mutedGray.withValues(alpha: 0.85)
                                  : AppColors.textBody,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (trailing != null) trailing,
                  ],
                ),
              ),
            ),
          ),
          for (final section in sections) ...[
            const SizedBox(height: 8),
            section,
          ],
          if (sections.isNotEmpty) const SizedBox(height: 4),
        ],
      ),
    );
  }
}

/// Section inside an expanded course card; locked sections stay tappable
/// (the map offers "view anyway").
class _SectionPickerRow extends StatelessWidget {
  const _SectionPickerRow({
    required this.title,
    required this.range,
    required this.english,
    required this.locked,
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final String range;
  final bool english;
  final bool locked;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textStyle = english ? AppTheme.latin : AppTheme.thai;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Material(
        color:
            isSelected ? LearnCoursePickerSheet._selectedFill : AppColors.white,
        shape: shape,
        child: InkWell(
          onTap: onTap,
          customBorder: shape,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 14, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: textStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color:
                              locked ? AppColors.mutedGray : AppColors.charcoal,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        range,
                        style: textStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w400,
                          color: AppColors.mutedGray,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                SizedBox(
                  width: 22,
                  child: isSelected
                      ? const Icon(
                          Icons.check_rounded,
                          size: 22,
                          color: AppColors.charcoal,
                        )
                      : locked
                          ? Icon(
                              Icons.lock_outline_rounded,
                              size: 17,
                              color: AppColors.mutedGray.withValues(alpha: 0.8),
                            )
                          : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
