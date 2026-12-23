import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/open_app_settings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/standalone_flow_typography.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../learn/data/foundation_path_providers.dart';
import '../../ui_v2/domain/ui_version.dart';
import '../../ui_v2/presentation/ui_v2_mic_permission.dart';

class MicPermissionScreen extends ConsumerStatefulWidget {
  const MicPermissionScreen({super.key, required this.nextRoute});

  /// As [nextRoute]: go back to the page that asked, with true.
  static const returnToCaller = 'back';

  final String nextRoute;

  @override
  ConsumerState<MicPermissionScreen> createState() =>
      _MicPermissionScreenState();
}

class _MicPermissionScreenState extends ConsumerState<MicPermissionScreen>
    with WidgetsBindingObserver {
  bool _permanentlyDenied = false;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _recheckPermission();
    }
  }

  void _goOn() {
    if (widget.nextRoute == MicPermissionScreen.returnToCaller) {
      if (ModalRoute.of(context)?.isCurrent ?? false) context.pop(true);
      return;
    }
    context.go(widget.nextRoute);
  }

  Future<void> _recheckPermission() async {
    final recorder = ref.read(audioRecordingServiceProvider);
    final granted = await recorder.hasPermission();
    if (granted && mounted) {
      _goOn();
    }
  }

  Future<void> _requestPermission() async {
    if (_checking) return;
    setState(() => _checking = true);

    final recorder = ref.read(audioRecordingServiceProvider);
    final granted = await recorder.requestPermission();

    if (!mounted) return;

    if (granted) {
      _goOn();
    } else {
      setState(() {
        _permanentlyDenied = true;
        _checking = false;
      });
    }
  }

  Future<void> _openSettings() => openAppSettings();

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final isEn = ContentLocaleResolver.isEnglish(locale);
    final lessonId = lessonIdFromMicNextRoute(widget.nextRoute);
    final useV2 = lessonId != null &&
        uiV2LessonApplies(
          version: ref.watch(uiVersionProvider),
          lessonId: lessonId,
          path: uiV2OwningPath(
            lessonId,
            foundation: ref.watch(foundationV2PathProvider).valueOrNull,
            adventure: ref.watch(adventureA2PathProvider).valueOrNull,
          ),
        );

    if (useV2) {
      return Scaffold(
        backgroundColor: const Color(0xFFFFFCF8),
        body: UiV2MicPermissionBody(
          locale: locale,
          permanentlyDenied: _permanentlyDenied,
          checking: _checking,
          onBack: () => context.pop(),
          onAllow: _requestPermission,
          onOpenSettings: _openSettings,
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              const SizedBox(height: AppSpacing.xl),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        color: AppColors.bananaYellow.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.mic_rounded,
                        size: 56,
                        color: AppColors.landingBrown,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      ContentLocaleResolver.micPermissionTitle(locale),
                      textAlign: TextAlign.center,
                      style: StandaloneFlowTypography.title(english: isEn),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      ContentLocaleResolver.micPermissionBody(locale),
                      textAlign: TextAlign.center,
                      style: StandaloneFlowTypography.subtitle(english: isEn),
                    ),
                    if (_permanentlyDenied) ...[
                      const SizedBox(height: AppSpacing.lg),
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.listeningRed.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color:
                                AppColors.listeningRed.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Text(
                          ContentLocaleResolver.micPermissionBlocked(locale),
                          textAlign: TextAlign.center,
                          style: StandaloneFlowTypography.alert(
                            english: isEn,
                            color: AppColors.listeningRed,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (_permanentlyDenied)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: OutlinedButton.icon(
                    onPressed: _openSettings,
                    icon: const Icon(Icons.settings_rounded, size: 20),
                    label: Text(
                      ContentLocaleResolver.micPermissionOpenSettingsCta(
                        locale,
                      ),
                      style: StandaloneFlowTypography.secondaryButton(
                        english: isEn,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 52),
                      foregroundColor: AppColors.landingBrown,
                      side: const BorderSide(color: AppColors.cardBorder),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
              PrimaryButton(
                label: _permanentlyDenied
                    ? ContentLocaleResolver.micPermissionTryAgainCta(locale)
                    : ContentLocaleResolver.micPermissionContinueCta(locale),
                onPressed: _checking ? null : _requestPermission,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: () => context.pop(),
                child: Text(
                  ContentLocaleResolver.micPermissionBackCta(locale),
                  style: StandaloneFlowTypography.captionAction(english: isEn),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
