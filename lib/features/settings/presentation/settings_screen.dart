import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../emoji_speak/domain/emoji_speak_event_themes.dart';
import '../../../core/config/api_config.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/feature_flags_remote_config.dart';
import '../../../core/services/mic_permission_dialog.dart';
import '../../../core/services/notification_permission_dialog.dart';
import '../../../core/services/open_app_settings.dart';
import '../../../domain/entities/entities.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/theme/app_breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../about_you_survey/domain/about_you_survey_gate.dart';
import '../../onboarding_v2/domain/onboarding_v2_state.dart';
import '../../onboarding_v2/domain/onboarding_version.dart';
import '../../clips/clips_debug.dart';
import '../../onboarding_v2/presentation/debug_placement_preview.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page_header.dart';
import '../../../core/widgets/banana_bounce_loading.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../../core/services/device_tts_voice.dart';
import '../../../core/services/playback_clip.dart';
import '../../learn/domain/lesson_teaching_language.dart';
import '../../learn/data/foundation_path_providers.dart';
import '../../ui_v2/domain/ui_version.dart';
import '../../learn/presentation/widgets/foundation_map/path_tutorial.dart';
import '../../live_talk/data/live_talk_repository.dart';
import '../../new_words/domain/new_words_pools.dart';
import '../../streak/presentation/debug_streak_day_picker.dart';
import 'widgets/device_tts_voice_sheet.dart';
import 'widgets/settings_list_tile.dart';
import 'widgets/settings_profile_row.dart';
import 'edit_profile_screen.dart';
import '../../clips/clips_access.dart';
import '../../journey/presentation/widgets/me_sub_page_header.dart';
import '../../main_shell/presentation/main_tab_currency.dart';
import '../../home/presentation/widgets/out_of_bananas_sheet.dart';
import '../../membership/presentation/membership_routes.dart';
import '../../membership/presentation/widgets/presale_debug_panel.dart';
import '../../referral/data/referral_repository.dart';
import '../../referral/presentation/referral_reward_sheet.dart';
import '../../subscription/presentation/subscription_status_sheet.dart';
import '../../subscription/subscription_access.dart';
import '../domain/rate_app.dart';
import '../../live_talk/presentation/live_talk_auto_refresh.dart' show syncLiveTalkPushTopic;
import '../../live_talk/presentation/live_talk_room_alert.dart' show liveTalkRoomAlertsEnabledKey;
import '../../../core/feedback/app_haptics.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with WidgetsBindingObserver {
  bool _refillingBananas = false;
  bool _refillingOtherBananas = false;
  bool _resettingStreak = false;
  bool _resettingProgress = false;
  bool _resettingCourse = false;
  bool _resettingDailySpeak = false;
  bool _resettingPlacementRetest = false;
  bool _clearingFoundationCache = false;
  bool _testingMic = false;
  bool _requestingNotifications = false;
  bool _syncNotifOnResume = false;
  final _otherUserNameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _otherUserNameController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !_syncNotifOnResume) return;
    _syncNotifOnResume = false;
    unawaited(_syncNotificationsIfGranted());
  }

  Future<void> _refillBananas() async {
    if (_refillingBananas) return;
    setState(() => _refillingBananas = true);
    try {
      final prefs = ref.read(sharedPreferencesProvider);
      final profile =
          await ref.read(userRepositoryProvider).refillBananasDebug();
      await hydrateLocalProfileFromServer(prefs, profile);
      await refreshUserProfile(ref);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'เติมกล้วย +${AppConstants.debugBananaRefillAmount} แล้ว',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('เติมกล้วยไม่สำเร็จ: $error'),
          backgroundColor: AppColors.listeningRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _refillingBananas = false);
    }
  }

  Future<void> _refillBananasForOther() async {
    if (_refillingOtherBananas) return;

    final displayName = _otherUserNameController.text.trim();
    if (displayName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('กรุณากรอกชื่อผู้ใช้'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _refillingOtherBananas = true);
    try {
      final result = await ref
          .read(userRepositoryProvider)
          .refillBananasDebugByDisplayName(displayName);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'เติมกล้วยให้ ${result.displayName} แล้ว '
            '(+${result.credited}, ยอดใหม่: ${result.bananaBalance})',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_formatDebugActionError(error)),
          backgroundColor: AppColors.listeningRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _refillingOtherBananas = false);
    }
  }

  String _formatDebugActionError(Object error) {
    if (error is ApiException) return error.message;
    return error.toString();
  }

  Future<void> _resetStreak() async {
    if (_resettingStreak) return;
    setState(() => _resettingStreak = true);
    try {
      final prefs = ref.read(sharedPreferencesProvider);
      final profile = await ref.read(userRepositoryProvider).resetStreakDebug();
      await hydrateLocalProfileFromServer(prefs, profile);
      await refreshUserProfile(ref);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('รีเซ็ต streak แล้ว'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('รีเซ็ต streak ไม่สำเร็จ: $error'),
          backgroundColor: AppColors.listeningRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _resettingStreak = false);
    }
  }

  Future<void> _resetProgress() async {
    if (_resettingProgress) return;
    setState(() => _resettingProgress = true);
    try {
      final prefs = ref.read(sharedPreferencesProvider);
      final profile =
          await ref.read(userRepositoryProvider).resetProgressDebug();
      await hydrateLocalProfileFromServer(prefs, profile);
      await refreshUserProfile(ref);
      await clearLearnPathCaches(ref);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('รีเซ็ตความคืบหน้าซีรีส์แล้ว — เริ่มจากด่านแรกได้เลย'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('รีเซ็ตความคืบหน้าไม่สำเร็จ: $error'),
          backgroundColor: AppColors.listeningRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _resettingProgress = false);
    }
  }

  Future<void> _confirmResetCourse() async {
    if (_resettingCourse) return;
    final locale = ref.read(contentLocaleProvider);
    final picked = await _pickResetCourse(locale);
    if (picked == null || !mounted) return;
    final textStyle = ContentLocaleResolver.isEnglish(locale)
        ? AppTheme.latin
        : AppTheme.thai;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            ContentLocaleResolver.settingsResetCourseTitle(
              locale,
              courseLabel: picked.label,
            ),
            style: textStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.charcoal,
            ),
          ),
          content: Text(
            ContentLocaleResolver.settingsResetCourseBody(
              locale,
              courseLabel: picked.label,
            ),
            style: textStyle(
              fontSize: 15,
              height: 1.45,
              color: AppColors.mutedGray,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                ContentLocaleResolver.isEnglish(locale) ? 'Cancel' : 'ยกเลิก',
                style: textStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.mutedGray,
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(
                ContentLocaleResolver.settingsResetCourseConfirm(locale),
                style: textStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.listeningRed,
                ),
              ),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;
    await _resetCourse(picked);
  }

  Future<({String pathId, String label})?> _pickResetCourse(
    ContentLocale locale,
  ) async {
    final sheetContext = rootNavigatorKey.currentContext ?? context;
    final textStyle = ContentLocaleResolver.isEnglish(locale)
        ? AppTheme.latin
        : AppTheme.thai;
    final options = <({String pathId, String label})>[
      (
        pathId: 'foundation_v7',
        label: ContentLocaleResolver.settingsResetCourseFoundation(locale),
      ),
      (
        pathId: 'adventure_a2',
        label: ContentLocaleResolver.settingsResetCourseAdventure(locale),
      ),
    ];
    return showModalBottomSheet<({String pathId, String label})>(
      context: sheetContext,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Container(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.lg + MediaQuery.paddingOf(sheetCtx).bottom,
          ),
          decoration: const BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
                ContentLocaleResolver.settingsResetCoursePickTitle(locale),
                style: textStyle(
                  fontSize: 18,
                  fontWeight: AppTheme.sectionHeaderWeight,
                  color: AppTheme.h2Color,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              ...options.map((option) {
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(option.label, style: textStyle(fontSize: 16)),
                  onTap: () => Navigator.of(sheetCtx).pop(option),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Future<void> _resetCourse(({String pathId, String label}) course) async {
    if (_resettingCourse) return;
    setState(() => _resettingCourse = true);
    final locale = ref.read(contentLocaleProvider);
    try {
      await ref
          .read(learnPathRepositoryProvider)
          .resetCourse(pathId: course.pathId);
      await clearLearnPathCaches(ref);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ContentLocaleResolver.settingsResetCourseDone(
              locale,
              courseLabel: course.label,
            ),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ContentLocaleResolver.settingsResetCourseFailed(locale),
          ),
          backgroundColor: AppColors.listeningRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _resettingCourse = false);
    }
  }

  Future<void> _resetPlacementRetest() async {
    if (_resettingPlacementRetest) return;
    setState(() => _resettingPlacementRetest = true);
    try {
      final prefs = ref.read(sharedPreferencesProvider);
      final profile =
          await ref.read(userRepositoryProvider).resetPlacementRetestDebug();
      await hydrateLocalProfileFromServer(prefs, profile);
      await refreshUserProfile(ref);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('เคลียร์โควตา Level test แล้ว — ทดสอบใหม่ได้เลย'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_formatDebugActionError(error)),
          backgroundColor: AppColors.listeningRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _resettingPlacementRetest = false);
    }
  }

  Future<void> _resetDailySpeak() async {
    if (_resettingDailySpeak) return;
    setState(() => _resettingDailySpeak = true);
    try {
      final prefs = ref.read(sharedPreferencesProvider);
      await ref.read(userRepositoryProvider).resetDailySpeakDebug();
      await clearDailySpeakLocalState(prefs);
      ref.read(dailySpeakBannerTickProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('รีเซ็ต Daily Speak แล้ว — แบนเนอร์กลับมาแล้ว'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('รีเซ็ต Daily Speak ไม่สำเร็จ: $error'),
          backgroundColor: AppColors.listeningRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _resettingDailySpeak = false);
    }
  }

  Future<void> _clearFoundationPathCache() async {
    if (_clearingFoundationCache) return;
    setState(() => _clearingFoundationCache = true);
    try {
      await clearLearnPathCaches(ref);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ล้าง Foundation path cache แล้ว — จะโหลดจาก API ใหม่'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('ล้าง cache ไม่สำเร็จ: $error'),
          backgroundColor: AppColors.listeningRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _clearingFoundationCache = false);
    }
  }

  void _showComingSoon(String label) {
    final locale = ref.read(contentLocaleProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$label — ${ContentLocaleResolver.settingsComingSoon(locale)}',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Debug-only: request the native in-app review sheet (may no-op).
  Future<void> _debugShowRatePopup() async {
    final ok = await requestNativeInAppReview();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Requested in-app review (OS may hide it)'
              : 'In-app review unavailable',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _debugPreviewStreak() async {
    final day = await showStreakPreviewDayPicker(context);
    if (!mounted || day == null) return;
    await context.push('/debug/streak?day=$day');
  }

  /// Debug-only: preview the banana bounce loading animation.
  void _debugShowLoadingAnimation() {
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: AppColors.creamBackground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Loading animation',
                  style: AppTheme.thai(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.charcoal,
                  ),
                ),
                const SizedBox(height: 20),
                const BananaBounceLoading(size: 160),
                const SizedBox(height: 12),
                Text(
                  'กล้วยเด้ง + เงาย่อขยาย',
                  style: AppTheme.thai(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.mutedGray,
                  ),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(
                    'ปิด',
                    style: AppTheme.thai(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickLanguage(ContentLocale current) async {
    final sheetContext = rootNavigatorKey.currentContext ?? context;
    final selected = await showModalBottomSheet<ContentLocale>(
      context: sheetContext,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final textStyle = ContentLocaleResolver.isEnglish(current)
            ? AppTheme.latin
            : AppTheme.thai;
        return Container(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
          ),
          decoration: const BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
                ContentLocaleResolver.settingsLanguage(current),
                style: textStyle(
                  fontSize: 18,
                  fontWeight: AppTheme.sectionHeaderWeight,
                  color: AppTheme.h2Color,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              ...ContentLocale.values.map((locale) {
                final label = locale == ContentLocale.th
                    ? ContentLocaleResolver.settingsLanguageThai(current)
                    : ContentLocaleResolver.settingsLanguageEnglish(current);
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(label, style: textStyle(fontSize: 16)),
                  trailing: locale == current
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.bananaYellow,
                        )
                      : null,
                  onTap: () => Navigator.of(context).pop(locale),
                );
              }),
            ],
          ),
        );
      },
    );

    if (selected == null || selected == current) return;
    await ref.read(contentLocaleProvider.notifier).setLocale(selected);
  }

  Future<void> _pickUiVersion(UiVersion current, ContentLocale locale) async {
    final sheetContext = rootNavigatorKey.currentContext ?? context;
    final selected = await showModalBottomSheet<UiVersion>(
      context: sheetContext,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final textStyle = ContentLocaleResolver.isEnglish(locale)
            ? AppTheme.latin
            : AppTheme.thai;
        return Container(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
          ),
          decoration: const BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
                ContentLocaleResolver.settingsUiVersion(locale),
                style: textStyle(
                  fontSize: 18,
                  fontWeight: AppTheme.sectionHeaderWeight,
                  color: AppTheme.h2Color,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              ...UiVersion.values.map((version) {
                final label = version == UiVersion.v2
                    ? ContentLocaleResolver.settingsUiVersionV2(locale)
                    : ContentLocaleResolver.settingsUiVersionV1(locale);
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(label, style: textStyle(fontSize: 16)),
                  trailing: version == current
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.bananaYellow,
                        )
                      : null,
                  onTap: () => Navigator.of(context).pop(version),
                );
              }),
            ],
          ),
        );
      },
    );

    if (selected == null || selected == current) return;
    await ref.read(uiVersionProvider.notifier).setVersion(selected);
  }

  Future<void> _pickVoiceSpeed(
    VoiceSpeed current,
    ContentLocale locale,
  ) async {
    final sheetContext = rootNavigatorKey.currentContext ?? context;
    final selected = await showModalBottomSheet<VoiceSpeed>(
      context: sheetContext,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final textStyle = ContentLocaleResolver.isEnglish(locale)
            ? AppTheme.latin
            : AppTheme.thai;
        return Container(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
          ),
          decoration: const BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
                ContentLocaleResolver.settingsVoiceSpeed(locale),
                style: textStyle(
                  fontSize: 18,
                  fontWeight: AppTheme.sectionHeaderWeight,
                  color: AppTheme.h2Color,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              ...VoiceSpeed.values.map((speed) {
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    _voiceSpeedLabel(speed, locale),
                    style: textStyle(fontSize: 16),
                  ),
                  trailing: speed == current
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.bananaYellow,
                        )
                      : null,
                  onTap: () => Navigator.of(context).pop(speed),
                );
              }),
            ],
          ),
        );
      },
    );

    if (selected == null || selected == current) return;
    await ref.read(voiceSpeedProvider.notifier).setSpeed(selected);
  }

  String _voiceSpeedLabel(VoiceSpeed speed, ContentLocale locale) {
    return switch (speed) {
      VoiceSpeed.slow => ContentLocaleResolver.settingsVoiceSpeedSlow(locale),
      VoiceSpeed.normal =>
        ContentLocaleResolver.settingsVoiceSpeedNormal(locale),
      VoiceSpeed.quick =>
        ContentLocaleResolver.settingsVoiceSpeedQuick(locale),
      VoiceSpeed.fast => ContentLocaleResolver.settingsVoiceSpeedFast(locale),
    };
  }

  String _languageLabel(ContentLocale locale) {
    return locale == ContentLocale.th
        ? ContentLocaleResolver.settingsLanguageThai(locale)
        : ContentLocaleResolver.settingsLanguageEnglish(locale);
  }

  String _accountTrailingLabel(
    ContentLocale locale,
    AuthService auth,
    AsyncValue<UserAuthStatus> authStatus,
  ) {
    if (!auth.isAvailable) {
      return ContentLocaleResolver.settingsAccountGuest(locale);
    }
    final status = authStatus.valueOrNull;
    if (auth.isSignedIn && status != null && !status.isGuest) {
      final email = status.email?.trim();
      if (email != null && email.isNotEmpty) return email;
      return ContentLocaleResolver.settingsAccountSection(locale);
    }
    return ContentLocaleResolver.settingsAccountGuest(locale);
  }

  String _lessonLanguageLabel(
    LessonTeachingLanguage language,
    ContentLocale locale,
  ) {
    return language == LessonTeachingLanguage.thai
        ? ContentLocaleResolver.settingsLessonLanguageThai(locale)
        : ContentLocaleResolver.settingsLessonLanguageEnglish(locale);
  }

  Future<void> _pickLessonLanguage(
    LessonTeachingLanguage current,
    ContentLocale locale,
  ) async {
    final sheetContext = rootNavigatorKey.currentContext ?? context;
    final selected = await showModalBottomSheet<LessonTeachingLanguage>(
      context: sheetContext,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final textStyle = ContentLocaleResolver.isEnglish(locale)
            ? AppTheme.latin
            : AppTheme.thai;
        return Container(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
          ),
          decoration: const BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
                ContentLocaleResolver.settingsLessonLanguage(locale),
                style: textStyle(
                  fontSize: 18,
                  fontWeight: AppTheme.sectionHeaderWeight,
                  color: AppTheme.h2Color,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              ...LessonTeachingLanguage.values.map((language) {
                final label = _lessonLanguageLabel(language, locale);
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(label, style: textStyle(fontSize: 16)),
                  trailing: language == current
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.bananaYellow,
                        )
                      : null,
                  onTap: () => Navigator.of(context).pop(language),
                );
              }),
            ],
          ),
        );
      },
    );

    if (selected == null || selected == current) return;
    await ref
        .read(lessonTeachingLanguageProvider.notifier)
        .setLanguage(selected);
  }

  Future<void> _toggleSettingsDebug() async {
    final notifier = ref.read(settingsDebugUnlockedProvider.notifier);
    final wasUnlocked = ref.read(settingsDebugUnlockedProvider);
    await notifier.toggle();
    if (!mounted) return;
    final unlocked = ref.read(settingsDebugUnlockedProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          unlocked
              ? 'เปิด Debug mode แล้ว'
              : (wasUnlocked ? 'ปิด Debug mode แล้ว' : 'Debug mode'),
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  String _deviceVoiceLabel(DeviceTtsVoice? voice) {
    if (voice == null) return 'Auto';
    final name = voice.name;
    if (name.length <= 22) return name;
    return '${name.substring(0, 20)}…';
  }

  Future<void> _testMicrophone() async {
    if (_testingMic) return;
    final locale = ref.read(contentLocaleProvider);
    setState(() => _testingMic = true);
    try {
      final recorder = ref.read(audioRecordingServiceProvider);
      final granted = await recorder.requestPermission();
      if (!mounted) return;
      if (granted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ContentLocaleResolver.settingsMicReady(locale)),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      if (kIsWeb) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ContentLocaleResolver.settingsMicDenied(locale)),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      await showMicBlockedDialog(context: context, locale: locale);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ContentLocaleResolver.settingsMicTestFailed(error, locale),
          ),
          backgroundColor: AppColors.listeningRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _testingMic = false);
    }
  }

  Future<void> _requestNotifications() async {
    if (_requestingNotifications) return;
    final locale = ref.read(contentLocaleProvider);
    setState(() => _requestingNotifications = true);
    try {
      final result =
          await ref.read(notificationServiceProvider).requestPermission();
      if (result.isGranted && result.fcmToken != null) {
        await _syncNotifToken(result.fcmToken);
      }
      if (!mounted) return;
      if (result.needsSettings && !kIsWeb) {
        final open = await showNotificationOffDialog(
          context: context,
          locale: locale,
        );
        if (open && mounted) {
          _syncNotifOnResume = true;
          await openAppSettings();
        }
        return;
      }
      final message = switch (result.outcome) {
        NotificationPermissionOutcome.granted =>
          ContentLocaleResolver.settingsNotifGranted(locale),
        NotificationPermissionOutcome.denied =>
          ContentLocaleResolver.settingsNotifDenied(locale),
        NotificationPermissionOutcome.notDetermined =>
          ContentLocaleResolver.settingsNotifUndetermined(locale),
        NotificationPermissionOutcome.error =>
          ContentLocaleResolver.settingsNotifError(locale),
      };
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${ContentLocaleResolver.settingsNotifError(locale)}: $error',
          ),
          backgroundColor: AppColors.listeningRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _requestingNotifications = false);
    }
  }

  Future<void> _syncNotifToken(String? token) async {
    if (token == null) return;
    final slot =
        ref.read(sharedPreferencesProvider).getString(AppConstants.reminderSlotKey);
    try {
      await ref.read(userRepositoryProvider).syncProfile(
            fcmToken: token,
            platform: defaultTargetPlatform.name,
            reminderSlot: slot == 'morning' || slot == 'noon' || slot == 'evening'
                ? slot
                : null,
          );
    } catch (e) {
      debugPrint('Settings FCM sync failed: $e');
    }
  }

  Future<void> _syncNotificationsIfGranted() async {
    final locale = ref.read(contentLocaleProvider);
    final result =
        await ref.read(notificationServiceProvider).checkPermission();
    if (!mounted || !result.isGranted) return;
    await _syncNotifToken(result.fcmToken);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ContentLocaleResolver.settingsNotifGranted(locale)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _reminderSlotLabel(String? slot, ContentLocale locale) {
    switch (slot) {
      case 'morning':
        return ContentLocaleResolver.settingsReminderMorning(locale);
      case 'noon':
        return ContentLocaleResolver.settingsReminderNoon(locale);
      case 'evening':
        return ContentLocaleResolver.settingsReminderEvening(locale);
      default:
        return ContentLocaleResolver.settingsReminderNotSet(locale);
    }
  }

  Future<void> _pickReminderSlot(ContentLocale locale) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final current = prefs.getString(AppConstants.reminderSlotKey);
    final sheetContext = rootNavigatorKey.currentContext ?? context;
    final selected = await showModalBottomSheet<String>(
      context: sheetContext,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final textStyle = ContentLocaleResolver.isEnglish(locale)
            ? AppTheme.latin
            : AppTheme.thai;
        const slots = ['morning', 'noon', 'evening'];
        return Container(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
          ),
          decoration: const BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
                ContentLocaleResolver.settingsReminderTime(locale),
                style: textStyle(
                  fontSize: 18,
                  fontWeight: AppTheme.sectionHeaderWeight,
                  color: AppTheme.h2Color,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              ...slots.map((slot) {
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    _reminderSlotLabel(slot, locale),
                    style: textStyle(fontSize: 16),
                  ),
                  trailing: slot == current
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.bananaYellow,
                        )
                      : null,
                  onTap: () => Navigator.of(context).pop(slot),
                );
              }),
            ],
          ),
        );
      },
    );
    if (selected == null || selected == current) return;
    await prefs.setString(AppConstants.reminderSlotKey, selected);
    try {
      await ref.read(userRepositoryProvider).syncProfile(
            reminderSlot: selected,
            platform: defaultTargetPlatform.name,
          );
    } catch (e) {
      debugPrint('Reminder slot sync failed: $e');
    }
    if (mounted) setState(() {});
  }

  Future<void> _openDeveloperChat() async {
    final locale = ref.read(contentLocaleProvider);
    final messenger = Uri.parse(AppConstants.developerMessengerUrl);
    final fallback = Uri.parse(AppConstants.developerFacebookFallbackUrl);

    try {
      final launched = await launchUrl(
        messenger,
        mode: LaunchMode.externalApplication,
      );
      if (launched) return;

      await launchUrl(fallback, mode: LaunchMode.externalApplication);
    } catch (_) {
      try {
        await launchUrl(fallback, mode: LaunchMode.externalApplication);
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ContentLocaleResolver.settingsChatOpenFailed(error, locale),
            ),
            backgroundColor: AppColors.listeningRed,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _openBugReport() async {
    final flags = ref.read(featureFlagsProvider).valueOrNull;
    final useLine = FeatureFlags.bugReportUsesLine(flags?.bugReportChannel);
    if (!useLine) {
      if (!mounted) return;
      context.push('/settings/bug-report/tickets');
      return;
    }
    final locale = ref.read(contentLocaleProvider);
    final raw = (flags?.bugReportLineUrl ?? AppConstants.bugReportLineUrl).trim();
    final uri = Uri.tryParse(raw);
    if (uri == null) {
      if (!mounted) return;
      context.push('/settings/bug-report/tickets');
      return;
    }
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (launched) return;
      throw Exception('launchUrl returned false');
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ContentLocaleResolver.settingsChatOpenFailed(error, locale),
          ),
          backgroundColor: AppColors.listeningRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openPrivacyPolicy() async {
    final locale = ref.read(contentLocaleProvider);
    final uri = Uri.parse(AppConstants.privacyPolicyUrl);
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (launched) return;
      throw Exception('launchUrl returned false');
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ContentLocaleResolver.settingsPrivacyOpenFailed(error, locale),
          ),
          backgroundColor: AppColors.listeningRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openRateApp() async {
    final locale = ref.read(contentLocaleProvider);

    // iOS App Store id comes later — Android Play Store first.
    if (defaultTargetPlatform != TargetPlatform.android) {
      _showComingSoon(ContentLocaleResolver.settingsRateApp(locale));
      return;
    }

    final opened = await openAppStoreListing();
    if (opened || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ContentLocaleResolver.settingsRateOpenFailed('Play Store', locale),
        ),
        backgroundColor: AppColors.listeningRed,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(homeProfileProvider);
    final useMock = ref.watch(useMockProvider);
    final ttsMode = ref.watch(ttsModeProvider);
    final contentLocale = ref.watch(contentLocaleProvider);
    final uiVersion = ref.watch(uiVersionProvider);
    final teacherHybridSpeech = ref.watch(teacherHybridSpeechProvider);
    final chatDebugLogs = ref.watch(chatDebugLogsProvider);
    final debugUnlockAllLessons = ref.watch(debugUnlockAllLessonsProvider);
    final debugProGamesUnlocked =
        ref.watch(subscriptionDebugOverrideProvider) == SubscriptionTier.pro;
    final debugForceGcpStt = ref.watch(debugForceGcpSttProvider);
    final debugFoundationPathMap = ref.watch(debugFoundationPathMapProvider);
    final thaiSubtitle = ref.watch(thaiSubtitleProvider);
    final lessonBgmEnabled = ref.watch(lessonBgmEnabledProvider);
    final voiceSpeed = ref.watch(voiceSpeedProvider);
    final lessonTeachingLanguage = ref.watch(lessonTeachingLanguageProvider);
    final settingsDebugUnlocked = ref.watch(settingsDebugUnlockedProvider);
    final deviceVoices = ref.watch(deviceTtsVoiceProvider);
    final authService = ref.watch(authServiceProvider);
    final authStatus = ref.watch(userAuthStatusProvider);
    final showDebug = settingsDebugVisible(settingsDebugUnlocked);
    final packageInfoAsync = ref.watch(packageInfoProvider);
    final layout = AppPageLayout.of(context);
    final pagePad = layout.pagePadding;

    return SafeArea(
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          pagePad,
          AppPageHeaderMetrics.topPadding,
          pagePad,
          AppSpacing.xxl,
        ),
        children: [
          // With the Clips tab on, Settings has no tab of its own — it opens
          // from Me's gear, so it gets a back button instead of the tab header.
          if (clipsVisible(
            ref.watch(featureFlagsProvider).valueOrNull,
            environment: ref.watch(apiEnvironmentProvider),
          ))
            MeSubPageHeader(
              title: ContentLocaleResolver.settingsTitle(contentLocale),
              // ListView already applies pagePad — don't inset Back twice.
              horizontalPadding: 0,
            )
          else
            AppPageHeader.title(
              locale: contentLocale,
              title: ContentLocaleResolver.settingsTitle(contentLocale),
              bananaBalance: profile.bananaBalance,
              bananaSeedBalance: profile.bananaSeedBalance,
              subscription: ref.watch(effectiveSubscriptionProvider),
              onBananaTap: () => openMainTabBananaSheet(context),
              onSeedTap: () => openMainTabSeedSheet(context),
            ),
          SizedBox(height: layout.sectionGap),
          // Profile card moved to the Edit profile page (opens from Me too).
          SettingsProfileRow(
            userName: profile.userName,
            locale: contentLocale,
            onTap: () => context.push(EditProfileScreen.route),
          ),
          SizedBox(height: layout.sectionGap),
          SettingsSectionCard(
            title: ContentLocaleResolver.settingsAccountSection(contentLocale),
            titleIcon: Icons.person_outline_rounded,
            locale: contentLocale,
            children: [
              SettingsListTile(
                locale: contentLocale,
                icon: Icons.account_circle_outlined,
                label:
                    ContentLocaleResolver.settingsAccountSection(contentLocale),
                value: _accountTrailingLabel(
                  contentLocale,
                  authService,
                  authStatus,
                ),
                onTap: () => context.push('/settings/account'),
              ),
            ],
          ),
          // Upgrade, LINE community and "enter a friend's code" moved to Me.
          SizedBox(height: layout.sectionGap),
          SettingsSectionCard(
            title: ContentLocaleResolver.settingsLearningSection(contentLocale),
            titleIcon: Icons.menu_book_outlined,
            locale: contentLocale,
            children: [
              SettingsListTile(
                locale: contentLocale,
                icon: Icons.language_outlined,
                label: ContentLocaleResolver.settingsLanguage(contentLocale),
                value: _languageLabel(contentLocale),
                onTap: () => _pickLanguage(contentLocale),
              ),
              SettingsListTile(
                locale: contentLocale,
                icon: Icons.dashboard_customize_outlined,
                label: ContentLocaleResolver.settingsUiVersion(contentLocale),
                value: uiVersion == UiVersion.v2
                    ? ContentLocaleResolver.settingsUiVersionV2(contentLocale)
                    : ContentLocaleResolver.settingsUiVersionV1(contentLocale),
                onTap: () => _pickUiVersion(uiVersion, contentLocale),
              ),
              SettingsListTile(
                locale: contentLocale,
                icon: Icons.record_voice_over_outlined,
                label:
                    ContentLocaleResolver.settingsLessonLanguage(contentLocale),
                value: _lessonLanguageLabel(
                  lessonTeachingLanguage,
                  contentLocale,
                ),
                onTap: () => _pickLessonLanguage(
                  lessonTeachingLanguage,
                  contentLocale,
                ),
              ),
              SettingsListTile(
                locale: contentLocale,
                icon: Icons.mic_outlined,
                label:
                    ContentLocaleResolver.settingsTestMicrophone(contentLocale),
                onTap: _testingMic ? null : _testMicrophone,
              ),
              SettingsListTile(
                locale: contentLocale,
                icon: Icons.subtitles_outlined,
                label:
                    ContentLocaleResolver.settingsThaiSubtitle(contentLocale),
                value: thaiSubtitle
                    ? ContentLocaleResolver.settingsOn(contentLocale)
                    : ContentLocaleResolver.settingsOff(contentLocale),
                onTap: () {
                  ref
                      .read(thaiSubtitleProvider.notifier)
                      .setEnabled(!thaiSubtitle);
                },
              ),
              SettingsListTile(
                locale: contentLocale,
                icon: Icons.speed_rounded,
                label: ContentLocaleResolver.settingsVoiceSpeed(contentLocale),
                value: _voiceSpeedLabel(voiceSpeed, contentLocale),
                onTap: () => _pickVoiceSpeed(voiceSpeed, contentLocale),
              ),
              SettingsListTile(
                locale: contentLocale,
                icon: Icons.music_note_outlined,
                label: ContentLocaleResolver.settingsLessonBgm(contentLocale),
                value: lessonBgmEnabled
                    ? ContentLocaleResolver.settingsOn(contentLocale)
                    : ContentLocaleResolver.settingsOff(contentLocale),
                onTap: () {
                  ref
                      .read(lessonBgmEnabledProvider.notifier)
                      .setEnabled(!lessonBgmEnabled);
                },
              ),
              SettingsListTile(
                locale: contentLocale,
                icon: Icons.restart_alt_rounded,
                label: ContentLocaleResolver.settingsResetCourse(contentLocale),
                enabled: !_resettingCourse,
                onTap: () => unawaited(_confirmResetCourse()),
              ),
            ],
          ),
          SizedBox(height: layout.sectionGap),
          SettingsSectionCard(
            title: ContentLocaleResolver.settingsGeneralSection(contentLocale),
            titleIcon: Icons.settings_outlined,
            locale: contentLocale,
            children: [
              SettingsListTile(
                locale: contentLocale,
                icon: Icons.notifications_outlined,
                label:
                    ContentLocaleResolver.settingsNotifications(contentLocale),
                onTap: _requestingNotifications ? null : _requestNotifications,
              ),
              SettingsListTile(
                locale: contentLocale,
                icon: Icons.schedule_outlined,
                label: ContentLocaleResolver.settingsReminderTime(
                  contentLocale,
                ),
                value: _reminderSlotLabel(
                  ref
                      .watch(sharedPreferencesProvider)
                      .getString(AppConstants.reminderSlotKey),
                  contentLocale,
                ),
                onTap: () => _pickReminderSlot(contentLocale),
              ),
              Builder(builder: (context) {
                final prefs = ref.watch(sharedPreferencesProvider);
                final on =
                    prefs.getBool(liveTalkRoomAlertsEnabledKey) ?? true;
                final en = ContentLocaleResolver.isEnglish(contentLocale);
                // In-app banner + push when someone opens a Live Talk room.
                return SettingsListTile(
                  locale: contentLocale,
                  icon: Icons.headset_mic_outlined,
                  label: en ? 'Live Talk room alerts' : 'แจ้งเตือนห้อง Live Talk',
                  value: on ? (en ? 'On' : 'เปิด') : (en ? 'Off' : 'ปิด'),
                  showChevron: false,
                  onTap: () async {
                    AppHaptics.selection();
                    await prefs.setBool(liveTalkRoomAlertsEnabledKey, !on);
                    // Same toggle covers the "room opened" push.
                    syncLiveTalkPushTopic(enabled: !on);
                    if (mounted) setState(() {});
                  },
                );
              }),
              SettingsListTile(
                locale: contentLocale,
                icon: Icons.star_outline_rounded,
                label: ContentLocaleResolver.settingsRateApp(contentLocale),
                onTap: _openRateApp,
              ),
              SettingsListTile(
                locale: contentLocale,
                icon: Icons.chat_bubble_outline_rounded,
                label:
                    ContentLocaleResolver.settingsChatDeveloper(contentLocale),
                onTap: _openDeveloperChat,
              ),
              SettingsListTile(
                locale: contentLocale,
                icon: Icons.bug_report_outlined,
                label: ContentLocaleResolver.settingsBugReport(contentLocale),
                onTap: () => unawaited(_openBugReport()),
              ),
              SettingsListTile(
                locale: contentLocale,
                icon: Icons.shield_outlined,
                label:
                    ContentLocaleResolver.settingsPrivacyPolicy(contentLocale),
                onTap: _openPrivacyPolicy,
              ),
              SettingsListTile(
                locale: contentLocale,
                icon: Icons.description_outlined,
                label: ContentLocaleResolver.settingsTermsOfService(
                  contentLocale,
                ),
                onTap: () => _showComingSoon(
                  ContentLocaleResolver.settingsTermsOfService(contentLocale),
                ),
                onDoubleTap: () => unawaited(_toggleSettingsDebug()),
              ),
              SettingsListTile(
                locale: contentLocale,
                icon: Icons.info_outline_rounded,
                label: ContentLocaleResolver.settingsAppVersion(contentLocale),
                value: packageInfoAsync.when(
                  data: (info) {
                    final env = showDebug || kDebugMode
                        ? ' · ${ref.watch(apiEnvironmentProvider).label}'
                        : '';
                    return '${info.version}$env';
                  },
                  loading: () => '…',
                  error: (_, __) => '—',
                ),
                showChevron: false,
              ),
            ],
          ),
          if (showDebug) ...[
            SizedBox(height: layout.sectionGap),
            FlatCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Debug',
                    style: AppTheme.thai(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text('โหมด: ${useMock ? 'Mock' : 'API'}'),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'API: ${ref.watch(apiEnvironmentProvider).label}',
                    style: AppTheme.thai(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    ref.watch(apiEnvironmentProvider).url,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ...ApiEnvironment.values.map((env) {
                    final selected = ref.watch(apiEnvironmentProvider);
                    return RadioListTile<ApiEnvironment>(
                      contentPadding: EdgeInsets.zero,
                      title: Text(env.title),
                      subtitle: Text(
                        env == ApiEnvironment.local
                            ? '${env.url} · iOS simulator ใช้ prod แทน localhost'
                            : env.url,
                        style: const TextStyle(fontSize: 11),
                      ),
                      value: env,
                      groupValue: selected,
                      onChanged: (value) async {
                        if (value == null) return;
                        await ref
                            .read(apiEnvironmentProvider.notifier)
                            .setEnvironment(value);
                        ref.invalidate(userProfileProvider);
                        ref.invalidate(liveTalkRoomsProvider);
                        ref.invalidate(foundationV2PathProvider);
                        ref.invalidate(adventureA2PathProvider);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'API → ${value.title} (${value.label})',
                            ),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                    );
                  }),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'หน้าบทเรียน',
                    style: AppTheme.thai(fontWeight: FontWeight.w700),
                  ),
                  RadioListTile<UiVersion>(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('หน้าเดิม (v1)'),
                    value: UiVersion.v1,
                    groupValue: uiVersion,
                    onChanged: (value) {
                      if (value != null) {
                        ref.read(uiVersionProvider.notifier).setVersion(value);
                      }
                    },
                  ),
                  RadioListTile<UiVersion>(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('หน้าใหม่ (v2)'),
                    subtitle: const Text(
                      'บทเรียนและเกมใน Path · ใช้ได้ทั้ง stg และ prod',
                    ),
                    value: UiVersion.v2,
                    groupValue: uiVersion,
                    onChanged: (value) {
                      if (value != null) {
                        ref.read(uiVersionProvider.notifier).setVersion(value);
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  RadioListTile<TtsMode>(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Gemini Direct'),
                    value: TtsMode.client,
                    groupValue: ttsMode,
                    onChanged: (value) {
                      if (value != null) {
                        ref.read(ttsModeProvider.notifier).setMode(value);
                      }
                    },
                  ),
                  RadioListTile<TtsMode>(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Google Cloud TTS'),
                    subtitle: const Text(
                      'Client-direct · pipelined stream · gemini-2.5-flash-tts',
                    ),
                    value: TtsMode.cloud,
                    groupValue: ttsMode,
                    onChanged: (value) {
                      if (value != null) {
                        ref.read(ttsModeProvider.notifier).setMode(value);
                      }
                    },
                  ),
                  RadioListTile<TtsMode>(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Google Cloud TTS · gRPC stream'),
                    subtitle: const Text(
                      'StreamingSynthesize ตรงไป Google · ไม่ผ่าน Railway',
                    ),
                    value: TtsMode.cloudGrpc,
                    groupValue: ttsMode,
                    onChanged: (value) {
                      if (value != null) {
                        ref.read(ttsModeProvider.notifier).setMode(value);
                      }
                    },
                  ),
                  RadioListTile<TtsMode>(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('th-TH-Standard-A'),
                    subtitle: Text(
                      'ทั้งประโยค ทั้งไทยและอังกฤษ · คิดตามตัวอักษร',
                      style: AppTheme.thai(fontSize: 12),
                    ),
                    value: TtsMode.waveNet,
                    groupValue: ttsMode,
                    onChanged: (value) {
                      if (value != null) {
                        ref.read(ttsModeProvider.notifier).setMode(value);
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.tonalIcon(
                      onPressed: () {
                        unawaited(
                          ref
                              .read(audioPlaybackServiceProvider)
                              .playClipSequence(
                            clips: const [
                              TtsPlaybackClip(
                                'สวัสดีครับ วันนี้เราจะฝึกประโยค Hello, nice to meet you.',
                              ),
                            ],
                            ttsModeOverride: TtsMode.waveNet,
                          ),
                        );
                      },
                      icon: const Text('🔊'),
                      label: Text(
                        'ฟังตัวอย่าง Standard-A',
                        style: AppTheme.thai(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  if (chatDebugLogs)
                    RadioListTile<TtsMode>(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Gemini Server'),
                      value: TtsMode.server,
                      groupValue: ttsMode,
                      onChanged: (value) {
                        if (value != null) {
                          ref.read(ttsModeProvider.notifier).setMode(value);
                        }
                      },
                    ),
                  RadioListTile<TtsMode>(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('เสียงเครื่อง'),
                    subtitle:
                        const Text('เสียงเดียวทั้งประโยค (Android default)'),
                    value: TtsMode.device,
                    groupValue: ttsMode,
                    onChanged: (value) {
                      if (value != null) {
                        ref.read(ttsModeProvider.notifier).setMode(value);
                      }
                    },
                  ),
                  RadioListTile<TtsMode>(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('เสียงเครื่อง · สลับภาษา auto'),
                    subtitle: const Text(
                      'สลับ th/en ตาม segment แบบ iOS — ใช้ลองกับ lesson',
                    ),
                    value: TtsMode.deviceAuto,
                    groupValue: ttsMode,
                    onChanged: (value) {
                      if (value != null) {
                        ref.read(ttsModeProvider.notifier).setMode(value);
                      }
                    },
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Device voice — English'),
                    subtitle: Text(_deviceVoiceLabel(deviceVoices.english)),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => showDeviceTtsVoiceSheet(
                      context,
                      thai: false,
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Device voice — ไทย'),
                    subtitle: Text(_deviceVoiceLabel(deviceVoices.thai)),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => showDeviceTtsVoiceSheet(
                      context,
                      thai: true,
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('พูดไทย-อังกฤษสลับ'),
                    subtitle: const Text(
                      'พี่บีพูดแบบ onboard — อ่านอังกฤษแล้วตามด้วยไทย',
                    ),
                    value: teacherHybridSpeech,
                    onChanged: (value) {
                      ref
                          .read(teacherHybridSpeechProvider.notifier)
                          .setEnabled(value);
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('แสดง system logs'),
                    subtitle: const Text(
                      'รวม debug หมวด tutor turn และแหล่งเสียง cache / tts / stitch',
                    ),
                    value: chatDebugLogs,
                    onChanged: (value) {
                      ref
                          .read(chatDebugLogsProvider.notifier)
                          .setEnabled(value);
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('ปลดล็อกทุกบท'),
                    subtitle: const Text(
                      'เปิดทุก chapter / review / challenge / Emoji Speak ใน Learn',
                    ),
                    value: debugUnlockAllLessons,
                    onChanged: (value) {
                      ref
                          .read(debugUnlockAllLessonsProvider.notifier)
                          .setEnabled(value);
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('ปลดล็อกเกม Pro (ทดสอบ)'),
                    subtitle: const Text(
                      'เปิด in · on · at, Time Hop และ Pronunciation ชั่วคราว',
                    ),
                    secondary: const Icon(Icons.lock_open_rounded),
                    value: debugProGamesUnlocked,
                    onChanged: (value) {
                      ref
                          .read(subscriptionDebugOverrideProvider.notifier)
                          .state = value ? SubscriptionTier.pro : null;
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('บังคับ STT = GCP'),
                    subtitle: const Text(
                      'ข้าม Groq ถอดเสียงผ่าน Banana API / Google Speech — เทส fallback',
                    ),
                    value: debugForceGcpStt,
                    onChanged: (value) {
                      ref
                          .read(debugForceGcpSttProvider.notifier)
                          .setEnabled(value);
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Foundation path map UI'),
                    subtitle: const Text(
                      'ค่าเริ่มต้นเปิด — ปิดแล้วหน้า Learn Basics กลับไปใช้ accordion เดิม',
                    ),
                    value: debugFoundationPathMap,
                    onChanged: (value) {
                      ref
                          .read(debugFoundationPathMapProvider.notifier)
                          .setEnabled(value);
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Clips: cursor คำที่กำลังอ่าน'),
                    subtitle: const Text(
                      'ไฮไลต์คำใน Transcript ตามเสียง (เวลาต่อคำเป็นค่าประมาณ)',
                    ),
                    value: ref.watch(clipsWordCursorProvider),
                    onChanged: (value) {
                      ref
                          .read(clipsWordCursorProvider.notifier)
                          .setEnabled(value);
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Videos: ธีมดำ (ค่าเริ่มต้นเปิด)'),
                    subtitle: const Text(
                      'หน้า Videos + แถบล่างเป็นสีดำเฉพาะตอนอยู่แท็บนี้',
                    ),
                    value: ref.watch(clipsDarkThemeProvider),
                    onChanged: (value) {
                      ref
                          .read(clipsDarkThemeProvider.notifier)
                          .setEnabled(value);
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.tonalIcon(
                    onPressed: () => context.push('/debug/iap'),
                    icon: const Text('🛒'),
                    label: Text(
                      'Preview IAP (Banana Shop)',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const PresaleDebugPanel(),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.tonalIcon(
                    onPressed: () => context.push('/debug/welcome'),
                    icon: const Text('👋'),
                    label: Text(
                      'Onboarding: หน้า Landing',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.tonalIcon(
                    onPressed: () => context.push('/debug/onboarding-v2'),
                    icon: const Text('🆕'),
                    label: Text(
                      'Onboarding v2 (preview ไม่บันทึก)',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.tonalIcon(
                    onPressed: () => context.push('/debug/onboarding-beach'),
                    icon: const Text('🏖️'),
                    label: Text(
                      'Onboarding ริมหาด (preview ไม่บันทึก)',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.tonalIcon(
                    onPressed: () => context.push('/debug/onboarding-v3'),
                    icon: const Text('🔔'),
                    label: Text(
                      'Onboarding v3 (preview ไม่บันทึก)',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.tonalIcon(
                    onPressed: () {
                      ref.read(onboardingV2Provider.notifier).startPreview();
                      context.push('/debug/onboarding-v3/notify');
                    },
                    icon: const Text('🔔'),
                    label: Text(
                      'Onboarding v3 · หน้าแจ้งเตือน',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.tonalIcon(
                    onPressed: () async {
                      final prefs = ref.read(sharedPreferencesProvider);
                      await prefs.setBool(
                        AppConstants.pathTutorialDebugReplayKey,
                        true,
                      );
                      await prefs.setBool(
                        AppConstants.pathTutorialDoneKey,
                        false,
                      );
                      ref.read(pathTutorialReplayTickProvider.notifier).state++;
                      if (!context.mounted) return;
                      context.go('/train');
                    },
                    icon: const Text('🍌'),
                    label: Text(
                      'Path tutorial (เล่นอีกครั้ง)',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.tonalIcon(
                    onPressed: () => showDebugPlacementPreviewSheet(context, ref),
                    icon: const Text('🎯'),
                    label: Text(
                      'Level test: ดูผล + tutorial ตามระดับ',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.tonalIcon(
                    onPressed: () => context.push(
                      '${OnboardingV2Routes.placement}?from=debug',
                    ),
                    icon: const Text('📏'),
                    label: Text(
                      'Level test (ข้ามกล้วย / ไม่นับโควตาเดือน)',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.tonalIcon(
                    onPressed: _resettingPlacementRetest
                        ? null
                        : () => unawaited(_resetPlacementRetest()),
                    icon: _resettingPlacementRetest
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('🔓'),
                    label: Text(
                      _resettingPlacementRetest
                          ? 'กำลังเคลียร์ Level test...'
                          : 'เคลียร์ Level test (ปลดล็อก 30 วัน)',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Invite V2',
                    style: AppTheme.thai(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  FilledButton.tonalIcon(
                    onPressed: () => context.push('/invite'),
                    icon: const Text('🤝'),
                    label: Text(
                      'Invite: หน้าชวนเพื่อน (Pro 30 วัน)',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.tonalIcon(
                    onPressed: () => context.push(
                      '/referral-code?code=BANANA-K7Q2&source=link'
                      '&next=${Uri.encodeComponent('/settings')}',
                    ),
                    icon: const Text('🎁'),
                    label: Text(
                      'Invite: หน้ากรอกโค้ด (รับคูปอง 10%)',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.tonalIcon(
                    onPressed: () => context.push(
                      '/referral-code?preview=coupon_success'
                      '&next=${Uri.encodeComponent('/settings')}',
                    ),
                    icon: const Text('🎟️'),
                    label: Text(
                      'Invite: หน้าคูปองพร้อมแล้ว',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.tonalIcon(
                    onPressed: () => showModalBottomSheet<Object?>(
                      context: context,
                      useRootNavigator: true,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => const ReferralRewardSheet(
                        reward: ReferralUnseenReward(
                          referralId: 'debug',
                          displayName: 'มะลิ',
                          avatarId: null,
                          proDays: 30,
                        ),
                      ),
                    ),
                    icon: const Text('🏅'),
                    label: Text(
                      'Invite: sheet ได้ Pro 30 วัน',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.tonalIcon(
                    onPressed: () =>
                        context.push(MembershipRoutes.plansFor()),
                    icon: const Text('💎'),
                    label: Text(
                      'Invite: หน้าเลือกแพ็ก Pro / Pro Max',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Builder(
                    builder: (context) {
                      final forced =
                          ref.watch(inviteCouponDebugOverrideProvider) != null;
                      return FilledButton.tonalIcon(
                        onPressed: () {
                          final notifier = ref.read(
                            inviteCouponDebugOverrideProvider.notifier,
                          );
                          if (forced) {
                            notifier.state = null;
                          } else {
                            notifier.state = InviteCoupon(
                              active: true,
                              percent: 10,
                              offeringId: 'invite_10',
                              expiresAt: DateTime.now()
                                  .add(const Duration(days: 30))
                                  .toIso8601String(),
                            );
                          }
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                content: Text(
                                  forced
                                      ? 'ปิดป้ายคูปอง debug แล้ว'
                                      : 'เปิดป้ายคูปอง 10% บน Me / หน้าแพ็กแล้ว',
                                  style: AppTheme.thai(),
                                ),
                              ),
                            );
                        },
                        icon: Text(forced ? '✅' : '🏷️'),
                        label: Text(
                          forced
                              ? 'Invite: ปิดป้ายคูปอง debug'
                              : 'Invite: บังคับโชว์ป้ายคูปอง 10%',
                          style: AppTheme.thai(fontWeight: FontWeight.w700),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.tonalIcon(
                    onPressed: () => showOutOfBananasSheet(context, cost: 5),
                    icon: const Text('🪫'),
                    label: Text(
                      'Popup กล้วยไม่พอ',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.tonalIcon(
                    onPressed: () => showSubscriptionStatusSheet(
                      context,
                      ref.read(effectiveSubscriptionProvider),
                    ),
                    icon: const Text('✨'),
                    label: Text(
                      'Subscription: sheet สถานะ (ของจริง)',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      for (final tier in const [
                        SubscriptionTier.pro,
                        SubscriptionTier.proMax,
                      ]) ...[
                        Expanded(
                          child: FilledButton.tonal(
                            onPressed: () => showSubscriptionStatusSheet(
                              context,
                              SubscriptionStatus(
                                tier: tier,
                                expiresAt: DateTime.now()
                                    .add(const Duration(days: 365)),
                              ),
                            ),
                            child: Text(
                              tier == SubscriptionTier.pro
                                  ? 'Sheet Pro 🧙'
                                  : 'Sheet Pro Max 👑',
                              style: AppTheme.thai(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                        if (tier == SubscriptionTier.pro)
                          const SizedBox(width: AppSpacing.sm),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.tonalIcon(
                    onPressed: () => context.push(
                      '/learn/new-words/${NewWordsPools.demoPoolId}/intro',
                    ),
                    icon: const Text('W✦'),
                    label: Text(
                      'Play New Words demo',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Consumer(
                    builder: (context, ref, _) {
                      final on = ref.watch(emojiSpeakDebugThemeProvider) ==
                          EmojiSpeakEventThemes.christmasId;
                      return FilledButton.tonalIcon(
                        onPressed: () {
                          ref.read(emojiSpeakDebugThemeProvider.notifier).state =
                              on ? null : EmojiSpeakEventThemes.christmasId;
                          if (!on) context.push('/games/emoji-speak');
                        },
                        icon: const Text('🎄'),
                        label: Text(
                          on
                              ? 'ปิด Emoji Speak ธีมคริสต์มาส (debug)'
                              : 'เปิด Emoji Speak ธีมคริสต์มาส (debug)',
                          style: AppTheme.thai(fontWeight: FontWeight.w700),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.tonalIcon(
                    onPressed: () => unawaited(_debugPreviewStreak()),
                    icon: const Text('🌳'),
                    label: Text(
                      'Preview streak screen',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.tonalIcon(
                    onPressed: () => context.push('/debug/weekly-report'),
                    icon: const Text('📊'),
                    label: Text(
                      'Preview weekly report',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.tonalIcon(
                    onPressed: _refillingBananas ? null : _refillBananas,
                    icon: _refillingBananas
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('🍌'),
                    label: Text(
                      _refillingBananas
                          ? 'กำลังเติมกล้วย...'
                          : 'เติมกล้วย (+${AppConstants.debugBananaRefillAmount})',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _otherUserNameController,
                    enabled: !_refillingOtherBananas,
                    decoration: InputDecoration(
                      labelText: 'ชื่อผู้ใช้ (displayName)',
                      hintText: 'เติมกล้วยให้ user อื่น',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      isDense: true,
                    ),
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _refillBananasForOther(),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.tonalIcon(
                    onPressed:
                        _refillingOtherBananas ? null : _refillBananasForOther,
                    icon: _refillingOtherBananas
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('🍌'),
                    label: Text(
                      _refillingOtherBananas
                          ? 'กำลังเติมให้ user อื่น...'
                          : 'เติมกล้วยให้ user นี้ (+${AppConstants.debugBananaRefillAmount})',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.tonalIcon(
                    onPressed: _resettingStreak ? null : _resetStreak,
                    icon: _resettingStreak
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('🔥'),
                    label: Text(
                      _resettingStreak
                          ? 'กำลังรีเซ็ต streak...'
                          : 'รีเซ็ต streak',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.tonalIcon(
                    onPressed: _resettingDailySpeak ? null : _resetDailySpeak,
                    icon: _resettingDailySpeak
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('🗣️'),
                    label: Text(
                      _resettingDailySpeak
                          ? 'กำลังรีเซ็ต Daily Speak...'
                          : 'รีเซ็ต Daily Speak',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.tonalIcon(
                    onPressed: () => context.push(
                      '/english-level-survey?next=${Uri.encodeComponent('/settings')}',
                    ),
                    icon: const Text('📊'),
                    label: Text(
                      'English level survey',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (isAboutYouSurveyEnabled) ...[
                    FilledButton.tonalIcon(
                      onPressed: () => context.push(
                        '/about-you-survey?next=${Uri.encodeComponent('/settings')}',
                      ),
                      icon: const Text('🧑'),
                      label: Text(
                        'Survey เพศ / อายุ',
                        style: AppTheme.thai(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  FilledButton.tonalIcon(
                    onPressed: () => context.push(
                      '/acquisition-source-survey?next=${Uri.encodeComponent('/settings')}',
                    ),
                    icon: const Text('🍌'),
                    label: Text(
                      'Acquisition source survey',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.tonalIcon(
                    onPressed: () => unawaited(_debugShowRatePopup()),
                    icon: const Text('⭐'),
                    label: Text(
                      'Request in-app review',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.tonalIcon(
                    onPressed: () => context.push(
                      Uri(
                        path: '/lesson-rating',
                        queryParameters: {
                          'lessonId': 'greetings',
                          'next': '/settings',
                        },
                      ).toString(),
                    ),
                    icon: const Text('📝'),
                    label: Text(
                      'Lesson rating screen',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.tonalIcon(
                    onPressed: _debugShowLoadingAnimation,
                    icon: const Text('🍌'),
                    label: Text(
                      'Show loading animation',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.tonalIcon(
                    onPressed: _clearingFoundationCache
                        ? null
                        : _clearFoundationPathCache,
                    icon: _clearingFoundationCache
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.cached_outlined),
                    label: Text(
                      _clearingFoundationCache
                          ? 'กำลังล้าง Foundation cache...'
                          : 'Clear Foundation path cache',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton.tonalIcon(
                    onPressed: _resettingProgress ? null : _resetProgress,
                    icon: _resettingProgress
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('🔄'),
                    label: Text(
                      _resettingProgress
                          ? 'กำลังรีเซ็ตความคืบหน้า...'
                          : 'รีเซ็ตความคืบหน้าซีรีส์',
                      style: AppTheme.thai(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
