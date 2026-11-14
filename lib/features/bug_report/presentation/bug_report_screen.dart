import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/analytics/user_error_feedback.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../data/bug_report_uploader.dart';

class BugReportScreen extends ConsumerStatefulWidget {
  const BugReportScreen({super.key});

  @override
  ConsumerState<BugReportScreen> createState() => _BugReportScreenState();
}

class _BugReportScreenState extends ConsumerState<BugReportScreen> {
  final _messageController = TextEditingController();
  final _uploader = BugReportUploader();
  final _picker = ImagePicker();

  XFile? _screenshot;
  bool _submitting = false;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _pickScreenshot() async {
    if (_submitting) return;
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 75,
      );
      if (!mounted || file == null) return;
      setState(() => _screenshot = file);
    } catch (error) {
      if (!mounted) return;
      _showError(
        ContentLocaleResolver.settingsBugReportPickFailed(
          ref.read(contentLocaleProvider),
        ),
      );
    }
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final locale = ref.read(contentLocaleProvider);
    final message = _messageController.text.trim();
    if (message.length < 3) {
      _showError(ContentLocaleResolver.settingsBugReportMessageShort(locale));
      return;
    }

    setState(() => _submitting = true);
    try {
      String? screenshotPath;
      if (_screenshot != null) {
        final auth = ref.read(authServiceProvider);
        if (auth.currentUser == null) {
          await auth.bootstrap();
        }
        screenshotPath = await _uploader.uploadScreenshot(_screenshot!);
      }

      final packageInfo = await ref.read(packageInfoProvider.future);
      final ticket = await ref.read(userRepositoryProvider).submitBugReport(
            message: message,
            screenshotPath: screenshotPath,
            appVersion: packageInfo.version,
            buildNumber: packageInfo.buildNumber,
            platform: defaultTargetPlatform.name,
            locale: ContentLocaleResolver.isEnglish(locale) ? 'en' : 'th',
            route: '/settings/bug-report',
          );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ContentLocaleResolver.settingsBugReportSent(
              locale,
              ticket.ticketCode,
            ),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      context.pop();
    } catch (error) {
      if (!mounted) return;
      final text = error is BugReportUploadException
          ? _uploadErrorText(error.code, locale)
          : error is ApiException
              ? error.message
              : ContentLocaleResolver.settingsBugReportSendFailed(locale);
      _showError(text);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String _uploadErrorText(BugReportUploadError code, ContentLocale locale) {
    switch (code) {
      case BugReportUploadError.needsAuth:
        return ContentLocaleResolver.settingsBugReportNeedsAuth(locale);
      case BugReportUploadError.empty:
        return ContentLocaleResolver.settingsBugReportEmptyFile(locale);
      case BugReportUploadError.tooLarge:
        return ContentLocaleResolver.settingsBugReportTooLarge(locale);
      case BugReportUploadError.badType:
        return ContentLocaleResolver.settingsBugReportBadType(locale);
    }
  }

  void _showError(String text) {
    showUserErrorSnackBar(
      context,
      source: 'bug_report',
      message: text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final isEn = ContentLocaleResolver.isEnglish(locale);
    final textStyle = isEn ? AppTheme.latin : AppTheme.thai;
    final canSubmit =
        !_submitting && _messageController.text.trim().length >= 3;

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      appBar: AppBar(
        backgroundColor: AppColors.creamBackground,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.charcoal),
          onPressed: _submitting ? null : () => context.pop(),
        ),
        title: Text(
          ContentLocaleResolver.settingsBugReportTitle(locale),
          style: textStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.charcoal,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.xxl,
        ),
        children: [
          Text(
            ContentLocaleResolver.settingsBugReportSubtitle(locale),
            style: AppTheme.caption(english: isEn),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _messageController,
            enabled: !_submitting,
            maxLines: 6,
            maxLength: 2000,
            textInputAction: TextInputAction.newline,
            onChanged: (_) => setState(() {}),
            style: AppTheme.body(english: isEn),
            decoration: InputDecoration(
              hintText: ContentLocaleResolver.settingsBugReportHint(locale),
              hintStyle: AppTheme.caption(english: isEn),
              filled: true,
              fillColor: AppColors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.cardBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.cardBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: AppColors.bananaYellow,
                  width: 1.5,
                ),
              ),
              contentPadding: const EdgeInsets.all(14),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: _submitting ? null : () => unawaited(_pickScreenshot()),
            icon: const Icon(Icons.image_outlined),
            label: Text(
              _screenshot == null
                  ? ContentLocaleResolver.settingsBugReportAddScreenshot(locale)
                  : ContentLocaleResolver.settingsBugReportChangeScreenshot(
                      locale,
                    ),
              style: textStyle(fontWeight: FontWeight.w700),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.charcoal,
              side: const BorderSide(color: AppColors.cardBorder),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          if (_screenshot != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _screenshot!.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.caption(english: isEn),
                  ),
                ),
                TextButton(
                  onPressed: _submitting
                      ? null
                      : () => setState(() => _screenshot = null),
                  child: Text(
                    ContentLocaleResolver.settingsBugReportRemoveScreenshot(
                      locale,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(
            label: ContentLocaleResolver.settingsBugReportSubmit(locale),
            enabled: canSubmit,
            onPressed: () => unawaited(_submit()),
            leading: _submitting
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
    );
  }
}
