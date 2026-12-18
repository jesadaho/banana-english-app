import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/notification_permission_dialog.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/open_app_settings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/standalone_flow_typography.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../about_you_survey/domain/about_you_survey_gate.dart';

class NotificationIntroScreen extends ConsumerStatefulWidget {
  const NotificationIntroScreen({super.key});

  @override
  ConsumerState<NotificationIntroScreen> createState() =>
      _NotificationIntroScreenState();
}

class _NotificationIntroScreenState
    extends ConsumerState<NotificationIntroScreen> with WidgetsBindingObserver {
  /// The native prompt can stall (no Play services, missing APNS token), so
  /// never leave the button spinning forever.
  static const _requestTimeout = Duration(seconds: 20);
  static const _syncTimeout = Duration(seconds: 8);

  bool _loading = false;
  bool _needsSettings = false;
  String? _message;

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
      unawaited(_recheckPermission());
    }
  }

  static String get _nextRoute => routeAfterNotificationIntro;

  Future<void> _recheckPermission() async {
    if (_loading) return;

    final result =
        await ref.read(notificationServiceProvider).checkPermission();
    if (!mounted) return;

    if (result.isGranted) {
      await _syncToken(result.fcmToken);
      if (mounted) context.go(_nextRoute);
    }
  }

  Future<void> _syncToken(String? token) async {
    if (token == null) return;
    try {
      await ref
          .read(userRepositoryProvider)
          .syncProfile(
            fcmToken: token,
            platform: defaultTargetPlatform.name,
          )
          .timeout(_syncTimeout);
    } catch (e, st) {
      debugPrint('FCM token sync failed: $e\n$st');
    }
  }

  Future<void> _onAllow() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _needsSettings = false;
      _message = null;
    });

    NotificationPermissionResult result;
    try {
      result = await ref
          .read(notificationServiceProvider)
          .requestPermission()
          .timeout(_requestTimeout);
    } catch (e, st) {
      debugPrint('Notification permission request failed: $e\n$st');
      result = const NotificationPermissionResult(
        outcome: NotificationPermissionOutcome.error,
      );
    }
    if (!mounted) return;

    if (!result.isGranted &&
        result.outcome == NotificationPermissionOutcome.error) {
      // Timeout can happen after the user already tapped Allow.
      result = await ref.read(notificationServiceProvider).checkPermission();
    }
    if (!mounted) return;

    if (result.isGranted) {
      await _syncToken(result.fcmToken);
      if (mounted) context.go(_nextRoute);
      return;
    }

    final locale = ref.read(contentLocaleProvider);
    setState(() {
      _loading = false;
      _needsSettings = result.needsSettings;
      _message = result.needsSettings
          ? ContentLocaleResolver.notificationIntroBlocked(locale)
          : ContentLocaleResolver.notificationIntroFailed(locale);
    });
    if (result.needsSettings && mounted) {
      final open = await showNotificationOffDialog(
        context: context,
        locale: locale,
      );
      if (open && mounted) await _openSettings();
    }
  }

  Future<void> _openSettings() => openAppSettings();

  void _onSkip() => context.go(_nextRoute);

  Color get _messageColor =>
      _needsSettings ? AppColors.listeningRed : AppColors.landingBrown;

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
            children: [
              const SizedBox(height: AppSpacing.xl),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset(
                      'assets/images/notification_intro_hero.webp',
                      height: 180,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      ContentLocaleResolver.notificationIntroTitle(locale),
                      textAlign: TextAlign.center,
                      style: StandaloneFlowTypography.title(english: isEn),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      ContentLocaleResolver.notificationIntroBody(locale),
                      textAlign: TextAlign.center,
                      style: StandaloneFlowTypography.subtitle(english: isEn),
                    ),
                    if (_message != null) ...[
                      const SizedBox(height: AppSpacing.lg),
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: _messageColor.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _messageColor.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Text(
                          _message!,
                          textAlign: TextAlign.center,
                          style: StandaloneFlowTypography.alert(
                            english: isEn,
                            color: _messageColor,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (_needsSettings)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: OutlinedButton.icon(
                    onPressed: _loading ? null : _openSettings,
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
                label: _loading
                    ? ContentLocaleResolver.notificationIntroEnabling(locale)
                    : _needsSettings
                        ? ContentLocaleResolver.micPermissionTryAgainCta(locale)
                        : ContentLocaleResolver.notificationIntroAllowCta(
                            locale,
                          ),
                enabled: !_loading,
                onPressed: _loading ? null : _onAllow,
                leading: _loading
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
                onPressed: _loading ? null : _onSkip,
                child: Text(
                  ContentLocaleResolver.notificationIntroLaterCta(locale),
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
