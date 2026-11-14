import '../../../core/constants/app_constants.dart';

enum FreeTalkLanguageLevel {
  easy,
  balanced,
  englishOnly,
}

enum FreeTalkDuration {
  fiveMinutes,
  tenMinutes,
  fifteenMinutes,
  twentyMinutes,
}

extension FreeTalkDurationValues on FreeTalkDuration {
  int get minutes => switch (this) {
        FreeTalkDuration.fiveMinutes => 5,
        FreeTalkDuration.tenMinutes => 10,
        FreeTalkDuration.fifteenMinutes => 15,
        FreeTalkDuration.twentyMinutes => 20,
      };

  /// 1 banana per 5 minutes (matches [AppConstants.freeTalkBananaCost]).
  int get bananaCost => AppConstants.freeTalkBananaCost(minutes);
}

extension FreeTalkLanguageLevelValues on FreeTalkLanguageLevel {
  /// Maps cover selection into chat Thai-mix behavior.
  bool get thaiMixEnabled => this != FreeTalkLanguageLevel.englishOnly;

  /// API `languageLevel` value.
  String get apiValue => switch (this) {
        FreeTalkLanguageLevel.easy => 'easy',
        FreeTalkLanguageLevel.balanced => 'balanced',
        FreeTalkLanguageLevel.englishOnly => 'englishOnly',
      };

  /// SharedPreferences / API storage key.
  String get storageValue => apiValue;
}

FreeTalkLanguageLevel freeTalkLanguageLevelFromStorage(String? raw) {
  return switch (raw) {
    'easy' => FreeTalkLanguageLevel.easy,
    'englishOnly' || 'english_only' => FreeTalkLanguageLevel.englishOnly,
    'balanced' => FreeTalkLanguageLevel.balanced,
    _ => FreeTalkLanguageLevel.balanced,
  };
}

extension FreeTalkDurationStorage on FreeTalkDuration {
  String get storageValue => switch (this) {
        FreeTalkDuration.fiveMinutes => 'fiveMinutes',
        FreeTalkDuration.tenMinutes => 'tenMinutes',
        FreeTalkDuration.fifteenMinutes => 'fifteenMinutes',
        FreeTalkDuration.twentyMinutes => 'twentyMinutes',
      };
}

FreeTalkDuration freeTalkDurationFromStorage(String? raw) {
  return switch (raw) {
    'tenMinutes' || '10' => FreeTalkDuration.tenMinutes,
    'fifteenMinutes' || '15' => FreeTalkDuration.fifteenMinutes,
    'twentyMinutes' || '20' => FreeTalkDuration.twentyMinutes,
    _ => FreeTalkDuration.fiveMinutes,
  };
}

class FreeTalkLaunchOptions {
  const FreeTalkLaunchOptions({
    this.languageLevel = FreeTalkLanguageLevel.balanced,
    this.duration = FreeTalkDuration.fiveMinutes,
  });

  final FreeTalkLanguageLevel languageLevel;
  final FreeTalkDuration duration;

  int get bananaCost => duration.bananaCost;
  int get durationMinutes => duration.minutes;
  bool get thaiMixEnabled => languageLevel.thaiMixEnabled;
  String get languageLevelApiValue => languageLevel.apiValue;
}
