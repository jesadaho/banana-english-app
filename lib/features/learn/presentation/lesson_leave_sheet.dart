import 'package:flutter/material.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';

enum LessonLeaveChoice { understood, leave, stay }

Future<LessonLeaveChoice?> showLessonLeaveSheet({
  required BuildContext context,
  required ContentLocale locale,
}) {
  return showModalBottomSheet<LessonLeaveChoice>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.sm + MediaQuery.paddingOf(sheetContext).bottom,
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
              const SizedBox(height: AppSpacing.xl),
              Text(
                ContentLocaleResolver.lessonLeaveTitle(locale),
                textAlign: TextAlign.center,
                style: AppTheme.h1(english: true, fontSize: 24),
              ),
              const SizedBox(height: AppSpacing.xl),
              PrimaryButton(
                label: ContentLocaleResolver.lessonLeaveUnderstoodTitle(
                  locale,
                ),
                onPressed: () => Navigator.of(sheetContext).pop(
                  LessonLeaveChoice.understood,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(sheetContext).pop(
                    LessonLeaveChoice.leave,
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.charcoal,
                    backgroundColor: AppColors.white,
                    side: const BorderSide(color: AppColors.cardBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    textStyle: AppTheme.latin(
                      fontSize: 18,
                      fontWeight: AppTheme.buttonWeight,
                      color: AppColors.charcoal,
                    ),
                  ),
                  child: Text(
                    ContentLocaleResolver.lessonLeaveExitTitle(locale),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextButton(
                onPressed: () => Navigator.of(sheetContext).pop(
                  LessonLeaveChoice.stay,
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  ContentLocaleResolver.lessonLeaveStay(locale),
                  style: AppTheme.body(
                    english: true,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
