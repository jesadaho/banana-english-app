import 'dart:math';

import 'in_on_at_item.dart';
import 'in_on_at_pools.g.dart';

/// Static content + the local deal (mirrors the API's `dealInOnAt`).
abstract final class InOnAtContent {
  static const gameIconAsset = 'assets/images/in_on_at/game_icon.webp';
  static const bananaCost = 1;
  static const dealCount = 7;
  static const maxLives = 3;
  static const minTraps = 2;
  static const answers = ['in', 'on', 'at'];

  static const time = 'time';
  static const place = 'place';
  static const mix = 'mix';

  static final List<InOnAtTopic> topics = [
    InOnAtTopic(
      id: time,
      titleEn: 'Time',
      titleTh: 'เวลา',
      examplesEn: 'in July · on Monday · at 7 a.m.',
      poolSize: poolFor(time).length,
    ),
    InOnAtTopic(
      id: place,
      titleEn: 'Place',
      titleTh: 'สถานที่',
      examplesEn: 'in Bangkok · on the table · at home',
      isNew: true,
      poolSize: poolFor(place).length,
    ),
    InOnAtTopic(
      id: mix,
      titleEn: 'Mix',
      titleTh: 'รวม',
      examplesEn: 'เวลา + สถานที่ ปนกัน',
      requires: const [time, place],
      poolSize: inOnAtLocalPool.length,
    ),
  ];

  static InOnAtTopic? topicById(String id) {
    for (final t in topics) {
      if (t.id == id) return t;
    }
    return null;
  }

  static List<InOnAtItem> poolFor(String topicId) {
    if (topicId == mix) return inOnAtLocalPool;
    return inOnAtLocalPool.where((i) => i.topic == topicId).toList();
  }

  /// in / on / at as even as possible, at least [minTraps] trap items, shuffled.
  static List<InOnAtItem> deal(
    String topicId, {
    int count = dealCount,
    Random? random,
  }) {
    final rng = random ?? Random();
    final pool = poolFor(topicId);
    if (pool.isEmpty) return const [];
    final base = max(1, count ~/ answers.length);
    // A count that isn't a multiple of 3 gives the extra items to random answers.
    final extra = ([...answers]..shuffle(rng))
        .take(max(0, count - base * answers.length))
        .toSet();

    final picked = <InOnAtItem>[];
    for (final answer in answers) {
      final perAnswer = base + (extra.contains(answer) ? 1 : 0);
      final sources = topicId == mix
          ? [time, place]
              .map((t) => (pool
                    .where((i) => i.answer == answer && i.topic == t)
                    .toList()
                  ..shuffle(rng)))
              .toList()
          : [pool.where((i) => i.answer == answer).toList()..shuffle(rng)];
      var k = 0;
      while (picked.where((p) => p.answer == answer).length < perAnswer) {
        final source = sources[k % sources.length];
        if (source.isNotEmpty) picked.add(source.removeAt(0));
        if (sources.every((s) => s.isEmpty)) break;
        k++;
      }
    }

    var traps = picked.where((p) => p.trap).length;
    if (traps < minTraps) {
      final used = picked.map((p) => p.id).toSet();
      final spare = pool.where((i) => i.trap && !used.contains(i.id)).toList()
        ..shuffle(rng);
      for (final trap in spare) {
        if (traps >= minTraps) break;
        final idx =
            picked.indexWhere((p) => !p.trap && p.answer == trap.answer);
        if (idx < 0) continue;
        picked[idx] = trap;
        traps++;
      }
    }
    return picked..shuffle(rng);
  }
}

/// Copy for the learn screen and the in-card triangle, per topic.
class InOnAtTierCopy {
  const InOnAtTierCopy({
    required this.leadTh,
    required this.inTh,
    required this.onTh,
    required this.atTh,
    required this.examples,
    required this.exceptionA,
    required this.exceptionB,
  });

  final String leadTh;
  final String inTh;
  final String onTh;
  final String atTh;

  /// `in July`, `on Monday`, `at 7 a.m.`
  final List<String> examples;

  /// Exception line: "[A] แต่ [B]".
  final String exceptionA;
  final String exceptionB;

  static const timeCopy = InOnAtTierCopy(
    leadTh: 'ดูว่าเวลานั้นกว้างแค่ไหน แล้วเลือกชั้น',
    inTh: 'เดือน · ปี · ฤดู · ช่วงเวลาของวัน',
    onTh: 'วัน · วันที่',
    atTh: 'เวลาเป๊ะ ๆ',
    examples: ['in July', 'on Monday', 'at 7 a.m.'],
    exceptionA: 'in the morning',
    exceptionB: 'at night',
  );

  static const placeCopy = InOnAtTierCopy(
    leadTh: 'ดูว่าสถานที่นั้นกว้างแค่ไหน แล้วเลือกชั้น',
    inTh: 'ประเทศ · เมือง · ห้อง',
    onTh: 'พื้นผิว · ถนน',
    atTh: 'จุดเฉพาะ',
    examples: ['in Bangkok', 'on the table', 'at home'],
    exceptionA: 'in the car',
    exceptionB: 'on the bus',
  );

  static InOnAtTierCopy forTopic(String topicId) =>
      topicId == InOnAtContent.place ? placeCopy : timeCopy;

  /// Mix questions use the copy of the item's own pool.
  static InOnAtTierCopy forItem(InOnAtItem item) =>
      item.topic == InOnAtContent.place ? placeCopy : timeCopy;
}
