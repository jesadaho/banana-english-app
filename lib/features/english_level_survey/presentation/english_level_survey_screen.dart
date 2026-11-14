import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/standalone_flow_typography.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../domain/english_level_landing.dart';

class EnglishLevelOption {
  const EnglishLevelOption({
    required this.level,
    required this.emoji,
  });

  final String level;
  final String emoji;
}

const englishLevelSurveyOptions = <EnglishLevelOption>[
  EnglishLevelOption(level: 'beginner', emoji: '🌱'),
  EnglishLevelOption(level: 'elementary', emoji: '🌿'),
  EnglishLevelOption(level: 'intermediate', emoji: '🌳'),
  EnglishLevelOption(level: 'advanced', emoji: '🚀'),
];

class EnglishLevelSurveyScreen extends ConsumerStatefulWidget {
  const EnglishLevelSurveyScreen({
    super.key,
    this.nextRoute,
  });

  /// When set (e.g. Settings), navigates here after save instead of onboarding.
  final String? nextRoute;

  @override
  ConsumerState<EnglishLevelSurveyScreen> createState() =>
      _EnglishLevelSurveyScreenState();
}

class _EnglishLevelSurveyScreenState
    extends ConsumerState<EnglishLevelSurveyScreen> {
  String? _selectedLevel;
  bool _saving = false;
  String? _error;

  Future<void> _onContinue() async {
    final level = _selectedLevel;
    if (level == null || _saving) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await ref.read(userRepositoryProvider).saveEnglishLevelSurvey(level);
      await applySelfReportedEnglishLevelLanding(ref, level);
      ref.invalidate(userProfileProvider);
      ref.invalidate(homeProfileProvider);
      if (!mounted) return;

      // Settings / explicit next: leave onboarding funnel alone.
      final next = widget.nextRoute;
      if (next != null) {
        context.go(next);
        return;
      }

      if (shouldSkipIntroChat(level)) {
        await completeOnboardingSkippingIntroChat(ref);
        if (!mounted) return;
        context.go('/notification-intro');
        return;
      }

      await goToIntroChatOnboarding(context, ref);
    } catch (e) {
      debugPrint('Save English level survey failed: $e');
      if (!mounted) return;
      final locale = ref.read(contentLocaleProvider);
      setState(() {
        _saving = false;
        _error = ContentLocaleResolver.englishLevelSurveySaveFailed(locale);
      });
    }
  }

  void _onBack() {
    if (_saving) return;
    if (widget.nextRoute != null) {
      context.go(widget.nextRoute!);
      return;
    }
    context.go('/welcome');
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final isEn = ContentLocaleResolver.isEnglish(locale);

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: _saving ? null : _onBack,
                  icon: const Icon(Icons.arrow_back_rounded),
                  color: AppColors.charcoal,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 40,
                    minHeight: 40,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              FlatCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                borderRadius: BorderRadius.circular(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      ContentLocaleResolver.englishLevelSurveyTitle(locale),
                      textAlign: TextAlign.left,
                      style: StandaloneFlowTypography.title(
                        english: isEn,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    for (var i = 0;
                        i < englishLevelSurveyOptions.length;
                        i++) ...[
                      if (i > 0) const SizedBox(height: AppSpacing.sm),
                      _EnglishLevelOptionTile(
                        option: englishLevelSurveyOptions[i],
                        locale: locale,
                        isEn: isEn,
                        selected: _selectedLevel ==
                            englishLevelSurveyOptions[i].level,
                        enabled: !_saving,
                        onTap: () => setState(
                          () => _selectedLevel =
                              englishLevelSurveyOptions[i].level,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Spacer(),
              if (_error != null) ...[
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: StandaloneFlowTypography.alert(
                    english: isEn,
                    color: AppColors.listeningRed,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              PrimaryButton(
                label: _saving
                    ? ContentLocaleResolver.englishLevelSurveySaving(locale)
                    : ContentLocaleResolver.englishLevelSurveyContinueCta(
                        locale,
                      ),
                enabled: _selectedLevel != null && !_saving,
                onPressed:
                    _selectedLevel == null || _saving ? null : _onContinue,
                leading: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.mutedGray,
                        ),
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EnglishLevelOptionTile extends StatelessWidget {
  const _EnglishLevelOptionTile({
    required this.option,
    required this.locale,
    required this.isEn,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final EnglishLevelOption option;
  final ContentLocale locale;
  final bool isEn;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? AppColors.bananaYellow.withValues(alpha: 0.35)
          : AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.bananaYellow : AppColors.cardBorder,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Text(option.emoji, style: AppTheme.emoji(24)),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ContentLocaleResolver.englishLevelOptionTitle(
                        option.level,
                        locale,
                      ),
                      style: StandaloneFlowTypography.secondaryButton(
                        english: isEn,
                      ).copyWith(color: AppColors.landingBrown),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      ContentLocaleResolver.englishLevelOptionSubtitle(
                        option.level,
                        locale,
                      ),
                      style: StandaloneFlowTypography.captionAction(
                        english: isEn,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_circle_rounded,
                  size: 22,
                  color: AppColors.landingBrown,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
