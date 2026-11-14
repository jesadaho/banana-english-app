import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

/// Thrown when a name clip finished synthesizing after the learner renamed.
class NameSpeechSuperseded implements Exception {
  const NameSpeechSuperseded();
}

class NamedSpeechPart {
  const NamedSpeechPart._(this.text, this.isName);

  const NamedSpeechPart.fragment(String text) : this._(text, false);
  const NamedSpeechPart.name(String text) : this._(text, true);

  final String text;
  final bool isName;
}

/// First whitespace token, matching the API's `firstNameFromDisplayName`.
String lessonFirstName(String displayName) {
  final trimmed = displayName.trim();
  if (trimmed.isEmpty) return '';
  return trimmed.split(RegExp(r'\s+')).first;
}

/// Onboarding close, lesson 1.1 opening, and the two lesson 1.2 lines that
/// still embed the learner's name. `{name}` is the only slot.
const namedTeacherLineTemplates = <String>[
  'ยินดีที่ได้รู้จักครับคุณ {name}! '
      'ก้าวแรกสำเร็จแล้ว พร้อมเปลี่ยนภาษาอังกฤษให้เป็นเรื่องกล้วยๆ แล้ว '
      'ไปลุยกันเลย!',
  'สวัสดีครับ {name}! วันนี้เรามาเรียนการทักทายกันครับ — Hello, Hi และทักทายตามเวลาในวัน 😊 เริ่มจากคำแรก: Hello! ลองพูดตามครับ',
  'สวัสดีครับ {name}! วันนี้เราจะฝึกแนะนำตัวครับ 📝 My name is {name}. แปลว่า “ฉันชื่อ {name}” และพูดแบบสั้นว่า I\'m {name}. ได้ ใช้สองแบบนี้เพื่อบอกชื่อของเรา ลองพูดตามว่า “My name is {name}.” ครับ',
  'My name is {name}. แปลว่า “ฉันชื่อ {name}” และแบบสั้นคือ I\'m {name}. ทีนี้ลองใช้แบบสั้นในสถานการณ์จริงครับ ช่วยบอกครูหน่อยว่าคุณชื่ออะไร?',
];

