import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/analytics/user_error_feedback.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../settings/presentation/widgets/social_sign_in_button.dart';

/// Shows a sign-in page before a store purchase when this device is still a
/// guest. Skip continues the purchase. Already-linked accounts skip the page.
Future<bool> confirmPurchaseSignIn(BuildContext context, WidgetRef ref) async {
  if (_purchaseAccountLinked(ref)) return true;
  final proceed = await Navigator.of(context, rootNavigator: true).push<bool>(
    MaterialPageRoute<bool>(
      fullscreenDialog: true,
      builder: (_) => const PurchaseSignInPage(),
    ),
  );
  return proceed == true;
}

bool _purchaseAccountLinked(WidgetRef ref) {
  final user = ref.read(authServiceProvider).currentUser;
  if (user != null && !user.isAnonymous) return true;
  final status = ref.read(userAuthStatusProvider).valueOrNull;
  return status != null && !status.isGuest;
}

class PurchaseSignInPage extends ConsumerStatefulWidget {
  const PurchaseSignInPage({super.key});

  @override
  ConsumerState<PurchaseSignInPage> createState() => _PurchaseSignInPageState();
}

class _PurchaseSignInPageState extends ConsumerState<PurchaseSignInPage> {
  bool _busy = false;
  String? _busyProvider;

  Future<void> _signIn(AuthProviderKind provider) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _busyProvider = provider.name;
    });
    final locale = ref.read(contentLocaleProvider);
    try {
      await completeSocialSignIn(ref: ref, provider: provider);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      if (isUserCanceledSignIn(error)) return;
      showUserErrorSnackBar(
        context,
        source: 'purchase_sign_in',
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
    if (error is GoogleSignInException ||
        error is FirebaseAuthException ||
        error is UnsupportedError) {
      return ContentLocaleResolver.settingsAuthFailedGeneric(locale);
    }
    final detail = error is ApiException
        ? error.message
        : userFacingNetworkMessage(error);
    if (looksLikeTechnicalErrorText(detail) ||
        looksLikeTechnicalErrorText(formatAuthErrorMessage(error))) {
      return ContentLocaleResolver.settingsAuthFailedGeneric(locale);
    }
    return ContentLocaleResolver.settingsAuthFailed(detail, locale);
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final available = ref.watch(authServiceProvider).isAvailable;
    return PurchaseSignInBody(
      locale: locale,
      showApple: !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS,
      available: available,
      busyApple: _busy && _busyProvider == 'apple',
      busyGoogle: _busy && _busyProvider == 'google',
      onApple: () => unawaited(_signIn(AuthProviderKind.apple)),
      onGoogle: () => unawaited(_signIn(AuthProviderKind.google)),
      onSkip: _busy ? null : () => Navigator.of(context).pop(true),
      onClose: _busy ? null : () => Navigator.of(context).pop(false),
    );
  }
}

class PurchaseSignInBody extends StatelessWidget {
  const PurchaseSignInBody({
    super.key,
    required this.locale,
    required this.showApple,
    required this.available,
    required this.busyApple,
    required this.busyGoogle,
    required this.onApple,
    required this.onGoogle,
    required this.onSkip,
    required this.onClose,
  });

  final ContentLocale locale;
  final bool showApple;
  final bool available;
  final bool busyApple;
  final bool busyGoogle;
  final VoidCallback onApple;
  final VoidCallback onGoogle;
  final VoidCallback? onSkip;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final english = ContentLocaleResolver.isEnglish(locale);
    final textStyle = english ? AppTheme.latin : AppTheme.thai;
    final busy = busyApple || busyGoogle;

    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  onPressed: onClose,
                  icon: const Icon(Icons.close_rounded),
                  color: AppColors.charcoal,
                  tooltip: ContentLocaleResolver.purchaseSignInSkip(locale),
                ),
              ),
              const Spacer(),
              Text(
                ContentLocaleResolver.purchaseSignInTitle(locale),
                textAlign: TextAlign.center,
                style: textStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppColors.charcoal,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                ContentLocaleResolver.purchaseSignInSubtitle(locale),
                textAlign: TextAlign.center,
                style: textStyle(
                  fontSize: 16,
                  height: 1.45,
                  color: AppColors.mutedGray,
                ),
              ),
              const SizedBox(height: 28),
              if (!available)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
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
                if (showApple) ...[
                  SocialSignInButton(
                    kind: SocialSignInKind.apple,
                    label:
                        ContentLocaleResolver.settingsContinueWithApple(locale),
                    locale: locale,
                    loading: busyApple,
                    onPressed: busy ? null : onApple,
                  ),
                  const SizedBox(height: 12),
                ],
                SocialSignInButton(
                  kind: SocialSignInKind.google,
                  label:
                      ContentLocaleResolver.settingsContinueWithGoogle(locale),
                  locale: locale,
                    loading: busyGoogle,
                    onPressed: busy ? null : onGoogle,
                ),
                const SizedBox(height: 12),
              ],
              SizedBox(
                height: 52,
                child: OutlinedButton(
                  onPressed: onSkip,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.charcoal,
                    side: const BorderSide(color: AppColors.charcoal, width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    ContentLocaleResolver.purchaseSignInSkip(locale),
                    style: textStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.charcoal,
                    ),
                  ),
                ),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
