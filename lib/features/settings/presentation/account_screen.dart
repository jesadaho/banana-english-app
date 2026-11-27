import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/analytics/user_error_feedback.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/firebase_boot.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../learn/data/foundation_path_providers.dart';
import '../../shop/presentation/banana_shop_sheet.dart';
import 'widgets/social_sign_in_button.dart';

class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key, this.returnTo});

  final String? returnTo;

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  bool _busy = false;
  bool _retryingFirebase = false;
  String? _busyProvider;

  bool get _showApple => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_retryFirebase());
      });
    }
  }

  Future<void> _retryFirebase() async {
    if (kIsWeb || _retryingFirebase) return;
    if (ref.read(authServiceProvider).isAvailable) return;
    setState(() => _retryingFirebase = true);
    try {
      final ready = await FirebaseBoot.ensureInitialized();
      if (ready) {
        await ref.read(authServiceProvider).bootstrap();
      }
    } catch (error, stack) {
      FirebaseBoot.lastError = error;
      FirebaseBoot.lastStack = stack;
      FirebaseBoot.log('account retry failed: $error\n$stack');
    } finally {
      if (mounted) {
        setState(() => _retryingFirebase = false);
        ref.invalidate(userAuthStatusProvider);
      }
    }
  }

  Future<void> _refreshAuth() async {
    ref.invalidate(userAuthStatusProvider);
    ref.invalidate(userProfileProvider);
    await ref.read(userAuthStatusProvider.future);
  }

  Future<void> _handleGoogle({required bool link}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _busyProvider = 'google';
    });
    final locale = ref.read(contentLocaleProvider);
    try {
      await completeSocialSignIn(
        ref: ref,
        provider: AuthProviderKind.google,
        link: link,
      );
      if (!mounted) return;
      if (widget.returnTo == 'shop') {
        await _showLoginSuccessSheet(locale);
      }
    } catch (error) {
      if (!mounted) return;
      if (isUserCanceledSignIn(error)) return;
      _showAuthErrorSnackBar(error, locale);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _busyProvider = null;
        });
      }
    }
  }

  Future<void> _handleApple({required bool link}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _busyProvider = 'apple';
    });
    final locale = ref.read(contentLocaleProvider);
    try {
      await completeSocialSignIn(
        ref: ref,
        provider: AuthProviderKind.apple,
        link: link,
      );
      if (!mounted) return;
      if (widget.returnTo == 'shop') {
        await _showLoginSuccessSheet(locale);
      }
    } catch (error) {
      if (!mounted) return;
      if (isUserCanceledSignIn(error)) return;
      _showAuthErrorSnackBar(error, locale);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _busyProvider = null;
        });
      }
    }
  }

  void _showAuthErrorSnackBar(Object error, ContentLocale locale) {
    showUserErrorSnackBar(
      context,
      source: 'sign_in',
      message: _authErrorSnackBarMessage(error, locale),
    );
  }

  String _authErrorSnackBarMessage(Object error, ContentLocale locale) {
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

  Future<void> _retryAfterAuthError(Object error) async {
    if (isAuthSessionReplacedError(error)) {
      await kickAuthSessionIfReplaced(
        read: ref.read,
        invalidate: ref.invalidate,
      );
    }
    if (!mounted) return;
    ref.invalidate(userAuthStatusProvider);
    ref.invalidate(userProfileProvider);
  }

  Future<void> _continueAsGuest() async {
    if (_busy) return;
    if (!mounted) return;
    final returnToShop = widget.returnTo == 'shop';
    context.pop();
    if (!returnToShop) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final root = rootNavigatorKey.currentContext;
      if (root == null || !root.mounted) return;
      final iapOn =
          ref.read(featureFlagsProvider).valueOrNull?.iapEnabled ?? true;
      if (!iapOn) return;
      unawaited(showBananaShopSheet(root));
    });
  }

  Future<void> _signOut() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(authServiceProvider).signOut();
      await ref.read(authSessionIdProvider.notifier).setId(null);
      await ref.read(anonymousUserIdProvider.notifier).rotate();
      await _clearLocalAccountIdentity();
      await ref.read(purchaseServiceProvider).syncAppUserId(null);
      ref.invalidate(userProfileProvider);
      ref.invalidate(userAuthStatusProvider);
      ref.invalidate(homeProfileProvider);
      await clearLearnPathCaches(ref);
      ref.invalidate(streakProvider);
      ref.invalidate(lessonProgressProvider);
      await _refreshAuth();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clearLocalAccountIdentity() async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.remove(AppConstants.userDisplayNameKey);
    await prefs.remove(AppConstants.userAvatarIdKey);
    await prefs.remove(AppConstants.bananaBalanceKey);
    await prefs.remove(AppConstants.freeBananaBalanceKey);
    await prefs.remove(AppConstants.xpBalanceKey);
    await prefs.remove(AppConstants.bananaSeedBalanceKey);
  }

  Future<void> _confirmDeleteAccount() async {
    if (_busy) return;
    final locale = ref.read(contentLocaleProvider);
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
            ContentLocaleResolver.settingsDeleteAccountTitle(locale),
            style: textStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.charcoal,
            ),
          ),
          content: Text(
            ContentLocaleResolver.settingsDeleteAccountBody(locale),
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
                ContentLocaleResolver.settingsDeleteAccountConfirm(locale),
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
    await _deleteAccount();
  }

  Future<void> _deleteAccount() async {
    if (_busy) return;
    setState(() => _busy = true);
    final locale = ref.read(contentLocaleProvider);
    try {
      await ref.read(userRepositoryProvider).deleteAccount();

      final prefs = ref.read(sharedPreferencesProvider);
      final contentLocale = prefs.getString(AppConstants.contentLocaleKey);
      final apiEnvironment = prefs.getString(AppConstants.apiEnvironmentKey);
      await prefs.clear();
      if (contentLocale != null && contentLocale.isNotEmpty) {
        await prefs.setString(AppConstants.contentLocaleKey, contentLocale);
      }
      if (apiEnvironment != null && apiEnvironment.isNotEmpty) {
        await prefs.setString(AppConstants.apiEnvironmentKey, apiEnvironment);
      }

      await ref.read(authSessionIdProvider.notifier).setId(null);
      await ref.read(anonymousUserIdProvider.notifier).rotate();
      await ref.read(authServiceProvider).signOut();
      await ref.read(purchaseServiceProvider).syncAppUserId(null);

      ref.invalidate(userProfileProvider);
      ref.invalidate(userAuthStatusProvider);
      ref.invalidate(homeProfileProvider);
      ref.invalidate(foundationV2PathProvider);
      ref.invalidate(adventureA2PathProvider);
      ref.invalidate(streakProvider);
      ref.invalidate(lessonProgressProvider);

      if (!mounted) return;
      context.go('/welcome');
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ContentLocaleResolver.settingsDeleteAccountFailed(
              error is ApiException ? error.message : error,
              locale,
            ),
          ),
          backgroundColor: AppColors.listeningRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showLoginSuccessSheet(ContentLocale locale) async {
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        final textStyle = ContentLocaleResolver.isEnglish(locale)
            ? AppTheme.latin
            : AppTheme.thai;
        return Container(
          margin: const EdgeInsets.all(AppSpacing.lg),
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: Color(0xFF22C55E),
                size: 72,
              ),
              const SizedBox(height: 16),
              Text(
                ContentLocaleResolver.settingsAuthSuccess(locale),
                style: textStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.charcoal,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    if (context.mounted) context.pop();
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      final root = rootNavigatorKey.currentContext;
                      if (root == null || !root.mounted) return;
                      final iapOn = ref
                              .read(featureFlagsProvider)
                              .valueOrNull
                              ?.iapEnabled ??
                          true;
                      if (!iapOn) return;
                      unawaited(showBananaShopSheet(root));
                    });
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.bananaYellow,
                    foregroundColor: AppColors.charcoal,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    ContentLocaleResolver.settingsBackToShop(locale),
                    style: textStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final authStatusAsync = ref.watch(userAuthStatusProvider);
    final profile = ref.watch(userProfileProvider).valueOrNull;
    final firebaseSignedIn = ref.watch(authServiceProvider).isSignedIn;
    final textStyle = ContentLocaleResolver.isEnglish(locale)
        ? AppTheme.latin
        : AppTheme.thai;

    final authStatus = authStatusAsync.valueOrNull;
    final showLoggedIn =
        firebaseSignedIn && authStatus != null && !authStatus.isGuest;

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      appBar: AppBar(
        backgroundColor: AppColors.creamBackground,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.charcoal),
          onPressed: () => context.pop(),
        ),
        title: Text(
          ContentLocaleResolver.settingsAccountTitle(locale),
          style: textStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.charcoal,
          ),
        ),
        centerTitle: true,
      ),
      body: authStatusAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _AccountLoadErrorBody(
          locale: locale,
          sessionReplaced: isAuthSessionReplacedError(error),
          onRetry: () => unawaited(_retryAfterAuthError(error)),
        ),
        data: (status) {
          if (!ref.watch(authServiceProvider).isAvailable) {
            return _WebOrUnavailableBody(
              locale: locale,
              retrying: _retryingFirebase,
              diagnostics: FirebaseBoot.diagnostics(),
              onRetry: kIsWeb ? null : () => unawaited(_retryFirebase()),
            );
          }
          if (showLoggedIn) {
            return _LoggedInBody(
              locale: locale,
              displayName: profile?.displayName ?? 'เพื่อน',
              email: status.email ?? profile?.email ?? '',
              busy: _busy,
              onSignOut: () => unawaited(_signOut()),
              onDeleteAccount: () => unawaited(_confirmDeleteAccount()),
            );
          }
          return _GuestBody(
            locale: locale,
            showApple: _showApple,
            busy: _busy,
            busyProvider: _busyProvider,
            onGoogle: () => unawaited(_handleGoogle(link: true)),
            onApple: () => unawaited(_handleApple(link: true)),
            onContinueAsGuest: () => unawaited(_continueAsGuest()),
          );
        },
      ),
    );
  }
}