String collapseSpeech(String value) {
  return value
      .replaceAll('“', '"')
      .replaceAll('”', '"')
      .replaceAll('’', "'")
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

/// Splits [spoken] into fixed fragments and name slots when it is one of
/// [namedTeacherLineTemplates]. Every name slot in that sentence uses the
/// same clip. Any other sentence stays whole.
List<NamedSpeechPart>? splitNamedTeacherLine(String spoken, String name) {
  final hinted = name.trim();
  if (hinted.isNotEmpty) {
    final exact = _splitFilled(spoken, hinted);
    if (exact != null) return exact;
  }
  return _splitByShape(spoken);
}

List<NamedSpeechPart>? _splitFilled(String spoken, String name) {
  final target = collapseSpeech(spoken);
  for (final template in namedTeacherLineTemplates) {
    final filled = collapseSpeech(template.replaceAll('{name}', name));
    if (filled == target) return _partsFor(template, name);
  }
  return null;
}

/// Uses the name that is actually inside the sentence, so a stale saved
/// name cannot force a full-line reading with a different pronunciation
/// at each slot.
List<NamedSpeechPart>? _splitByShape(String spoken) {
  final target = collapseSpeech(spoken);
  for (final template in namedTeacherLineTemplates) {
    final bits = collapseSpeech(template).split('{name}');
    if (bits.length < 2) continue;
    var cursor = 0;
    final names = <String>[];
    var matched = true;
    for (var i = 0; i < bits.length; i++) {
      final bit = bits[i];
      if (bit.isEmpty) {
        if (i == bits.length - 1) {
          final captured = target.substring(cursor).trim();
          if (captured.isEmpty) matched = false;
          if (matched) {
            names.add(captured);
            cursor = target.length;
          }
        }
        continue;
      }
      final at = target.indexOf(bit, cursor);
      if (at < 0) {
        matched = false;
        break;
      }
      if (i == 0 && at != 0) {
        matched = false;
        break;
      }
      if (i > 0) {
        final captured = target.substring(cursor, at).trim();
        if (captured.isEmpty) {
          matched = false;
          break;
        }
        names.add(captured);
      }
      cursor = at + bit.length;
    }
    if (!matched || cursor != target.length || names.isEmpty) continue;
    final token = names.first;
    if (names.any((slot) => slot != token)) continue;
    return _partsFor(template, token);
  }
  return null;
}

List<NamedSpeechPart> _partsFor(String template, String name) {
  final chunks = template.split('{name}');
  final parts = <NamedSpeechPart>[];
  for (var i = 0; i < chunks.length; i++) {
    final text = chunks[i].trim();
    if (text.isNotEmpty) parts.add(NamedSpeechPart.fragment(text));
    if (i < chunks.length - 1) parts.add(NamedSpeechPart.name(name));
  }
  return parts;
}

/// Disk cache for stitched Teacher B audio.
///
/// Name clips live in their own folder and are deleted when the saved first
/// name changes. Fragment clips stay, because they do not contain a name.
/// A synthesize that started for the previous name cannot write after the
/// rename: [adopt] bumps [ticket], and the late write deletes itself.
class NameSpeechCache {
  NameSpeechCache({Future<Directory> Function()? directory})
      : _directory = directory ?? _defaultDirectory;

  static final instance = NameSpeechCache();

  final Future<Directory> Function() _directory;
  final Map<String, Future<Uint8List>> _inflight = {};

  String? _activeName;
  int _ticket = 0;

  int get ticket => _ticket;

  bool sameTicket(int ticket) => ticket == _ticket;

  /// Binds this process to [firstName] without deleting clips. A cold start
  /// must keep the current name's file. A different name than the one already
  /// bound deletes every name clip.
  Future<void> remember(String firstName) async {
    final next = firstName.trim();
    if (next.isEmpty || next == _activeName) return;
    if (_activeName == null) {
      _activeName = next;
      return;
    }
    await forgetForRename(next);
  }

  /// Drops every name clip, including ones left from a previous launch, and
  /// rejects any synthesize that is still running for the old name.
  Future<void> forgetForRename(String firstName) async {
    final next = firstName.trim();
    if (next.isEmpty || next == _activeName) return;
    _activeName = next;
    _ticket++;
    _inflight.clear();
    final ticket = _ticket;
    await _wipeNames();
    if (ticket != _ticket) return;
  }

  Future<Uint8List> wavFor({
    required String text,
    required bool isName,
    required int ticket,
    required String cacheIdentity,
    required Future<Uint8List> Function() synth,
  }) async {
    final keyText = '$cacheIdentity\n$text';
    final file = File('${(await _folder(isName)).path}/${_fileKey(keyText)}.wav');
    final cached = await _readIfPresent(file);
    if (cached != null) {
      if (isName && ticket != _ticket) throw const NameSpeechSuperseded();
      return cached;
    }

    final pending = _inflight[file.path];
    if (pending != null) {
      final bytes = await pending;
      if (isName && ticket != _ticket) throw const NameSpeechSuperseded();
      return bytes;
    }

    final future = synth();
    _inflight[file.path] = future;
    try {
      final bytes = await future;
      if (bytes.isEmpty) {
        throw StateError('Name speech synthesis returned no audio');
      }
      if (isName && ticket != _ticket) throw const NameSpeechSuperseded();
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes, flush: true);
      if (isName && ticket != _ticket) {
        if (await file.exists()) await file.delete();
        throw const NameSpeechSuperseded();
      }
      return bytes;
    } finally {
      if (identical(_inflight[file.path], future)) {
        _inflight.remove(file.path);
      }
    }
  }

  Future<Directory> _folder(bool isName) async {
    final root = await _directory();
    return Directory(
      '${root.path}/name-speech/${isName ? 'names' : 'fragments'}',
    );
  }

  Future<void> _wipeNames() async {
    final dir = await _folder(true);
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  }

  Future<Uint8List?> _readIfPresent(File file) async {
    if (!await file.exists()) return null;
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) return null;
    return bytes;
  }

  static Future<Directory> _defaultDirectory() {
    return getApplicationSupportDirectory();
  }

  static String _fileKey(String text) {
    var hash = 2166136261;
    for (final unit in text.codeUnits) {
      hash = ((hash ^ unit) * 16777619) & 0x7fffffff;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }
}
