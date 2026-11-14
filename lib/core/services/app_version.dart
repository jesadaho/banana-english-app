/// Semver-ish compare for app store versions (`1.0.20` vs `1.1.0`).
///
/// Ignores build metadata after `+` / `-` and non-numeric segments (treated as 0).
int compareAppVersions(String a, String b) {
  final partsA = _versionParts(a);
  final partsB = _versionParts(b);
  final len = partsA.length > partsB.length ? partsA.length : partsB.length;
  for (var i = 0; i < len; i++) {
    final left = i < partsA.length ? partsA[i] : 0;
    final right = i < partsB.length ? partsB[i] : 0;
    if (left != right) return left.compareTo(right);
  }
  return 0;
}

bool isAppVersionBelowMin(String current, String minVersion) {
  final min = minVersion.trim();
  if (min.isEmpty) return false;
  return compareAppVersions(current.trim(), min) < 0;
}

List<int> _versionParts(String raw) {
  var value = raw.trim();
  if (value.isEmpty) return const [0];
  final plus = value.indexOf('+');
  if (plus >= 0) value = value.substring(0, plus);
  final dash = value.indexOf('-');
  if (dash >= 0) value = value.substring(0, dash);
  return value
      .split('.')
      .map((part) =>
          int.tryParse(part.replaceAll(RegExp(r'[^0-9].*$'), '')) ?? 0)
      .toList(growable: false);
}
