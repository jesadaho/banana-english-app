import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../config/firebase_auth_config.dart';

enum AuthProviderKind { google, apple }

/// Mobile-only Firebase Auth (iOS/Android). On web, all methods no-op safely.
class AuthService {
  AuthService({FirebaseAuth? firebaseAuth}) : _firebaseAuth = firebaseAuth;

  final FirebaseAuth? _firebaseAuth;

  bool get isAvailable =>
      !kIsWeb && Firebase.apps.isNotEmpty && _resolvedAuth != null;

  FirebaseAuth? get _resolvedAuth {
    if (kIsWeb || Firebase.apps.isEmpty) return null;
    return _firebaseAuth ?? FirebaseAuth.instance;
  }

  Stream<User?> get authStateChanges {
    final auth = _resolvedAuth;
    if (auth == null) return Stream<User?>.value(null);
    return auth.authStateChanges();
  }

  User? get currentUser {
    final auth = _resolvedAuth;
    if (auth == null) return null;
    try {
      return auth.currentUser;
    } catch (_) {
      return null;
    }
  }

  bool get isSignedIn => currentUser != null;

  Future<String?> getIdToken({bool forceRefresh = false}) async {
    final user = currentUser;
    if (user == null) return null;
    try {
      return await user.getIdToken(forceRefresh);
    } catch (_) {
      return null;
    }
  }

  /// Ensures Google Sign-In is configured and Firebase has a guest session to link.
  Future<void> bootstrap() async {
    if (!isAvailable) return;
    await _ensureGoogleInitialized();
    await _ensureAnonymousUser();
  }

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;
    await GoogleSignIn.instance.initialize(
      clientId: defaultTargetPlatform == TargetPlatform.iOS
          ? FirebaseAuthConfig.iosClientId
          : null,
      serverClientId: FirebaseAuthConfig.webClientId,
    );
    _googleInitialized = true;
  }

  bool _googleInitialized = false;

  Future<void> signInWithGoogle({bool link = false}) async {
    if (!isAvailable) {
      throw UnsupportedError('Sign-in is only available on iOS and Android');
    }
    await bootstrap();

    final auth = _resolvedAuth;
    if (auth == null) return;

    // Always finish with an anonymous Firebase session first, then decide
    // whether to link. Computing shouldLink before ensureAnonymous used to
    // force signInWithCredential for new emails and drop guest Pro / progress.
    final existing = auth.currentUser;
    if (existing != null && !existing.isAnonymous) {
      await auth.signOut();
      await _ensureAnonymousUser();
    } else if (existing == null) {
      await _ensureAnonymousUser();
    }

    final user = auth.currentUser;
    final shouldLink = link || (user?.isAnonymous ?? false);

    // Drop the previous Google session first. authenticate() otherwise
    // reuses the last account and a second Gmail on the phone can replace
    // the one the learner just chose.
    await _clearGoogleSession();
    final account = await GoogleSignIn.instance.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw FirebaseAuthException(
        code: 'missing-id-token',
        message: 'Google sign-in did not return an ID token',
      );
    }
    final credential = GoogleAuthProvider.credential(idToken: idToken);
    await _applyCredential(credential, link: shouldLink);
  }

  Future<void> signInWithApple({bool link = false}) async {
    if (!isAvailable) {
      throw UnsupportedError('Sign-in is only available on iOS and Android');
    }
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      throw UnsupportedError('Apple sign-in is only available on iOS');
    }

    final auth = _resolvedAuth;
    if (auth == null) return;

    final existing = auth.currentUser;
    if (existing != null && !existing.isAnonymous) {
      await auth.signOut();
      await _ensureAnonymousUser();
    } else if (existing == null) {
      await _ensureAnonymousUser();
    }

    final user = auth.currentUser;
    final shouldLink = link || (user?.isAnonymous ?? false);

    final rawNonce = _generateNonce();
    final nonce = _sha256ofString(rawNonce);
    final appleCredential = await SignInWithApple.getAppleIDCredential(
      scopes: [
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ],
      nonce: nonce,
    );
    final idToken = appleCredential.identityToken;
    if (idToken == null) {
      throw FirebaseAuthException(
        code: 'missing-id-token',
        message: 'Apple sign-in did not return an ID token',
      );
    }
    final authorizationCode = appleCredential.authorizationCode;
    if (authorizationCode.isEmpty) {
      throw FirebaseAuthException(
        code: 'missing-authorization-code',
        message: 'Apple sign-in did not return an authorization code',
      );
    }
    final credential = OAuthProvider('apple.com').credential(
      idToken: idToken,
      rawNonce: rawNonce,
      accessToken: authorizationCode,
    );
    await _applyCredential(credential, link: shouldLink);
  }

  Future<void> _ensureAnonymousUser() async {
    final auth = _resolvedAuth;
    if (auth == null) return;
    if (auth.currentUser != null) return;
    try {
      await auth.signInAnonymously();
    } on FirebaseAuthException catch (error) {
      if (_isSkippableGuestAuthError(error.code)) {
        return;
      }
      rethrow;
    }
  }

  bool _isSkippableGuestAuthError(String code) =>
      code == 'operation-not-allowed' || code == 'admin-restricted-operation';

  Future<void> _applyCredential(
    AuthCredential credential, {
    required bool link,
  }) async {
    final auth = _resolvedAuth;
    if (auth == null) return;

    final user = auth.currentUser;
    final shouldLink = link && user != null;

    if (shouldLink) {
      try {
        await user!.linkWithCredential(credential);
        return;
      } on FirebaseAuthException catch (error) {
        if (error.code == 'provider-already-linked') {
          return;
        }
        if (error.code == 'credential-already-in-use' ||
            error.code == 'email-already-in-use' ||
            error.code == 'admin-restricted-operation') {
          await auth.signInWithCredential(credential);
          return;
        }
        rethrow;
      }
    }

    try {
      await auth.signInWithCredential(credential);
    } on FirebaseAuthException catch (error) {
      if (error.code == 'admin-restricted-operation') {
        throw FirebaseAuthException(
          code: error.code,
          message: _adminRestrictedSignUpMessage,
        );
      }
      rethrow;
    }
  }

  static const _adminRestrictedSignUpMessage =
      'Firebase blocks new sign-ups. In Firebase Console → Authentication → Settings, enable "Enable create (sign-up)".';

  Future<void> _clearGoogleSession() async {
    if (!_googleInitialized) return;
    try {
      await GoogleSignIn.instance.disconnect();
    } catch (_) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
  }

  Future<void> signOut() async {
    if (!isAvailable) return;
    await _ensureGoogleInitialized();
    await _clearGoogleSession();
    final auth = _resolvedAuth;
    if (auth != null) {
      await auth.signOut();
      try {
        await auth.signInAnonymously();
      } catch (_) {}
    }
  }

  String _generateNonce([int length = 32]) {
    const charset =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final random = Random.secure();
    return List.generate(
      length,
      (_) => charset[random.nextInt(charset.length)],
    ).join();
  }

  String _sha256ofString(String input) {
    final bytes = utf8.encode(input);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }
}

