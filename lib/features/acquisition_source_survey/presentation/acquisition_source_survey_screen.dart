import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/analytics/analytics_events.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/standalone_flow_typography.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../about_you_survey/domain/about_you_survey_gate.dart';
import '../../english_level_survey/domain/english_level_landing.dart';

class AcquisitionSourceOption {
  const AcquisitionSourceOption({
    required this.source,
  });

  final String source;
}

const acquisitionSourceSurveyOptions = <AcquisitionSourceOption>[
  AcquisitionSourceOption(source: 'facebook'),
  AcquisitionSourceOption(source: 'tiktok'),
  AcquisitionSourceOption(source: 'instagram'),
  AcquisitionSourceOption(source: 'threads'),
  AcquisitionSourceOption(source: 'friend_line'),
  AcquisitionSourceOption(source: 'google'),
  AcquisitionSourceOption(source: 'app_store'),
  AcquisitionSourceOption(source: 'other'),
];

const acquisitionSocialSources = {
  'facebook',
  'tiktok',
  'instagram',
  'threads',
};

const acquisitionDetailSurveyOptions = <String>[
  'ad',
  'creator',
  'friend_share',
  'organic',
  'other',
];

class AcquisitionSourceSurveyScreen extends ConsumerStatefulWidget {
  const AcquisitionSourceSurveyScreen({
    super.key,
    this.nextRoute,
  });

  /// When null, navigates to [postOnboardingHomeRoute] after save (onboarding).
  final String? nextRoute;

  @override
  ConsumerState<AcquisitionSourceSurveyScreen> createState() =>
      _AcquisitionSourceSurveyScreenState();
}

class _AcquisitionSourceSurveyScreenState
    extends ConsumerState<AcquisitionSourceSurveyScreen> {
  String? _selected;
  String? _detail;
  bool _saving = false;
  String? _error;

  bool get _needsDetail =>
      _selected != null && acquisitionSocialSources.contains(_selected);
  bool get _canContinue =>
      _selected != null && (!_needsDetail || _detail != null);

  Future<void> _onContinue() async {
    final source = _selected;
    if (source == null || _saving) return;
    if (_needsDetail && _detail == null) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final detail = _needsDetail ? _detail : null;
      await ref.read(userRepositoryProvider).saveAcquisitionSourceSurvey(
            source,
            detail: detail,
          );
      final prefs = ref.read(sharedPreferencesProvider);
      await prefs.setString(AppConstants.acquisitionSourceKey, source);
      if (detail != null) {
        await prefs.setString(AppConstants.acquisitionDetailKey, detail);
      } else {
        await prefs.remove(AppConstants.acquisitionDetailKey);
      }

      final analytics = ref.read(analyticsServiceProvider);
      await analytics.log(
        AnalyticsEvents.onboardingAcquisitionSource,
        {
          AnalyticsParams.source: source,
          if (detail != null) AnalyticsParams.detail: detail,
        },
      );
      await analytics.setUserProperty(
        AnalyticsUserProperties.acquisitionSource,
        source,
      );
      if (detail != null) {
        await analytics.setUserProperty(
          AnalyticsUserProperties.acquisitionDetail,
          detail,
        );
      }

      ref.invalidate(userProfileProvider);
      ref.invalidate(homeProfileProvider);
      if (!mounted) return;
      final next = widget.nextRoute;
      if (next != null) {
        context.go(next);
      } else {
        final home = Uri.encodeComponent(postOnboardingHomeRoute(prefs));
        context.go('/referral-code?next=$home');
      }
    } catch (e) {
      debugPrint('Save acquisition source survey failed: $e');
      if (!mounted) return;
      final locale = ref.read(contentLocaleProvider);
      setState(() {
        _saving = false;
        _error =
            ContentLocaleResolver.acquisitionSourceSurveySaveFailed(locale);
      });
    }
  }

  void _onBack() {
    if (_saving) return;
    if (widget.nextRoute != null) {
      context.go(widget.nextRoute!);
      return;
    }
    context.go(routeBeforeAcquisitionSourceSurvey);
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
                          ContentLocaleResolver.acquisitionSourceSurveyTitle(
                            locale,
                          ),
                          textAlign: TextAlign.left,
                          style: StandaloneFlowTypography.title(
                            english: isEn,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          ContentLocaleResolver.acquisitionSourceSurveySubtitle(
                            locale,
                          ),
                          style: StandaloneFlowTypography.subtitle(english: isEn),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        for (var i = 0;
                            i < acquisitionSourceSurveyOptions.length;
                            i++) ...[
                          if (i > 0) const SizedBox(height: AppSpacing.sm),
                          _AcquisitionOptionTile(
                            option: acquisitionSourceSurveyOptions[i],
                            locale: locale,
                            isEn: isEn,
                            selected: _selected ==
                                acquisitionSourceSurveyOptions[i].source,
                            enabled: !_saving,
                            onTap: () => setState(() {
                              final next =
                                  acquisitionSourceSurveyOptions[i].source;
                              if (_selected != next) _detail = null;
                              _selected = next;
                            }),
                          ),
                        ],
                        if (_needsDetail) ...[
                          const SizedBox(height: AppSpacing.lg),
                          Text(
                            ContentLocaleResolver.acquisitionDetailSurveyTitle(
                              locale,
                            ),
                            style: StandaloneFlowTypography.subtitle(
                              english: isEn,
                            ).copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          for (var i = 0;
                              i < acquisitionDetailSurveyOptions.length;
                              i++) ...[
                            if (i > 0) const SizedBox(height: AppSpacing.sm),
                            _AcquisitionOptionTile(
                              option: AcquisitionSourceOption(
                                source: acquisitionDetailSurveyOptions[i],
                              ),
                              locale: locale,
                              isEn: isEn,
                              selected:
                                  _detail == acquisitionDetailSurveyOptions[i],
                              enabled: !_saving,
                              labelOverride: ContentLocaleResolver
                                  .acquisitionDetailOptionLabel(
                                acquisitionDetailSurveyOptions[i],
                                locale,
                              ),
                              onTap: () => setState(
                                () => _detail =
                                    acquisitionDetailSurveyOptions[i],
                              ),
                            ),
                          ],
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
                    ? ContentLocaleResolver.acquisitionSourceSurveySaving(
                        locale,
                      )
                    : ContentLocaleResolver.acquisitionSourceSurveyContinueCta(
                        locale,
                      ),
                enabled: _canContinue && !_saving,
                onPressed: !_canContinue || _saving ? null : _onContinue,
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

class _AcquisitionOptionTile extends StatelessWidget {
  const _AcquisitionOptionTile({
    required this.option,
    required this.locale,
    required this.isEn,
    required this.selected,
    required this.enabled,
    required this.onTap,
    this.labelOverride,
  });

  final AcquisitionSourceOption option;
  final ContentLocale locale;
  final bool isEn;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;
  final String? labelOverride;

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
                  labelOverride ??
                      ContentLocaleResolver.acquisitionSourceOptionLabel(
                        option.source,
                        locale,
                      ),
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
