import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../../core/router/app_router.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../domain/foundation_path.dart';
import 'foundation_path_layout.dart';

Future<bool> showFoundationZoneUnlockSheet({
  required BuildContext context,
  required FoundationZone zone,
  required FoundationZone previous,
  required bool english,
}) {
  final boss = previous.bossNode;
  final bossTitle = boss?.titleEn ?? 'the chapter boss';
  final title = english
      ? 'Unlock ${zone.sectionTitle(english: true)}'
      : 'ปลดล็อก${zone.sectionTitle(english: false)}';
  final body = english
      ? 'Finish the Chapter ${previous.lastChapterNumber} boss, $bossTitle, to unlock this section. A placement quiz is coming later.'
      : 'จบบอสของ Chapter ${previous.lastChapterNumber} ($bossTitle) เพื่อปลดล็อกส่วนนี้ หรือทำแบบทดสอบ (เร็วๆ นี้)';
  final viewLabel = english ? 'View section' : 'ดูส่วนนี้ก่อน';
  final quizLabel = english ? 'Take quiz · soon' : 'ทำแบบทดสอบ · เร็วๆ นี้';

  return showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTheme.latin(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  color: FoundationPathLayout.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                body,
                textAlign: TextAlign.center,
                style: AppTheme.thai(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF777777),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 17),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFFC21C),
                    foregroundColor: FoundationPathLayout.ink,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    textStyle: AppTheme.thai(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  child: Text(viewLabel),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop(false);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          english
                              ? 'Placement quiz coming soon'
                              : 'แบบทดสอบข้ามส่วน เร็วๆ นี้',
                        ),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  child: Text(
                    quizLabel,
                    style: AppTheme.thai(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: FoundationPathLayout.muted,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  ).then((value) => value ?? false);
}

Future<int?> showFoundationSectionPickerSheet({
  required BuildContext context,
  required List<FoundationZone> zones,
  required int selectedIndex,
  required bool Function(FoundationZone zone) isUnlocked,
  required bool english,
}) {
  final sheetContext = rootNavigatorKey.currentContext ?? context;
  return showModalBottomSheet<int>(
    context: sheetContext,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => _FoundationSectionPickerSheet(
      zones: zones,
      selectedIndex: selectedIndex,
      isUnlocked: isUnlocked,
      english: english,
    ),
  );
}

class _FoundationSectionPickerSheet extends StatelessWidget {
  const _FoundationSectionPickerSheet({
    required this.zones,
    required this.selectedIndex,
    required this.isUnlocked,
    required this.english,
  });

  final List<FoundationZone> zones;
  final int selectedIndex;
  final bool Function(FoundationZone zone) isUnlocked;
  final bool english;

  static const _selectedFill = Color(0xFFFFF6E4);

  @override
  Widget build(BuildContext context) {
    final titleStyle = english ? AppTheme.latin : AppTheme.thai;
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
                english ? 'Choose a section' : 'เลือกส่วน',
                style: titleStyle(
                  fontSize: 18,
                  fontWeight: AppTheme.sectionHeaderWeight,
                  color: AppTheme.h2Color,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    children: [
                      for (var i = 0; i < zones.length; i++) ...[
                        if (i > 0) const SizedBox(height: 4),
                        _SectionPickerRow(
                          zone: zones[i],
                          english: english,
                          isSelected: i == selectedIndex,
                          locked: !isUnlocked(zones[i]),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            Navigator.of(context).pop(i);
                          },
                        ),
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

class _SectionPickerRow extends StatelessWidget {
  const _SectionPickerRow({
    required this.zone,
    required this.english,
    required this.isSelected,
    required this.locked,
    required this.onTap,
  });

  final FoundationZone zone;
  final bool english;
  final bool isSelected;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textStyle = english ? AppTheme.latin : AppTheme.thai;
    final titleColor = locked ? AppColors.mutedGray : AppColors.charcoal;
    final subtitleColor = locked
        ? AppColors.mutedGray.withValues(alpha: 0.85)
        : AppColors.textBody;

    return Material(
      color: isSelected
          ? _FoundationSectionPickerSheet._selectedFill
          : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      zone.sectionTitle(english: english),
                      style: textStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: titleColor,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      zone.chaptersRangeLabel(english: english),
                      style: textStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: subtitleColor,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              if (locked)
                Icon(
                  Icons.lock_rounded,
                  size: 18,
                  color: AppColors.mutedGray.withValues(alpha: 0.8),
                )
              else if (isSelected)
                const Icon(
                  Icons.check_rounded,
                  size: 22,
                  color: AppColors.charcoal,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
