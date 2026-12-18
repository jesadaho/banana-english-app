import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/named_sentence_speech.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../emoji_speak/domain/emoji_speak_endless_progress.dart';
import '../../explain_it/domain/explain_it_progress.dart';
import '../../journey/presentation/widgets/me_sub_page_header.dart';
import 'widgets/choose_avatar_bottom_sheet.dart';

/// Design 04 · "แก้ไขโปรไฟล์": character + display name, Save at the bottom.
/// Same data and save flow the Settings profile card used (name → server,
/// name voice clip, leaderboards refresh); the character picker is the
/// existing sheet.
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  static const route = '/me/edit';

  static String title(ContentLocale locale) =>
      ContentLocaleResolver.isEnglish(locale) ? 'Edit profile' : 'แก้ไขโปรไฟล์';

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  late final TextEditingController _name = TextEditingController(
    text: _initialName(),
  );
  bool _saving = false;

  String _initialName() {
    final n = ref.read(homeProfileProvider).userName.trim();
    if (n == 'เพื่อน') return ''; // local placeholder, not a real name
    if (n.length <= AppConstants.displayNameMaxLength) return n;
    return n.substring(0, AppConstants.displayNameMaxLength);
  }

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _canSave {
    final n = _name.text.trim();
    return !_saving &&
        n.isNotEmpty &&
        n != ref.read(homeProfileProvider).userName.trim();
  }

  Future<void> _save() async {
    final locale = ref.read(contentLocaleProvider);
    final currentName = ref.read(homeProfileProvider).userName;
    final trimmed = _name.text.trim();
    if (trimmed.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ContentLocaleResolver.settingsNameRequired(locale)),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (trimmed == currentName.trim()) return;
    FocusScope.of(context).unfocus();

    setState(() => _saving = true);
    try {
      final prefs = ref.read(sharedPreferencesProvider);
      if (lessonFirstName(currentName) != lessonFirstName(trimmed)) {
        await NameSpeechCache.instance
            .forgetForRename(lessonFirstName(trimmed));
        scheduleNameClip(ref, trimmed);
      }
      await saveUserDisplayName(prefs, trimmed);
      final profile = await ref
          .read(userRepositoryProvider)
          .syncProfile(displayName: trimmed);
      await hydrateLocalProfileFromServer(prefs, profile);
      if (!mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.invalidate(userProfileProvider);
        ref.invalidate(emojiSpeakEndlessWeeklyLeaderboardProvider);
        ref.invalidate(explainItDemoLeaderboardProvider);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ContentLocaleResolver.settingsNameChanged(trimmed, locale),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ContentLocaleResolver.settingsNameSaveFailed(error, locale),
          ),
          backgroundColor: AppColors.listeningRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    ref.watch(homeProfileProvider); // Save enables once the server name lands
    final english = ContentLocaleResolver.isEnglish(locale);
    final textStyle = english ? AppTheme.latin : AppTheme.thai;
    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      body: SafeArea(
        child: Column(
          children: [
            MeSubPageHeader(title: EditProfileScreen.title(locale)),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                children: [
                  // Character + "change character" pill.
                  Center(
                    child: GestureDetector(
                      onTap: () => showChooseAvatarBottomSheet(context),
                      child: const UserAvatar(size: 120, borderWidth: 3),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: OutlinedButton(
                      onPressed: () => showChooseAvatarBottomSheet(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.landingBrown,
                        backgroundColor: AppColors.white,
                        side: const BorderSide(color: AppColors.cardBorder),
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                      ),
                      child: Text(
                        ContentLocaleResolver.settingsChangeAvatar(locale),
                        style: textStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    english ? 'Display name' : 'ชื่อที่แสดง',
                    style: textStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.landingBrown,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _name,
                    maxLength: AppConstants.displayNameMaxLength,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) {
                      if (_canSave) _save();
                    },
                    style: textStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.charcoal,
                    ),
                    decoration: InputDecoration(
                      hintText: ContentLocaleResolver.settingsEditNameHint(locale),
                      filled: true,
                      fillColor: AppColors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: AppColors.cardBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: AppColors.cardBorder),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                          color: AppColors.landingBrown,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    english
                        ? 'Shown on your profile and in Live Talk'
                        : 'ชื่อนี้จะแสดงในโปรไฟล์และ Live Talk',
                    style: textStyle(fontSize: 12, color: AppColors.mutedGray),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: PrimaryButton(
                label: _saving
                    ? (english ? 'Saving…' : 'กำลังบันทึก…')
                    : ContentLocaleResolver.settingsSave(locale),
                enabled: _canSave,
                onPressed: _save,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
