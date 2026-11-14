import 'package:flutter_test/flutter_test.dart';

import 'package:banana_english/features/bug_report/domain/bug_report_storage_path.dart';

void main() {
  test('builds a Storage path under bug-reports/', () {
    expect(
      bugReportStoragePath(
        uid: 'abcDEF0123456789xyz',
        reportId: 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee',
        ext: 'JPG',
      ),
      'bug-reports/abcDEF0123456789xyz/aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee.jpg',
    );
  });

  test('accepts image extensions used by the uploader', () {
    expect(isSupportedBugScreenshotExt('jpg'), isTrue);
    expect(isSupportedBugScreenshotExt('png'), isTrue);
    expect(isSupportedBugScreenshotExt('gif'), isFalse);
  });
}
