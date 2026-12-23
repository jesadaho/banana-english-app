import 'dart:async';
import 'dart:math' as math;

import '../domain/story_talk.dart';
import '../domain/wake_up_story.dart';
import 'story_talk_story.dart';
import 'wake_up_scene.dart';

/// "We're Late!", for the Story Talk screen.
class WakeUpStoryScene extends WakeUpState {
  static final _random = math.Random();

  @override
  StoryText get title => (en: "We're Late!", th: 'สายแล้ว!');
  @override
  StoryText get picture => (
        en: 'Max wakes up late, grabs Teacher B instead of his bag, and runs out to find the moon',
        th: 'Max ตื่นสาย คว้าครูบีแทนกระเป๋า แล้ววิ่งออกไปเจอพระจันทร์',
      );
  @override
  double get askAt => WakeUpBeat.ask;
  @override
  double get chatAt => WakeUpBeat.chat;
  @override
  StoryLine get opening => WakeUpLines.late;
  @override
  List<StoryCue> get cues => const [
        StoryCue(WakeUpBeat.ring,
            effect: 'alarm',
            caption: (en: 'The alarm is ringing!', th: 'นาฬิกาปลุกดังแล้ว!')),
        StoryCue(WakeUpBeat.up, effect: 'boing'),
        StoryCue(WakeUpBeat.dash, effect: 'dash'),
        StoryCue(WakeUpBeat.stop - .15, effect: 'brake', clear: true),
        StoryCue(WakeUpBeat.stop + .1, caption: (
          en: 'Max grabbed his bag!',
          th: 'Max คว้ากระเป๋ามาแล้ว!'
        )),
        StoryCue(WakeUpBeat.see, caption: (en: '…Wait.', th: '…เดี๋ยวนะ')),
        StoryCue(WakeUpBeat.floor, effect: 'slap', clear: true),
        StoryCue(WakeUpBeat.ask, line: WakeUpLines.late),
      ];

  @override
  void begin() {
    super.begin();
    // Never the same time twice in a row.
    final others = [
      for (final time in WakeUpClock.values)
        if (time != alarm) time,
    ];
    alarm = others[_random.nextInt(others.length)];
    scene = 0;
    ready = true;
    pickedAt = bagAt = mineAt = tableAt = WakeUpState.notYet;
    endAt = null;
    resetPanel();
  }

  @override
  void openChat(double clock) {
    super.openChat(clock);
    pickedAt = clock + .3;
    movePanel(true, clock);
  }

  int get _question => step.clamp(0, storyTalkSteps - 1);

  @override
  StoryText get ask => switch (_question) {
        0 => (
            en: 'Look at the clock, then tell Max the time',
            th: 'ดูนาฬิกา แล้ว'
          ),
        1 => (
            en: 'Look at the name on the bag, then answer Max',
            th: 'ดูป้ายชื่อบนกระเป๋า แล้วตอบ Max',
          ),
        _ => (
            en: 'Ready or not? Tell Max the truth',
            th: 'พร้อมหรือไม่พร้อม ตอบ Max ตามจริงได้เลย',
          ),
      };

  @override
  String? get guideTh => step == 0 ? 'บอกเวลาให้ Max' : null;

  @override
  StoryAnswer get answer => wakeUpAnswer(_question, alarm, ready: ready);

  @override
  String get fullHint => step < 2
      ? answer.full
      : '${wakeUpAnswer(2, alarm).full}\n${wakeUpAnswer(2, alarm, ready: false).full}';

  @override
  List<String> get expectedWords => switch (step) {
        0 => const ['it', 'is', 'seven', 'fifteen', 'thirty'],
        1 => const ['no', 'this', 'is', 'my', 'bag'],
        _ => const ['yes', 'no', 'i', 'am', 'not', 'ready'],
      };

  @override
  String? get likelyPhrase => step < 2 ? answer.full : null;

  @override
  StoryText? judge(String heard) {
    final verdict = judgeWakeUp(heard, step, alarm);
    ready = verdict.ready ?? ready;
    final miss = verdict.miss;
    return miss == null ? null : wakeUpNudge(miss, heard);
  }

  @override
  Future<bool> reply(StoryStage stage) async {
    Future<bool> say(StoryLine line, [double after = .1]) {
      stage.say(line);
      return stage.wait(line.length.inMilliseconds / 1000 + after);
    }

    final now = stage.clock;
    switch (step) {
      case 0:
        // The bag comes out as he starts to ask about it.
        final pause = alarm == WakeUpClock.fifteen ? 1.8 : 1.3;
        scene = 1;
        tableAt = now;
        bagAt = now + pause;
        unawaited(stage.wait(pause).then((on) {
          if (on) stage.effect('peel');
        }));
        return say(WakeUpLines.isThisMyBag(alarm));
      case 1:
        mineAt = now;
        stage.effect('peel');
        if (!await say(WakeUpLines.sorry)) return false;
        scene = 2;
        return true;
      default:
        return await say(WakeUpLines.letsGo(ready: ready), .05) &&
            await _runOut(stage);
    }
  }

  /// Out of the door, and into the night.
  Future<bool> _runOut(StoryStage stage) async {
    stage
      ..caption(null)
      ..hidePanel();
    movePanel(false, stage.clock);
    endAt = stage.clock;
    stage.effect('dash');
    if (!await stage.wait(1)) return false;
    stage.effect('crickets');
    if (!await stage.wait(.55)) return false;
    stage.effect('brake');
    if (!await stage.wait(.9)) return false;
    stage.caption((
      en: '${_capital(alarm.en)} in the morning? It is night!',
      th: '${alarm.th}ที่ไหนกัน… นี่มัน${alarm.nightTh}!',
    ));
    if (!await stage.wait(1.25)) return false;
    stage.say(WakeUpLines.night);
    final length = WakeUpLines.night.length.inMilliseconds / 1000;
    if (!await stage.wait(length + .9)) return false;
    stage
      ..caption(null)
      ..effect('crickets');
    if (!await stage.wait(1.2)) return false;
    movePanel(true, stage.clock);
    return true;
  }

  static String _capital(String s) => s[0].toUpperCase() + s.substring(1);

  @override
  WakeUpPainter painter({required double film, required double clock}) =>
      WakeUpPainter(film: film, clock: clock, state: this);
}
