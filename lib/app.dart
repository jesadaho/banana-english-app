import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/providers/app_providers.dart';
import 'core/services/app_icon_switcher.dart';
import 'core/theme/app_text_scale.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/banana_bounce_loading.dart';
import 'features/force_update/presentation/force_update_screen.dart';
import 'features/maintenance/presentation/maintenance_screen.dart';
import 'features/referral/presentation/referral_coordinator.dart';
import 'features/live_talk/presentation/live_talk_room_alert.dart';

class BananaEnglishApp extends ConsumerStatefulWidget {
  const BananaEnglishApp({super.key});

  @override
  ConsumerState<BananaEnglishApp> createState() => _BananaEnglishAppState();
}

class _BananaEnglishAppState extends ConsumerState<BananaEnglishApp> {
  late final AppLifecycleListener _iconLifecycle;

  @override
  void initState() {
    super.initState();
    _iconLifecycle = AppLifecycleListener(onResume: _refreshAppIcon);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refreshAppIcon();
    });
  }

  void _refreshAppIcon() {
    unawaited(AppIconSwitcher.refreshSeasonalIcon());
  }

  @override
  void dispose() {
    _iconLifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final forceUpdate = ref.watch(forceUpdateStatusProvider);
    final maintenance = ref.watch(maintenanceStatusProvider);

    if (forceUpdate.isLoading || maintenance.isLoading) {
      return MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: Center(
            child: BananaBounceLoading(size: 120),
          ),
        ),
      );
    }

    // Fail-open: Remote Config errors must not brick the app.
    final forceStatus = forceUpdate.asData?.value;
    if (forceStatus != null && forceStatus.required) {
      return MaterialApp(
        theme: AppTheme.light,
        debugShowCheckedModeBanner: false,
        builder: AppTextScale.capBuilder,
        home: ForceUpdateScreen(status: forceStatus),
      );
    }

    final maintenanceStatus = maintenance.asData?.value;
    if (maintenanceStatus != null && maintenanceStatus.enabled) {
      return MaterialApp(
        theme: AppTheme.light,
        debugShowCheckedModeBanner: false,
        builder: AppTextScale.capBuilder,
        home: MaintenanceScreen(status: maintenanceStatus),
      );
    }

    return const _BootstrappedApp();
  }
}

class _BootstrappedApp extends ConsumerWidget {
  const _BootstrappedApp();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Bind Debug API target before any Dio / ApiConfig.baseUrl reads.
    ref.watch(apiEnvironmentProvider);
    final keysBootstrap = ref.watch(keysBootstrapProvider);
    final useMock = ref.watch(useMockProvider);

    return keysBootstrap.when(
      loading: () => MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: Center(
            child: BananaBounceLoading(size: 120),
          ),
        ),
      ),
      error: (error, _) => MaterialApp(
        theme: AppTheme.light,
        builder: AppTextScale.capBuilder,
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.cloud_off,
                      size: 48, color: Color(0xFF8A8A8A)),
                  const SizedBox(height: 16),
                  Text(
                    'เชื่อมต่อ backend ไม่ได้',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text('$error', textAlign: TextAlign.center),
                  if (useMock) ...[
                    const SizedBox(height: 16),
                    const Text('ลองรันด้วย --dart-define=USE_MOCK=true'),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
      data: (_) => MaterialApp.router(
        title: 'Banana English',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        builder: (context, child) => AppTextScale.capBuilder(
          context,
          ReferralCoordinator(
            // App-wide "a Live Talk room just opened" banner (main tabs only).
            child: LiveTalkRoomAlertHost(
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        ),
        routerConfig: ref.watch(appRouterProvider),
      ),
    );
  }
}
