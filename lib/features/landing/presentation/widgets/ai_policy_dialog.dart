import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/domain/ai_policy_consent.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';

const _titleNavy = Color(0xFF1E3A5F);
const _linkBlue = Color(0xFF2563EB);
const _iconBorder = Color(0xFFE8E8E8);
const _noticeBg = Color(0xFFFFF9E6);
const _shieldGold = Color(0xFFFFC107);
const _sparkleGold = Color(0xFFFFD54F);

typedef AiPolicyAcceptButtonBuilder = Widget Function(
  String label,
  VoidCallback onPressed,
);

/// AI & privacy consent before first AI-powered onboarding chat.
Future<bool?> showAiPolicyDialog(
  BuildContext context, {
  AiPolicyAcceptButtonBuilder? acceptButtonBuilder,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AiPolicyDialog(
      acceptButtonBuilder: acceptButtonBuilder,
    ),
  );
}

/// Same dialog as v1. [force] shows it even if the user already accepted
/// (onboarding v2 landing — the legal step must stay in the sequence).
Future<bool> ensureAiPolicyAccepted(
  BuildContext context, {
  required SharedPreferences prefs,
  bool force = false,
  AiPolicyAcceptButtonBuilder? acceptButtonBuilder,
}) async {
  if (!force && isAiPolicyAccepted(prefs)) return true;
  final accepted = await showAiPolicyDialog(
    context,
    acceptButtonBuilder: acceptButtonBuilder,
  );
  if (accepted != true) return false;
  await markAiPolicyAccepted(prefs);
  return true;
}

class AiPolicyDialog extends ConsumerWidget {
  const AiPolicyDialog({super.key, this.acceptButtonBuilder});

  final AiPolicyAcceptButtonBuilder? acceptButtonBuilder;

