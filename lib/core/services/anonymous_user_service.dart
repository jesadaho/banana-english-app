import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../constants/app_constants.dart';

class AnonymousUserService {
  AnonymousUserService(this._prefs);

  final SharedPreferences _prefs;

  Future<String> getOrCreateId() async {
    return ensureId();
  }

  /// Sync ensure — SharedPreferences updates its in-memory cache immediately.
  String ensureId() {
    final existing = _prefs.getString(AppConstants.anonymousUserIdKey)?.trim();
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }

    const uuid = Uuid();
    final anonymousUserId = uuid.v4();
    _prefs.setString(AppConstants.anonymousUserIdKey, anonymousUserId);
    return anonymousUserId;
  }

  String? get currentId => _prefs.getString(AppConstants.anonymousUserIdKey);

  /// Persist a known server anonymous id (multi-device profile switch).
  Future<void> setId(String id) async {
    final trimmed = id.trim();
    if (trimmed.isEmpty) return;
    await _prefs.setString(AppConstants.anonymousUserIdKey, trimmed);
  }

  /// Mint a fresh anonymous id after account deletion.
  Future<String> rotateId() async {
    const uuid = Uuid();
    final anonymousUserId = uuid.v4();
    await _prefs.setString(AppConstants.anonymousUserIdKey, anonymousUserId);
    return anonymousUserId;
  }
}
