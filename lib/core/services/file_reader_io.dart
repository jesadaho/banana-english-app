import 'dart:io';

Future<List<int>> readBytesFromPath(String path) async {
  try {
    return await File(path).readAsBytes();
  } on PathNotFoundException {
    return const [];
  } on FileSystemException {
    return const [];
  }
}
