class DeviceTtsVoice {
  const DeviceTtsVoice({
    required this.name,
    required this.locale,
  });

  final String name;
  final String locale;

  String get storageId => '$locale::$name';

  String get displayLabel => '$name · $locale';

  static DeviceTtsVoice? fromStorageId(String? id) {
    if (id == null || id.isEmpty) return null;
    final sep = id.indexOf('::');
    if (sep <= 0 || sep >= id.length - 2) return null;
    return DeviceTtsVoice(
      locale: id.substring(0, sep),
      name: id.substring(sep + 2),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is DeviceTtsVoice && other.name == name && other.locale == locale;

  @override
  int get hashCode => Object.hash(name, locale);
}

class DeviceTtsVoicePreferences {
  const DeviceTtsVoicePreferences({
    this.english,
    this.thai,
  });

  final DeviceTtsVoice? english;
  final DeviceTtsVoice? thai;

  static const empty = DeviceTtsVoicePreferences();
}