  Future<void> _openPrivacyPolicy(
    BuildContext context,
    ContentLocale locale,
  ) async {
    final uri = Uri.parse(AppConstants.privacyPolicyUrl);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ContentLocaleResolver.aiPolicyOpenFailed(locale)),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final isEn = ContentLocaleResolver.isEnglish(locale);
    final maxDialogHeight = MediaQuery.sizeOf(context).height * 0.88;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      backgroundColor: AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 340,
          maxHeight: maxDialogHeight,
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.xs,
                  ),
                  child: _DialogHeader(locale: locale, isEn: isEn),
                ),
                Flexible(
                  fit: FlexFit.loose,
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: _ScrollablePolicyBody(locale: locale, isEn: isEn),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  child: Divider(
                    height: 1,
                    thickness: 1,
                    color: _iconBorder,
                  ),
                ),
                _DialogActions(
                  locale: locale,
                  isEn: isEn,
                  onOpenPrivacy: () => _openPrivacyPolicy(context, locale),
                  acceptButtonBuilder: acceptButtonBuilder,
                ),
              ],
            ),
            Positioned(
              top: AppSpacing.xs,
              right: AppSpacing.xs,
              child: IconButton(
                onPressed: () => Navigator.of(context).pop(false),
                icon: const Icon(
                  Icons.close,
                  size: 22,
                  color: AppColors.mutedGray,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                  minWidth: 36,
                  minHeight: 36,
                ),
                tooltip: ContentLocaleResolver.aiPolicyCloseTooltip(locale),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DialogHeader extends StatelessWidget {
  const _DialogHeader({required this.locale, required this.isEn});

  final ContentLocale locale;
  final bool isEn;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const _ShieldHero(),
        const SizedBox(height: AppSpacing.sm),
        Text(
          ContentLocaleResolver.aiPolicyTitle(locale),
          textAlign: TextAlign.center,
          style: AppTheme.h1(
            english: isEn,
            fontSize: 18,
            color: _titleNavy,
          ).copyWith(fontWeight: FontWeight.w700, height: 1.15),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          ContentLocaleResolver.aiPolicyIntro(locale),
          textAlign: TextAlign.center,
          style: AppTheme.body(
            english: isEn,
            fontSize: 12,
            color: AppColors.textBody,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

class _ScrollablePolicyBody extends StatelessWidget {
  const _ScrollablePolicyBody({required this.locale, required this.isEn});

  final ContentLocale locale;
  final bool isEn;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _PolicySection(locale: locale, isEn: isEn),
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: _noticeBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(
                  Icons.lock_outline,
                  size: 14,
                  color: AppColors.mutedGray,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  ContentLocaleResolver.aiPolicyNotice(locale),
                  style: AppTheme.body(
                    english: isEn,
                    fontSize: 11,
                    color: AppColors.mutedGray,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }
}

class _DialogActions extends StatelessWidget {
  const _DialogActions({
    required this.locale,
    required this.isEn,
    required this.onOpenPrivacy,
    required this.acceptButtonBuilder,
  });

  final ContentLocale locale;
  final bool isEn;
  final VoidCallback onOpenPrivacy;
  final AiPolicyAcceptButtonBuilder? acceptButtonBuilder;

  Widget _acceptButton(BuildContext context) {
    final label = ContentLocaleResolver.aiPolicyAgreeCta(locale);
    void accept() => Navigator.of(context).pop(true);
    if (acceptButtonBuilder case final builder?) {
      return builder(label, accept);
    }
    return SizedBox(
      height: 48,
      child: ElevatedButton(
        onPressed: accept,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.bananaYellow,
          foregroundColor: AppColors.charcoal,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Text(
          label,
          style: AppTheme.body(
            english: isEn,
            fontSize: 15,
            color: AppColors.charcoal,
          ).copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: onOpenPrivacy,
              style: TextButton.styleFrom(
                foregroundColor: _linkBlue,
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      ContentLocaleResolver.settingsPrivacyPolicy(locale),
                      textAlign: TextAlign.center,
                      style: AppTheme.body(
                        english: isEn,
                        fontSize: 13,
                        color: _linkBlue,
                        height: 1.2,
                      ).copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: _linkBlue.withValues(alpha: 0.9),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            width: double.infinity,
            child: _acceptButton(context),
          ),
        ],
      ),
    );
  }
}

class _ShieldHero extends StatelessWidget {
  const _ShieldHero();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      height: 54,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Positioned(left: 4, top: 6, child: _Sparkle(size: 11)),
          const Positioned(right: 2, top: 4, child: _Sparkle(size: 13)),
          const Positioned(right: 6, bottom: 4, child: _Sparkle(size: 10)),
          const Positioned(left: 0, bottom: 6, child: _Sparkle(size: 12)),
          Stack(
            alignment: Alignment.center,
            children: [
              Icon(
                Icons.shield_rounded,
                size: 44,
                color: _shieldGold,
                shadows: [
                  BoxShadow(
                    color: _shieldGold.withValues(alpha: 0.3),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              Positioned(
                bottom: 10,
                child: Container(
                  width: 11,
                  height: 13,
                  decoration: BoxDecoration(
                    color: _titleNavy.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      width: 8,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 1),
                      decoration: BoxDecoration(
                        color: _shieldGold,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Sparkle extends StatelessWidget {
  const _Sparkle({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Text(
      '✦',
      style: TextStyle(
        fontSize: size,
        color: _sparkleGold,
        height: 1,
      ),
    );
  }
}

class _PolicySection extends StatelessWidget {
  const _PolicySection({required this.locale, required this.isEn});

  final ContentLocale locale;
  final bool isEn;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _PolicyRow(
          icon: Icons.mic_none_rounded,
          title: ContentLocaleResolver.aiPolicyVoiceTitle(locale),
          description: ContentLocaleResolver.aiPolicyVoiceBody(locale),
          isEn: isEn,
        ),
        _divider(),
        _PolicyRow(
          icon: Icons.chat_bubble_outline_rounded,
          title: ContentLocaleResolver.aiPolicyAnswersTitle(locale),
          description: ContentLocaleResolver.aiPolicyAnswersBody(locale),
          isEn: isEn,
        ),
        _divider(),
        _PolicyRow(
          icon: Icons.menu_book_outlined,
          title: ContentLocaleResolver.aiPolicyContextTitle(locale),
          description: ContentLocaleResolver.aiPolicyContextBody(locale),
          isEn: isEn,
        ),
      ],
    );
  }

  Widget _divider() => const Divider(
        height: 1,
        thickness: 1,
        color: _iconBorder,
      );
}

class _PolicyRow extends StatelessWidget {
  const _PolicyRow({
    required this.icon,
    required this.title,
    required this.description,
    required this.isEn,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool isEn;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.white,
              border: Border.all(color: _iconBorder, width: 1.5),
            ),
            child: Icon(icon, size: 18, color: AppColors.textBody),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.h2(
                    english: isEn,
                    fontSize: 13,
                    color: _titleNavy,
                  ).copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 1),
                Text(
                  description,
                  style: AppTheme.body(
                    english: isEn,
                    fontSize: 11,
                    color: AppColors.textBody,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