class _AccountLoadErrorBody extends StatelessWidget {
  const _AccountLoadErrorBody({
    required this.locale,
    required this.sessionReplaced,
    required this.onRetry,
  });

  final ContentLocale locale;
  final bool sessionReplaced;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final english = ContentLocaleResolver.isEnglish(locale);
    final textStyle = english ? AppTheme.latin : AppTheme.thai;
    final title = sessionReplaced
        ? ContentLocaleResolver.settingsAuthSessionReplacedTitle(locale)
        : ContentLocaleResolver.settingsAuthLoadFailedTitle(locale);
    final body = sessionReplaced
        ? ContentLocaleResolver.settingsAuthSessionReplacedBody(locale)
        : ContentLocaleResolver.settingsAuthLoadFailedBody(locale);
    final cta = sessionReplaced
        ? ContentLocaleResolver.settingsAuthSessionReplacedCta(locale)
        : ContentLocaleResolver.settingsAuthRetry(locale);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  color: AppColors.settingsIconBackground,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  sessionReplaced
                      ? Icons.phonelink_erase_rounded
                      : Icons.wifi_off_rounded,
                  size: 36,
                  color: AppColors.settingsIconForeground,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                title,
                textAlign: TextAlign.center,
                style: textStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.charcoal,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                body,
                textAlign: TextAlign.center,
                style: textStyle(
                  fontSize: 15,
                  height: 1.45,
                  color: AppColors.mutedGray,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: onRetry,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.bananaYellow,
                    foregroundColor: AppColors.charcoal,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    cta,
                    style: textStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WebOrUnavailableBody extends StatelessWidget {
  const _WebOrUnavailableBody({
    required this.locale,
    required this.diagnostics,
    this.retrying = false,
    this.onRetry,
  });

  final ContentLocale locale;
  final String diagnostics;
  final bool retrying;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final english = ContentLocaleResolver.isEnglish(locale);
    final textStyle = english ? AppTheme.latin : AppTheme.thai;
    final webOnly = onRetry == null;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              webOnly
                  ? (english
                      ? 'Sign-in is available on the iOS and Android app only.'
                      : 'เข้าสู่ระบบใช้ได้บนแอป iOS และ Android เท่านั้น')
                  : (english
                      ? 'Could not start sign-in. Check your connection and try again.'
                      : 'เริ่มเข้าสู่ระบบไม่สำเร็จ ตรวจเน็ตแล้วลองอีกครั้ง'),
              textAlign: TextAlign.center,
              style: textStyle(
                fontSize: 15,
                height: 1.45,
                color: AppColors.mutedGray,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SelectableText(
              diagnostics,
              style: AppTheme.latin(
                fontSize: 12,
                height: 1.4,
                color: AppColors.charcoal,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: retrying ? null : onRetry,
                child: retrying
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(english ? 'Try again' : 'ลองอีกครั้ง'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _GuestBody extends StatelessWidget {
  const _GuestBody({
    required this.locale,
    required this.showApple,
    required this.busy,
    required this.busyProvider,
    required this.onGoogle,
    required this.onApple,
    required this.onContinueAsGuest,
  });

  final ContentLocale locale;
  final bool showApple;
  final bool busy;
  final String? busyProvider;
  final VoidCallback onGoogle;
  final VoidCallback onApple;
  final VoidCallback onContinueAsGuest;

  @override
  Widget build(BuildContext context) {
    final textStyle = ContentLocaleResolver.isEnglish(locale)
        ? AppTheme.latin
        : AppTheme.thai;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          const UserAvatar(size: 96, circular: true),
          const SizedBox(height: 20),
          Text(
            ContentLocaleResolver.settingsAccountWelcome(locale),
            style: textStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppColors.charcoal,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            ContentLocaleResolver.settingsAccountWelcomeSubtitle(locale),
            textAlign: TextAlign.center,
            style: textStyle(
              fontSize: 15,
              height: 1.45,
              color: AppColors.mutedGray,
            ),
          ),
          const SizedBox(height: 28),
          if (showApple) ...[
            SocialSignInButton(
              kind: SocialSignInKind.apple,
              label: ContentLocaleResolver.settingsContinueWithApple(locale),
              locale: locale,
              loading: busy && busyProvider == 'apple',
              onPressed: onApple,
            ),
            const SizedBox(height: 12),
          ],
          SocialSignInButton(
            kind: SocialSignInKind.google,
            label: ContentLocaleResolver.settingsContinueWithGoogle(locale),
            locale: locale,
            loading: busy && busyProvider == 'google',
            onPressed: onGoogle,
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: busy ? null : onContinueAsGuest,
            child: Text(
              ContentLocaleResolver.settingsContinueAsGuest(locale),
              style: textStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.mutedGray,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.verified_user_outlined,
                size: 16,
                color: AppColors.mutedGray,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  ContentLocaleResolver.settingsAuthSecureFooter(locale),
                  style: textStyle(
                    fontSize: 13,
                    color: AppColors.mutedGray,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LoggedInBody extends StatelessWidget {
  const _LoggedInBody({
    required this.locale,
    required this.displayName,
    required this.email,
    required this.busy,
    required this.onSignOut,
    required this.onDeleteAccount,
  });

  final ContentLocale locale;
  final String displayName;
  final String email;
  final bool busy;
  final VoidCallback onSignOut;
  final VoidCallback onDeleteAccount;

  @override
  Widget build(BuildContext context) {
    final textStyle = ContentLocaleResolver.isEnglish(locale)
        ? AppTheme.latin
        : AppTheme.thai;

    final english = ContentLocaleResolver.isEnglish(locale);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Profile header card.
          Container(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.cardBorder),
              boxShadow: [
                BoxShadow(
                  color: AppColors.charcoal.withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const UserAvatar(size: 96, circular: true),
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: const Color(0xFF22C55E),
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.white, width: 2),
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          color: AppColors.white,
                          size: 16,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  displayName,
                  textAlign: TextAlign.center,
                  style: textStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.charcoal,
                  ),
                ),
                if (email.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    email,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.latin(
                      fontSize: 14,
                      color: AppColors.mutedGray,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F8EE),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.cloud_done_rounded,
                        size: 15,
                        color: Color(0xFF16A34A),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        english
                            ? 'Progress is saved to your account'
                            : 'บันทึกความคืบหน้าไว้ในบัญชีแล้ว',
                        style: textStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF16A34A),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Account actions.
          Material(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: busy ? null : onSignOut,
              child: Container(
                height: 56,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.logout_rounded,
                      size: 22,
                      color: AppColors.charcoal,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        ContentLocaleResolver.settingsSignOut(locale),
                        style: textStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.charcoal,
                        ),
                      ),
                    ),
                    if (busy)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.mutedGray,
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 40),
          // Danger zone: kept visible (Apple 5.1.1(v)) but quiet.
          Center(
            child: TextButton(
              onPressed: busy ? null : onDeleteAccount,
              child: Text(
                ContentLocaleResolver.settingsDeleteAccount(locale),
                style: textStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.listeningRed,
                ),
              ),
            ),
          ),
          Text(
            english
                ? 'Permanently deletes your account and all progress'
                : 'ลบบัญชีและความคืบหน้าทั้งหมดถาวร',
            textAlign: TextAlign.center,
            style: textStyle(fontSize: 12, color: AppColors.mutedGray),
          ),
        ],
      ),
    );
  }
}
