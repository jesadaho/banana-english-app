import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Shared Firebase startup so Account can retry if launch init failed.
abstract final class FirebaseBoot {
  static Object? lastError;
  static StackTrace? lastStack;

  /// From android/app/google-services.json — used if default init throws
  /// (Huawei / missing Crashlytics GMS component).
  static const androidOptions = FirebaseOptions(
    apiKey: 'AIzaSyALoqgmob7XhBpT_EdDBP54jQmB-svYenk',
    appId: '1:598297643087:android:edcabd7164dc62c08c423a',
    messagingSenderId: '598297643087',
    projectId: 'banana-english-ecf11',
    storageBucket: 'banana-english-ecf11.firebasestorage.app',
  );

  /// Firebase Hosting / Admin web app — Remote Config on Chrome.
  static const webOptions = FirebaseOptions(
    apiKey: 'AIzaSyD52fUC58Pq-TMx_udILzMLmnH_RW9wZGQ',
    appId: '1:598297643087:web:b668eee5fa6f777f8c423a',
    messagingSenderId: '598297643087',
    projectId: 'banana-english-ecf11',
    authDomain: 'banana-english-ecf11.firebaseapp.com',
    storageBucket: 'banana-english-ecf11.firebasestorage.app',
  );

  static int get appCount {
    try {
      return Firebase.apps.length;
    } catch (_) {
      return 0;
    }
  }

  static String diagnostics() {
    final buffer = StringBuffer()
      ..writeln('kIsWeb=$kIsWeb')
      ..writeln('platform=$defaultTargetPlatform')
      ..writeln('apps=$appCount')
      ..writeln('available=${appCount > 0}');
    if (lastError != null) {
      buffer.writeln('error=$lastError');
    }
    if (lastStack != null) {
      buffer.writeln(lastStack);
    }
    return buffer.toString().trim();
  }

  static void log(String message) {
    debugPrint('[BANANA_AUTH] $message');
  }

  static bool get _hasApp {
    try {
      return Firebase.apps.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> ensureInitialized() async {
    if (_hasApp) {
      lastError = null;
      lastStack = null;
      log(diagnostics());
      return true;
    }

    if (kIsWeb) {
      return _tryInitialize(webOptions);
    }

    final defaultOk = await _tryInitialize(null);
    if (defaultOk) return true;

    if (defaultTargetPlatform == TargetPlatform.android) {
      final fallbackOk = await _tryInitialize(androidOptions);
      if (fallbackOk) return true;
    }

    log(diagnostics());
    return false;
  }

  static Future<bool> _tryInitialize(FirebaseOptions? options) async {
    try {
      if (options == null) {
        await Firebase.initializeApp();
      } else {
        await Firebase.initializeApp(options: options);
      }
    } catch (error, stack) {
      lastError = error;
      lastStack = stack;
      log('initializeApp threw: $error');
    }
    if (_hasApp) {
      lastError = null;
      lastStack = null;
      log(diagnostics());
      return true;
    }
    return false;
  }
}