/// True when the learner dismissed Google/Apple without signing in.
bool isUserCanceledSignIn(Object error) {
  if (error is GoogleSignInException) {
    final description = error.description?.trim();
    return error.code == GoogleSignInExceptionCode.canceled &&
        (description == null ||
            description.isEmpty ||
            description.toLowerCase() == 'canceled' ||
            description.toLowerCase() == 'cancelled');
  }
  if (error is SignInWithAppleAuthorizationException) {
    return error.code == AuthorizationErrorCode.canceled;
  }
  final text = error.toString().toLowerCase();
  return text.contains('sign-in canceled') ||
      text.contains('authorizationerrorcode.canceled');
}

/// User-facing auth error text for snackbars.
String formatAuthErrorMessage(Object error) {
  if (error is GoogleSignInException) {
    final description = error.description?.trim();
    // Credential Manager maps SHA / OAuth misconfig to `canceled` with
    // "[16] Account reauth failed" — surface that instead of a fake cancel.
    final looksLikeRealCancel =
        error.code == GoogleSignInExceptionCode.canceled &&
            (description == null ||
                description.isEmpty ||
                description.toLowerCase() == 'canceled' ||
                description.toLowerCase() == 'cancelled');
    if (looksLikeRealCancel) {
      return 'Sign-in canceled';
    }
    if (description != null && description.isNotEmpty) {
      return description;
    }
    return 'Google sign-in failed (${error.code.name})';
  }
  if (error is FirebaseAuthException) {
    if (error.code == 'admin-restricted-operation') {
      return AuthService._adminRestrictedSignUpMessage;
    }
    final message = error.message?.trim();
    if (message != null && message.isNotEmpty) return message;
    return 'Firebase auth failed (${error.code})';
  }
  if (error is UnsupportedError) {
    return error.message ?? 'Sign-in is not supported on this device';
  }
  return error.toString();
}
