/// How Teacher B speaks during lessons (separate from UI [ContentLocale]).
enum LessonTeachingLanguage {
  /// Mostly Thai instruction + English target phrases (default).
  thai('thai'),

  /// Mostly English instruction; Thai only in subtitle / light support.
  english('english');

  const LessonTeachingLanguage(this.apiValue);

  /// API / SharedPreferences value.
  final String apiValue;

  String get storageValue => apiValue;
}

LessonTeachingLanguage lessonTeachingLanguageFromStorage(String? raw) {
  return switch (raw) {
    'english' => LessonTeachingLanguage.english,
    'thai' || _ => LessonTeachingLanguage.thai,
  };
}
