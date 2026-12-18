import 'dart:async';
import 'dart:io' show Platform;

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/analytics/analytics_service.dart';
import 'core/analytics/meta_ads.dart';
import 'core/analytics/app_error_reporter.dart';
import 'core/constants/app_constants.dart';
import 'core/providers/app_providers.dart';
import 'core/services/anonymous_user_service.dart';
import 'core/services/auth_service.dart';
import 'core/services/fcm_background_handler.dart';
import 'core/services/firebase_boot.dart';
import 'core/services/google_test_device.dart';
import 'features/learn/domain/foundation_path.dart'
    show
        lastCompletedLearnPathNodeKey,
        persistLastCompletedLearnPathNode,
        restoreLastCompletedLearnPathNode;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  final prefs = await SharedPreferences.getInstance();
  // Path resume: continue after the node finished last, even after restart
  // (otherwise an earlier-played Final Interview wins as "furthest done").
  restoreLastCompletedLearnPathNode(
    prefs.getString(lastCompletedLearnPathNodeKey),
  );
  persistLastCompletedLearnPathNode = (nodeId) {
    unawaited(
      nodeId == null
          ? prefs.remove(lastCompletedLearnPathNodeKey)
          : prefs.setString(lastCompletedLearnPathNodeKey, nodeId),
    );
  };
  AnalyticsService analyticsService = NoOpAnalyticsService();

  if (kIsWeb || Platform.isIOS || Platform.isAndroid) {
    // Never let Firebase/analytics init failures block app launch — otherwise
    // an uncaught error here means runApp() never runs and the app is stuck on
    // the native splash screen. Web inits Firebase only for Remote Config.
    try {
      await FirebaseBoot.ensureInitialized();
      if (Firebase.apps.isEmpty) {
        throw FirebaseBoot.lastError ??
            StateError('Firebase.initializeApp returned no apps');
      }
    } catch (e, st) {
      FirebaseBoot.lastError ??= e;
      FirebaseBoot.lastStack ??= st;
      FirebaseBoot.log('launch init failed: $e\n$st');
    }

    if (!kIsWeb && Firebase.apps.isNotEmpty) {
      try {
        FirebaseMessaging.onBackgroundMessage(
            firebaseMessagingBackgroundHandler);
        if (kDebugMode) {
          await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(false);
          debugPrint('Analytics disabled (debug build)');
        } else if (await isGoogleTestDevice()) {
          // Collection stays off (AndroidManifest default) on Play pre-launch
          // / Test Lab robots so they don't count as new users.
          await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(false);
          debugPrint('Analytics disabled (Google test device)');
        } else {
          await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(true);
          final packageInfo = await PackageInfo.fromPlatform();
          final firebaseAnalytics = FirebaseAnalyticsService(
            analytics: FirebaseAnalytics.instance,
            packageInfo: packageInfo,
            isFirstOpen: () async => !(prefs.getBool(
                  AppConstants.analyticsFirstOpenLoggedKey,
                ) ??
                false),
            markFirstOpenLogged: () async => prefs.setBool(
              AppConstants.analyticsFirstOpenLoggedKey,
              true,
            ),
          );
          analyticsService = firebaseAnalytics;
          unawaited(firebaseAnalytics.logAppOpen());
          unawaited(firebaseAnalytics.logFirstOpenIfNeeded());
        }
      } catch (e, st) {
        debugPrint('Analytics/FCM init failed: $e\n$st');
        analyticsService = NoOpAnalyticsService();
      }
    }

    if (Firebase.apps.isNotEmpty) {
      AppErrorReporter.configure(
        analytics: analyticsService,
        crashlytics: false,
      );
      FlutterError.onError = (details) {
        FlutterError.presentError(details);
        AppErrorReporter.report(
          'flutter',
          details.exception,
          stack: details.stack,
          detail: details.library,
        );
      };
      PlatformDispatcher.instance.onError = (error, stack) {
        AppErrorReporter.report('uncaught', error, stack: stack);
        return true;
      };
    }

    if (!kIsWeb && Firebase.apps.isNotEmpty) {
      try {
        await AuthService().bootstrap();
      } catch (e, st) {
        debugPrint('Auth bootstrap failed: $e\n$st');
      }
    }

    if (!kIsWeb && !kDebugMode) {
      unawaited(MetaAds.start());
    }
  }

  final anonymousUserService = AnonymousUserService(prefs);
  await anonymousUserService.getOrCreateId();

  runApp(
    ProviderScope(
      observers: const [ErrorReportingProviderObserver()],
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        analyticsServiceProvider.overrideWithValue(analyticsService),
      ],
      child: const BananaEnglishApp(),
    ),
  );
}
