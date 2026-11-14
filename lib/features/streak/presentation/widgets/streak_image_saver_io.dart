import 'dart:typed_data';

import 'package:gal/gal.dart';

Future<void> saveStreakPng(Uint8List bytes, String filename) {
  return Gal.putImageBytes(bytes, name: filename.replaceAll('.png', ''));
}
