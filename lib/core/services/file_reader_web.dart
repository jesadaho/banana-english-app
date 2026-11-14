import 'package:cross_file/cross_file.dart';

Future<List<int>> readBytesFromPath(String path) async {
  return XFile(path).readAsBytes();
}
