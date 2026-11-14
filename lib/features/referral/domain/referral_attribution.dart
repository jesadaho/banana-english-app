import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:play_install_referrer/play_install_referrer.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/analytics/analytics_events.dart';
import '../../../core/providers/app_providers.dart';

const _attributionDoneKey = 'referral_attribution_done_v1';
const _pendingCodeKey = 'referral_pending_code';
const _pendingSourceKey = 'referral_pending_source';
const _clipboardPrefix = 'BANANA-REF:';

final _codePattern = RegExp(r'^BANANA-[A-Z0-9]{4,8}$');

class PendingReferral {
  const PendingReferral({required this.code, required this.source});

  final String code;

  /// `play_referrer` | `clipboard` | `link`
  final String source;
}

/// Uppercases and validates a raw code; accepts the `BANANA-REF:` clipboard
/// token, a bare suffix, or a full code. Returns null when not a code.
String? normalizeReferralCode(String? raw) {
  if (raw == null) return null;
  var value = raw.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');
  if (value.startsWith(_clipboardPrefix)) {
    value = value.substring(_clipboardPrefix.length);
  }
  if (!value.startsWith('BANANA-')) value = 'BANANA-$value';
  return _codePattern.hasMatch(value) ? value : null;
}

/// Extracts the code from `https://bananaenglish.app/invite/BANANA-XXXX`.
String? referralCodeFromUri(Uri uri) {
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  final index = segments.indexOf('invite');
  if (index < 0 || index + 1 >= segments.length) return null;
  return normalizeReferralCode(Uri.decodeComponent(segments[index + 1]));
}

/// Parses `ref=BANANA-XXXX` from the Play install referrer string.
String? referralCodeFromInstallReferrer(String? referrer) {
  if (referrer == null || referrer.isEmpty) return null;
  try {
    final params = Uri.splitQueryString(referrer);
    return normalizeReferralCode(params['ref']);
  } catch (_) {
    return null;
  }
}

class ReferralAttribution {
  ReferralAttribution(this._prefs, this._onFound);

  final SharedPreferences _prefs;
  final void Function(PendingReferral pending) _onFound;

  StreamSubscription<Uri>? _linkSub;

  PendingReferral? get pending {
    final code = _prefs.getString(_pendingCodeKey);
    final source = _prefs.getString(_pendingSourceKey);
    if (code == null || source == null) return null;
    return PendingReferral(code: code, source: source);
  }

  Future<void> clearPending() async {
    await _prefs.remove(_pendingCodeKey);
    await _prefs.remove(_pendingSourceKey);
  }

  /// Install referrer / clipboard run once per install; deep links always.
  Future<void> start() async {
    if (kIsWeb) return;
    await _listenLinks();
    if (_prefs.getBool(_attributionDoneKey) ?? false) return;
    await _prefs.setBool(_attributionDoneKey, true);
    if (pending != null) return;

    if (defaultTargetPlatform == TargetPlatform.android) {
      await _readInstallReferrer();
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      await _readClipboard();
    }
  }

  void dispose() {
    unawaited(_linkSub?.cancel());
    _linkSub = null;
  }

  Future<void> _listenLinks() async {
    if (_linkSub != null) return;
    final appLinks = AppLinks();
    _linkSub = appLinks.uriLinkStream.listen(
      (uri) => unawaited(_handleUri(uri)),
      onError: (Object e) => debugPrint('Referral link stream failed: $e'),
    );
  }

  Future<void> _handleUri(Uri uri) async {
    final code = referralCodeFromUri(uri);
    if (code == null) return;
    await _save(PendingReferral(code: code, source: 'link'));
  }

  Future<void> _readInstallReferrer() async {
    try {
      final details = await PlayInstallReferrer.installReferrer;
      final code = referralCodeFromInstallReferrer(details.installReferrer);
      if (code != null) {
        await _save(PendingReferral(code: code, source: 'play_referrer'));
      }
    } catch (e) {
      debugPrint('Install referrer unavailable: $e');
    }
  }

  /// `hasStrings` does not trigger the iOS paste prompt; `getData` does, so
  /// it only runs when the clipboard has text.
  Future<void> _readClipboard() async {
    try {
      if (!await Clipboard.hasStrings()) return;
      final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
      if (text == null ||
          !text.trim().toUpperCase().startsWith(_clipboardPrefix)) {
        return;
      }
      final code = normalizeReferralCode(text);
      if (code == null) return;
      await Clipboard.setData(const ClipboardData(text: ''));
      await _save(PendingReferral(code: code, source: 'clipboard'));
    } catch (e) {
      debugPrint('Clipboard referral read failed: $e');
    }
  }

  Future<void> _save(PendingReferral value) async {
    await _prefs.setString(_pendingCodeKey, value.code);
    await _prefs.setString(_pendingSourceKey, value.source);
    _onFound(value);
  }
}

/// Latest referral code found this session (deep link arrivals included).
final pendingReferralProvider = StateProvider<PendingReferral?>((ref) {
  final prefs = ref.read(sharedPreferencesProvider);
  final code = prefs.getString(_pendingCodeKey);
  final source = prefs.getString(_pendingSourceKey);
  if (code == null || source == null) return null;
  return PendingReferral(code: code, source: source);
});

final referralAttributionProvider = Provider<ReferralAttribution>((ref) {
  final attribution = ReferralAttribution(
    ref.watch(sharedPreferencesProvider),
    (pending) {
      ref.read(pendingReferralProvider.notifier).state = pending;
      unawaited(
        ref.read(analyticsServiceProvider).log(
          AnalyticsEvents.referralAttributionFound,
          {AnalyticsParams.source: pending.source},
        ),
      );
    },
  );
  ref.onDispose(attribution.dispose);
  return attribution;
});
