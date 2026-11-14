/// Firebase Storage object path for an in-app bug screenshot.
String bugReportStoragePath({
  required String uid,
  required String reportId,
  required String ext,
}) {
  final safeUid = uid.trim();
  final safeId = reportId.trim();
  final safeExt = ext.trim().toLowerCase();
  return 'bug-reports/$safeUid/$safeId.$safeExt';
}

bool isSupportedBugScreenshotExt(String ext) {
  switch (ext.trim().toLowerCase()) {
    case 'jpg':
    case 'jpeg':
    case 'png':
    case 'webp':
      return true;
    default:
      return false;
  }
}
