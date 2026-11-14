import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/analytics/analytics_events.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/debug/onboarding_debug.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/standalone_flow_typography.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../settings/domain/default_avatars.dart';

const aboutYouGenderOptions = <String>[
  'female',
  'male',
  'prefer_not_say',
];

const aboutYouAgeRangeOptions = <String>[
  'under_18',
  '18_24',
  '25_34',
  '35_44',
  '45_plus',
];

class AboutYouSurveyScreen extends ConsumerStatefulWidget {
  const AboutYouSurveyScreen({
    super.key,
    this.nextRoute,
  });

  /// When null, continues onboarding to the acquisition survey.
  final String? nextRoute;

  @override
  ConsumerState<AboutYouSurveyScreen> createState() =>
      _AboutYouSurveyScreenState();
}

class _AboutYouSurveyScreenState extends ConsumerState<AboutYouSurveyScreen> {
  String? _gender;
  String? _ageRange;
  bool _saving = false;
  String? _error;

  Future<void> _onContinue() async {
    final gender = _gender;
    final ageRange = _ageRange;
    if (gender == null || ageRange == null || _saving) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await ref.read(userRepositoryProvider).saveAboutYouSurvey(
            gender: gender,
            ageRange: ageRange,
          );
      final prefs = ref.read(sharedPreferencesProvider);
      await prefs.setString(AppConstants.surveyGenderKey, gender);
      await prefs.setString(AppConstants.surveyAgeRangeKey, ageRange);

      // Default map character from gender (female → Nana, male → Bogy).
      final seeded = DefaultAvatars.defaultIdForSurveyGender(gender);
      await ref.read(avatarIdProvider.notifier).setAvatarId(seeded);
      try {
        await ref.read(userRepositoryProvider).selectAvatar(seeded);
      } catch (e) {
        debugPrint('Seed avatar from gender failed: $e');
      }

      final analytics = ref.read(analyticsServiceProvider);
      await analytics.log(
        AnalyticsEvents.onboardingAboutYou,
        {
          AnalyticsParams.gender: gender,
          AnalyticsParams.ageRange: ageRange,
        },
      );
      await analytics.setUserProperty(
        AnalyticsUserProperties.surveyGender,
        gender,
      );
      await analytics.setUserProperty(
        AnalyticsUserProperties.surveyAgeRange,
        ageRange,
      );

      ref.invalidate(userProfileProvider);
      ref.invalidate(homeProfileProvider);
      if (!mounted) return;
      context.go(widget.nextRoute ?? '/acquisition-source-survey');
    } catch (e) {
      debugPrint('Save about-you survey failed: $e');
      if (!mounted) return;
      final locale = ref.read(contentLocaleProvider);
      setState(() {
        _saving = false;
        _error = ContentLocaleResolver.aboutYouSurveySaveFailed(locale);
      });
    }
  }

  void _onBack() {
    if (_saving) return;
    if (widget.nextRoute != null) {
      context.go(widget.nextRoute!);
      return;
    }
    context.go('/notification-intro');
  }

  void _onSkip() {
    if (_saving) return;
    context.go(widget.nextRoute ?? '/acquisition-source-survey');
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final isEn = ContentLocaleResolver.isEnglish(locale);
    final canContinue = _gender != null && _ageRange != null && !_saving;

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      body: SafeArea(
        child: Stack(
          children: [
            Padding(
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
                  Expanded(
                    child: SingleChildScrollView(
                      child: FlatCard(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        borderRadius: BorderRadius.circular(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              ContentLocaleResolver.aboutYouSurveyTitle(locale),
                              textAlign: TextAlign.left,
                              style: StandaloneFlowTypography.title(
                                english: isEn,
                                height: 1.35,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              ContentLocaleResolver.aboutYouSurveySubtitle(
                                  locale),
                              style: StandaloneFlowTypography.subtitle(
                                english: isEn,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            Text(
                              ContentLocaleResolver.aboutYouSurveyGenderHeading(
                                locale,
                              ),
                              style: StandaloneFlowTypography.secondaryButton(
                                english: isEn,
                              ).copyWith(color: AppColors.landingBrown),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            for (var i = 0;
                                i < aboutYouGenderOptions.length;
                                i++) ...[
                              if (i > 0) const SizedBox(height: AppSpacing.sm),
                              _AboutYouOptionTile(
                                label:
                                    ContentLocaleResolver.aboutYouGenderLabel(
                                  aboutYouGenderOptions[i],
                                  locale,
                                ),
                                isEn: isEn,
                                selected: _gender == aboutYouGenderOptions[i],
                                enabled: !_saving,
                                onTap: () => setState(
                                  () => _gender = aboutYouGenderOptions[i],
                                ),
                              ),
                            ],
                            const SizedBox(height: AppSpacing.lg),
                            Text(
                              ContentLocaleResolver.aboutYouSurveyAgeHeading(
                                locale,
                              ),
                              style: StandaloneFlowTypography.secondaryButton(
                                english: isEn,
                              ).copyWith(color: AppColors.landingBrown),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            for (var i = 0;
                                i < aboutYouAgeRangeOptions.length;
                                i++) ...[
                              if (i > 0) const SizedBox(height: AppSpacing.sm),
                              _AboutYouOptionTile(
                                label:
                                    ContentLocaleResolver.aboutYouAgeRangeLabel(
                                  aboutYouAgeRangeOptions[i],
                                  locale,
                                ),
                                isEn: isEn,
                                selected:
                                    _ageRange == aboutYouAgeRangeOptions[i],
                                enabled: !_saving,
                                onTap: () => setState(
                                  () => _ageRange = aboutYouAgeRangeOptions[i],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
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
                        ? ContentLocaleResolver.aboutYouSurveySaving(locale)
                        : ContentLocaleResolver.aboutYouSurveyContinueCta(
                            locale),
                    enabled: canContinue,
                    onPressed: canContinue ? _onContinue : null,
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
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(
                    onPressed: _saving ? null : _onSkip,
                    child: Text(
                      ContentLocaleResolver.aboutYouSurveySkip(locale),
                      style: StandaloneFlowTypography.secondaryButton(
                        english: isEn,
                      ).copyWith(color: AppColors.mutedGray),
                    ),
                  ),
                ],
              ),
            ),
            const DebugSkipOnboardButton(),
          ],
        ),
      ),
    );
  }
}

class _AboutYouOptionTile extends StatelessWidget {
  const _AboutYouOptionTile({
    required this.label,
    required this.isEn,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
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
              Expanded(
                child: Text(
                  label,
                  style: StandaloneFlowTypography.secondaryButton(
                    english: isEn,
                  ).copyWith(color: AppColors.landingBrown),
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
