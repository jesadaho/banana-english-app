import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../landing/presentation/landing_screen.dart';
import '../domain/onboarding_version.dart';
import 'ov2_flow_screens.dart';
import 'widgets/ov2_widgets.dart';

/// `/welcome`: picks v1 [LandingScreen] or [Ov2LandingScreen] (v2, v3).
///
/// Order: QA override (debug / stg) → cached Remote Config value → live
/// Remote Config (max [_fetchWait], v2 on timeout). The fetched value is
/// cached for the next cold start.
class OnboardingEntryGate extends ConsumerStatefulWidget {
  const OnboardingEntryGate({super.key});

  @override
  ConsumerState<OnboardingEntryGate> createState() =>
      _OnboardingEntryGateState();
}

class _OnboardingEntryGateState extends ConsumerState<OnboardingEntryGate> {
  static const _fetchWait = Duration(seconds: 3);

  OnboardingVersion? _version;
  OnboardingVersion? _override;

  @override
  void initState() {
    super.initState();
    _version = _resolveLocal();
    if (_version == null) unawaited(_fetchRemote());
  }

  /// Synchronous part: QA override, then cached value. Also refreshes the
  /// cache in the background so Remote Config changes apply next launch.
  OnboardingVersion? _resolveLocal() {
    final prefs = ref.read(sharedPreferencesProvider);
    _override = readOnboardingVersionOverride(prefs);
    final local = _override ?? readCachedOnboardingVersion(prefs);
    if (local != null) unawaited(_refreshCache());
    return local;
  }

  Future<void> _fetchRemote() async {
    final prefs = ref.read(sharedPreferencesProvider);
    OnboardingVersion v;
    try {
      final flags =
          await ref.read(featureFlagsProvider.future).timeout(_fetchWait);
      v = OnboardingVersion.parse(flags.onboardingVersion);
      await cacheOnboardingVersion(prefs, v);
    } catch (_) {
      v = OnboardingVersion.v2;
      unawaited(_refreshCache());
    }
    if (!mounted) return;
    setState(() => _version = v);
  }

  Future<void> _refreshCache() async {
    try {
      final flags = await ref.read(featureFlagsProvider.future);
      await cacheOnboardingVersion(
        ref.read(sharedPreferencesProvider),
        OnboardingVersion.parse(flags.onboardingVersion),
      );
    } catch (_) {}
  }

  /// Remote → v1 → v2 → v3 → Remote.
  Future<void> _cycleOverride() async {
    final prefs = ref.read(sharedPreferencesProvider);
    final next = switch (_override) {
      null => OnboardingVersion.v1,
      OnboardingVersion.v1 => OnboardingVersion.v2,
      OnboardingVersion.v2 => OnboardingVersion.v3,
      OnboardingVersion.v3 => null,
    };
    await setOnboardingVersionOverride(prefs, next);
    if (!mounted) return;
    final local = _resolveLocal();
    setState(() => _version = local);
    if (local == null) await _fetchRemote();
  }

  @override
  Widget build(BuildContext context) {
    // A forced version is shown as asked.
    final v = _override ??
        _version?.forReader(
          english: ContentLocaleResolver.isEnglish(
            ref.watch(contentLocaleProvider),
          ),
        );
    final Widget page = switch (v) {
      null => const Scaffold(
          backgroundColor: Ov2Colors.background,
          body: Center(
            child: CircularProgressIndicator(color: Ov2Colors.ink),
          ),
        ),
      OnboardingVersion.v1 => const LandingScreen(),
      OnboardingVersion.v2 => const Ov2LandingScreen(),
      OnboardingVersion.v3 => const Ov2LandingScreen(beach: true),
    };

    if (!canOverrideOnboardingVersion) return page;

    final label = _override == null
        ? 'OB ${v?.key ?? '…'} · remote'
        : 'OB ${_override!.key} · forced';
    return Stack(
      children: [
        Positioned.fill(child: page),
        Positioned(
          left: 0,
          right: 0,
          bottom: MediaQuery.paddingOf(context).bottom + 120,
          child: Center(
            child: Material(
              color: Colors.black.withValues(alpha: 0.72),
              shape: const StadiumBorder(),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: _cycleOverride,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
