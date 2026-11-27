import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../../core/analytics/user_error_feedback.dart';
import '../../../../core/config/content_locale.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../domain/entities/entities.dart';
import '../../../settings/presentation/widgets/social_sign_in_button.dart';

/// Mock line under the welcome CTA: "มีบัญชีอยู่แล้ว? เข้าสู่ระบบ"
class WelcomeSignInLink extends StatelessWidget {
  const WelcomeSignInLink({
    super.key,
    required this.onPressed,
    this.locale = ContentLocale.th,
  });

  final VoidCallback onPressed;
  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    final english = ContentLocaleResolver.isEnglish(locale);
    final textStyle = english ? AppTheme.latin : AppTheme.thai;

    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.charcoal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        minimumSize: const Size(44, 40),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text.rich(
        TextSpan(
          style: textStyle(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: AppColors.mutedGray,
          ),
          children: [
            TextSpan(
              text:
                  '${ContentLocaleResolver.landingAlreadyHaveAccount(locale)} ',
            ),
            TextSpan(
              text: ContentLocaleResolver.landingSignInCta(locale),
              style: textStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.charcoal,
              ).copyWith(decoration: TextDecoration.underline),
            ),
          ],
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}

Future<UserProfile?> showWelcomeSignInSheet(BuildContext context) {
  return showModalBottomSheet<UserProfile>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => const WelcomeSignInSheet(),
  );
}

class WelcomeSignInSheet extends ConsumerStatefulWidget {
  const WelcomeSignInSheet({super.key});

  @override
  ConsumerState<WelcomeSignInSheet> createState() => _WelcomeSignInSheetState();
}

class _WelcomeSignInSheetState extends ConsumerState<WelcomeSignInSheet> {
  bool _busy = false;
  String? _busyProvider;

  bool get _showApple => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  Future<void> _signIn(AuthProviderKind provider) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _busyProvider = provider.name;
    });
    final locale = ref.read(contentLocaleProvider);
    try {
      final profile = await completeSocialSignIn(
        ref: ref,
        provider: provider,
      );
      if (!mounted) return;
      Navigator.of(context).pop(profile);
    } catch (error) {
      if (!mounted) return;
      if (isUserCanceledSignIn(error)) return;
      showUserErrorSnackBar(
        context,
        source: 'sign_in',
        message: _authErrorMessage(error, locale),
      );
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _busyProvider = null;
        });
      }
    }
  }

  String _authErrorMessage(Object error, ContentLocale locale) {
    if (isAuthSessionReplacedError(error)) {
      return ContentLocaleResolver.settingsAuthSessionReplacedSnackbar(locale);
    }
    // Never surface Google / Apple / Firebase exception strings.
    if (error is GoogleSignInException ||
        error is FirebaseAuthException ||
        error is UnsupportedError) {
      return ContentLocaleResolver.settingsAuthFailedGeneric(locale);
    }
    final detail =
        error is ApiException ? error.message : userFacingNetworkMessage(error);
    if (looksLikeTechnicalErrorText(detail) ||
        looksLikeTechnicalErrorText(formatAuthErrorMessage(error))) {
      return ContentLocaleResolver.settingsAuthFailedGeneric(locale);
    }
    return ContentLocaleResolver.settingsAuthFailed(detail, locale);
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final english = ContentLocaleResolver.isEnglish(locale);
    final textStyle = english ? AppTheme.latin : AppTheme.thai;
    final available = ref.watch(authServiceProvider).isAvailable;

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
          const SizedBox(height: AppSpacing.xl),
          Text(
            ContentLocaleResolver.landingSignInTitle(locale),
            textAlign: TextAlign.center,
            style: textStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.charcoal,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            ContentLocaleResolver.landingSignInSubtitle(locale),
            textAlign: TextAlign.center,
            style: textStyle(
              fontSize: 15,
              height: 1.45,
              color: AppColors.mutedGray,
            ),
          ),
          const SizedBox(height: 28),
          if (!available)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                ContentLocaleResolver.landingSignInMobileOnly(locale),
                textAlign: TextAlign.center,
                style: textStyle(
                  fontSize: 15,
                  height: 1.45,
                  color: AppColors.mutedGray,
                ),
              ),
            )
          else ...[
            if (_showApple) ...[
              SocialSignInButton(
                kind: SocialSignInKind.apple,
                label: ContentLocaleResolver.settingsContinueWithApple(locale),
                locale: locale,
                loading: _busy && _busyProvider == 'apple',
                onPressed: () => unawaited(_signIn(AuthProviderKind.apple)),
              ),
              const SizedBox(height: 12),
            ],
            SocialSignInButton(
              kind: SocialSignInKind.google,
              label: ContentLocaleResolver.settingsContinueWithGoogle(locale),
              locale: locale,
              loading: _busy && _busyProvider == 'google',
              onPressed: () => unawaited(_signIn(AuthProviderKind.google)),
            ),
          ],
        ],
      ),
    );
  }
}
