import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:banana_english/core/services/named_sentence_speech.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('splits only the four name-bearing teacher lines', () {
    final greetings = namedTeacherLineTemplates[1].replaceAll('{name}', 'Nana');
    final intro = namedTeacherLineTemplates[0].replaceAll('{name}', 'Nana');
    final introductions =
        namedTeacherLineTemplates[2].replaceAll('{name}', 'Nana');
    final stepTwo = namedTeacherLineTemplates[3].replaceAll('{name}', 'Nana');

    expect(_nameCount(splitNamedTeacherLine(intro, 'Nana')), 1);
    expect(_nameCount(splitNamedTeacherLine(greetings, 'Nana')), 1);
    expect(_nameCount(splitNamedTeacherLine(introductions, 'Nana')), 5);
    expect(_nameCount(splitNamedTeacherLine(stepTwo, 'Nana')), 3);

    final spaced = greetings.replaceAll('สวัสดีครับ Nana', 'สวัสดีครับ  Nana');
    expect(_nameCount(splitNamedTeacherLine(spaced, 'Nana')), 1);

    final otherHint = splitNamedTeacherLine(greetings, 'Anne');
    expect(
      otherHint!.where((part) => part.isName).map((part) => part.text),
      everyElement('Nana'),
    );
    expect(
      splitNamedTeacherLine(
        'ถูกต้องครับ doctor มี two syllables: DOC · tor',
        'tor',
      ),
      isNull,
    );
    expect(_nameCount(splitNamedTeacherLine(intro, '')), 1);
    expect(splitNamedTeacherLine('hello there', ''), isNull);
    final fromSentence = splitNamedTeacherLine(introductions, 'Ben');
    expect(
      fromSentence!.where((part) => part.isName).map((part) => part.text),
      everyElement('Nana'),
    );
    expect(lessonFirstName('Nana Smith'), 'Nana');
  });

  test('rename drops the old name clip and a late synthesize cannot restore it',
      () async {
    final root = await Directory.systemTemp.createTemp('name-speech');
    addTearDown(() => root.delete(recursive: true));
    final cache = NameSpeechCache(directory: () async => root);
    const identity = 'teacher-b';
    final ann = Uint8List.fromList(const [10, 20, 30, 40]);
    final fragment = Uint8List.fromList(const [1, 2, 3, 4]);

    await cache.remember('Ann');
    final cachedAnn = await cache.wavFor(
      text: 'Ann',
      isName: true,
      ticket: cache.ticket,
      cacheIdentity: identity,
      synth: () async => ann,
    );
    await cache.wavFor(
      text: 'สวัสดีครับ',
      isName: false,
      ticket: cache.ticket,
      cacheIdentity: identity,
      synth: () async => fragment,
    );
    expect(cachedAnn, ann);

    final restarted = NameSpeechCache(directory: () async => root);
    await restarted.remember('Ann');
    final fromDisk = await restarted.wavFor(
      text: 'Ann',
      isName: true,
      ticket: restarted.ticket,
      cacheIdentity: identity,
      synth: () async => throw StateError('should reuse Ann'),
    );
    expect(fromDisk, ann);

    final gate = Completer<Uint8List>();
    final staleTicket = restarted.ticket;
    final stale = restarted.wavFor(
      text: 'Ann',
      isName: true,
      ticket: staleTicket,
      cacheIdentity: '$identity-inflight',
      synth: () => gate.future,
    );
    await restarted.forgetForRename('Ben');
    gate.complete(Uint8List.fromList(const [9, 9, 9, 9]));
    await expectLater(stale, throwsA(isA<NameSpeechSuperseded>()));

    expect(_wavs(root, 'names'), isEmpty);
    expect(_wavs(root, 'fragments'), hasLength(1));

    var synthesized = 0;
    final ben = Uint8List.fromList(const [5, 6, 7, 8]);
    final played = await restarted.wavFor(
      text: 'Ben',
      isName: true,
      ticket: restarted.ticket,
      cacheIdentity: identity,
      synth: () async {
        synthesized++;
        return ben;
      },
    );
    expect(played, ben);
    expect(synthesized, 1);

    final again = await restarted.wavFor(
      text: 'Ben',
      isName: true,
      ticket: restarted.ticket,
      cacheIdentity: identity,
      synth: () async => throw StateError('should reuse Ben'),
    );
    expect(again, ben);
    expect(_wavs(root, 'names'), hasLength(1));
  });
}

int _nameCount(List<NamedSpeechPart>? parts) {
  expect(parts, isNotNull);
  return parts!.where((part) => part.isName).length;
}

List<File> _wavs(Directory root, String folder) {
  final dir = Directory('${root.path}/name-speech/$folder');
  if (!dir.existsSync()) return const [];
  return dir
      .listSync()
      .whereType<File>()
      .where((file) => file.path.endsWith('.wav'))
      .toList();
}
