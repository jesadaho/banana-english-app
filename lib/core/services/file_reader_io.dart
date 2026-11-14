import 'dart:io';

Future<List<int>> readBytesFromPath(String path) async {
  return File(path).readAsBytes();
}
