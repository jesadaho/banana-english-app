import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/force_update_remote_config.dart';
import '../../../core/theme/app_colors.dart';

class ForceUpdateScreen extends ConsumerStatefulWidget {
  const ForceUpdateScreen({super.key, required this.status});

  final ForceUpdateStatus status;

  @override
  ConsumerState<ForceUpdateScreen> createState() => _ForceUpdateScreenState();
}

class _ForceUpdateScreenState extends ConsumerState<ForceUpdateScreen> {
  var _opening = false;

  Future<void> _openStore() async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      final status =
          ref.read(forceUpdateStatusProvider).valueOrNull ?? widget.status;
      await _launchStore(status);
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  Future<bool> _launchStore(ForceUpdateStatus status) async {
    if (!kIsWeb && Platform.isAndroid) {
      final override = status.androidStoreUrl;
      if (override != null) {
        return _launchExternal(Uri.parse(override));
      }
      final market = Uri.parse(AppConstants.playStoreMarketUrl);
      final web = Uri.parse(AppConstants.playStoreUrl);
      try {
        if (await launchUrl(market, mode: LaunchMode.externalApplication)) {
          return true;
        }
      } catch (_) {}
      return _launchExternal(web);
    }

    if (!kIsWeb && Platform.isIOS) {
      final override = status.iosStoreUrl;
      if (override != null) {
        return _launchExternal(Uri.parse(override));
      }
      return _launchExternal(Uri.parse(AppConstants.appStoreUrl));
    }

    return false;
  }

  Future<bool> _launchExternal(Uri uri) async {
    try {
      return launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final latest = ref.watch(forceUpdateStatusProvider).valueOrNull;
    final status = latest ?? widget.status;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.maintenanceBg,
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(flex: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: FractionallySizedBox(
                widthFactor: 0.8,
                child: Image.asset(
                  'assets/images/maintenance/under_maintenance_hero.webp',
                  fit: BoxFit.contain,
                  width: double.infinity,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.system_update_rounded,
                    size: 88,
                    color: AppColors.landingBrown,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Text(
                status.title,
                textAlign: TextAlign.center,
                style: textTheme.headlineSmall?.copyWith(
                  color: AppColors.landingBrown,
                  fontWeight: FontWeight.w800,
                  height: 1.3,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Text(
                status.message,
                textAlign: TextAlign.center,
                style: textTheme.bodyLarge?.copyWith(
                  color: AppColors.mutedGray,
                  height: 1.5,
                ),
              ),
            ),
            const Spacer(flex: 2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton(
                  onPressed: _opening ? null : _openStore,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.homeCtaBrown,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: _opening
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'อัปเดตเลย',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 18,
                          ),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
