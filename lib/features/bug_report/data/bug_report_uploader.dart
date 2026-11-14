import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../../core/services/auth_service.dart';
import '../domain/bug_report_storage_path.dart';

const _maxScreenshotBytes = 8 * 1024 * 1024;

enum BugReportUploadError { needsAuth, empty, tooLarge, badType }

class BugReportUploadException implements Exception {
  BugReportUploadException(this.code);
  final BugReportUploadError code;
}

class BugReportUploader {
  BugReportUploader({
    AuthService? auth,
    FirebaseStorage? storage,
    Uuid uuid = const Uuid(),
  })  : _auth = auth ?? AuthService(),
        _storage = storage,
        _uuid = uuid;

  final AuthService _auth;
  final FirebaseStorage? _storage;
  final Uuid _uuid;

  Future<String> uploadScreenshot(XFile file) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      throw BugReportUploadException(BugReportUploadError.needsAuth);
    }

    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      throw BugReportUploadException(BugReportUploadError.empty);
    }
    if (bytes.length > _maxScreenshotBytes) {
      throw BugReportUploadException(BugReportUploadError.tooLarge);
    }

    final ext = _extensionFor(file);
    if (!isSupportedBugScreenshotExt(ext)) {
      throw BugReportUploadException(BugReportUploadError.badType);
    }

    final path = bugReportStoragePath(
      uid: uid,
      reportId: _uuid.v4(),
      ext: ext,
    );
    final storage = _storage ?? FirebaseStorage.instance;
    await storage.ref(path).putData(
          bytes,
          SettableMetadata(contentType: _contentTypeFor(ext)),
        );
    return path;
  }

  String _extensionFor(XFile file) {
    final mime = (file.mimeType ?? '').toLowerCase();
    if (mime.contains('png')) return 'png';
    if (mime.contains('webp')) return 'webp';
    if (mime.contains('jpeg') || mime.contains('jpg')) return 'jpg';

    final name = file.name.toLowerCase();
    if (name.endsWith('.png')) return 'png';
    if (name.endsWith('.webp')) return 'webp';
    if (name.endsWith('.jpeg')) return 'jpeg';
    return 'jpg';
  }

  String _contentTypeFor(String ext) {
    switch (ext) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      default:
        return 'image/jpeg';
    }
  }
}
