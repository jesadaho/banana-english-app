import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/providers/app_providers.dart';

const _wordCursorKey = 'debug_clips_word_cursor';

/// Debug switch (Settings → Debug): highlight the word being read in the
/// clip Transcript. Default off — word timings are estimated.
final clipsWordCursorProvider =
    StateNotifierProvider<ClipsWordCursorNotifier, bool>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return ClipsWordCursorNotifier(prefs, prefs.getBool(_wordCursorKey) ?? false);
});

class ClipsWordCursorNotifier extends StateNotifier<bool> {
  ClipsWordCursorNotifier(this._prefs, bool initial) : super(initial);

  final SharedPreferences _prefs;

  Future<void> setEnabled(bool enabled) async {
    await _prefs.setBool(_wordCursorKey, enabled);
    state = enabled;
  }
}

const _darkThemeKey = 'debug_clips_dark_theme';

/// Videos tab theme (Settings → Debug): black page + black bottom bar while
/// on that tab. Default ON (black); switch off for the cream theme.
final clipsDarkThemeProvider =
    StateNotifierProvider<ClipsDarkThemeNotifier, bool>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return ClipsDarkThemeNotifier(prefs, prefs.getBool(_darkThemeKey) ?? true);
});

class ClipsDarkThemeNotifier extends StateNotifier<bool> {
  ClipsDarkThemeNotifier(this._prefs, bool initial) : super(initial);

  final SharedPreferences _prefs;

  Future<void> setEnabled(bool enabled) async {
    await _prefs.setBool(_darkThemeKey, enabled);
    state = enabled;
  }
}
