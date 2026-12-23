import 'dart:math' as math;

import '../domain/club_box_story.dart';
import '../domain/story_talk.dart';
import 'club_box_scene.dart';
import 'story_talk_story.dart';

/// "The Club Box", for the Story Talk screen.
class ClubBoxStoryScene extends ClubBoxState {
  static final _random = math.Random();

  /// The hobby in the hint; the learner's own may be any other.
  ClubHobby _example = ClubHobby.hiking;
  bool _likesBaking = true;
  String? _said;

  @override
  String get friend => 'Bogy';
  @override
  StoryText get title => (en: 'The Club Box', th: 'กล่องชมรม');
  @override
  StoryText get picture => (
        en: 'Bogy brings a box of club gear, it bursts open, and Teacher B lands in it head first while Capy fishes',
        th: 'Bogy เอากล่องชมรมมา กล่องระเบิด ครูบีตกลงไปหัวทิ่ม ส่วน Capy นั่งตกปลา',
      );
  @override
  double get askAt => ClubBoxBeat.ask;
  @override
  double get chatAt => ClubBoxBeat.chat;
  @override
  StoryLine get opening => ClubBoxLines.baking;
  @override
  List<StoryCue> get cues => const [
        StoryCue(.1, caption: (
          en: 'First day of Adventure Club',
          th: 'วันแรกของชมรมผจญภัย'
        )),
        StoryCue(ClubBoxBeat.push, effect: 'dash', clear: true),
        StoryCue(ClubBoxBeat.shake - .1, effect: 'rumble', caption: (
          en: 'Bogy brought the club box!',
          th: 'Bogy เอากล่องชมรมมาแล้ว!'
        )),
        StoryCue(ClubBoxBeat.burst - .05, effect: 'burst', clear: true),
        StoryCue(ClubBoxBeat.inBox, effect: 'slap'),
        StoryCue(ClubBoxBeat.ask, line: ClubBoxLines.baking),
      ];

  @override
  void begin() {
    super.begin();
    _example = ClubHobby.values[_random.nextInt(ClubHobby.values.length)];
    _likesBaking = true;
    _said = null;
    hobby = _example;
    scene = 0;
    dislikes = false;
    boomAt = tryAt = biteAt = ClubBoxState.notYet;
    endAt = null;
    resetPanel();
  }

  @override
  void openChat(double clock) {
    super.openChat(clock);
    movePanel(true, clock);
  }

  int get _question => step.clamp(0, storyTalkSteps - 1);

  @override
  StoryText get ask => switch (_question) {
        0 => (
            en: 'Tell Bogy the truth: do you like baking or not?',
            th: 'ตอบ Bogy ตามจริงได้เลย',
          ),
        1 => (
            en: 'Tell Bogy your hobby. Anything you like!',
            th: 'บอกงานอดิเรกของคุณ อะไรก็ได้',
          ),
        _ => (
            en: 'Look at what Capy is doing, then answer Bogy',
            th: 'ดูว่า Capy กำลังทำอะไร แล้วตอบ Bogy',
          ),
      };

  @override
  String? get guideTh => step == 0 ? 'ชอบหรือไม่ชอบทำขนม' : null;

  @override
  StoryAnswer get answer => clubBoxAnswer(_question,
      likesBaking: _likesBaking, hobby: _example, said: _said);

  @override
  String get fullHint => step > 0
      ? answer.full
      : '${clubBoxAnswer(0).full}\n${clubBoxAnswer(0, likesBaking: false).full}';

  @override
  List<String> get expectedWords => switch (step) {
        0 => const ['yes', 'no', 'i', 'like', 'love', "don't", 'baking'],
        1 => const [
            'i', 'like', 'love', 'enjoy', 'hiking', 'skating', 'surfing', //
            'gaming', 'cycling', 'jogging', 'fishing', 'baking',
          ],
        _ => const ['Capy', 'he', 'likes', 'enjoys', 'fishing'],
      };

  @override
  String? get likelyPhrase => step < 2 ? null : answer.full;

  @override
  StoryText? judge(String heard) {
    final verdict = judgeClubBox(heard, step);
    final miss = verdict.miss;
    if (miss != null) return clubBoxNudge(miss, heard);
    if (step == 0) {
      _likesBaking = verdict.likesBaking ?? true;
      dislikes = !_likesBaking;
    }
    if (step == 1) {
      hobby = verdict.hobby;
      _said = verdict.said;
    }
    return null;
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
        boomAt = now + .75;
        if (!await stage.wait(.75)) return false;
        stage.effect('splat');
        if (!await stage.wait(.8)) return false;
        if (!await say(ClubBoxLines.whatDoYouLike(likesBaking: _likesBaking))) {
          return false;
        }
        scene = 1;
        return true;
      case 1:
        const crash = ClubBoxBeat.crash;
        tryAt = now;
        stage.effect('peel');
        if (!await stage.wait(.35)) return false;
        stage.effect(switch (hobby) {
          ClubHobby.skating || ClubHobby.surfing => 'dash',
          _ => 'boing',
        });
        if (!await stage.wait(crash - .35)) return false;
        stage.effect('crash');
        if (!await stage.wait(ClubBoxBeat.tryOut - crash)) return false;
        scene = 2;
        return say(ClubBoxLines.whatDoesCapyLike(hobby));
      default:
        biteAt = now;
        stage.effect('reel');
        return await stage.wait(.5) &&
            await say(ClubBoxLines.fishing, -.3) &&
            await _reelIn(stage);
    }
  }

  /// The big fish is Teacher B.
  Future<bool> _reelIn(StoryStage stage) async {
    stage
      ..caption(null)
      ..hidePanel();
    movePanel(false, stage.clock);
    if (!await stage.wait(.3)) return false;
    endAt = stage.clock;
    stage.effect('boing');
    if (!await stage.wait(ClubBoxBeat.land)) return false;
    stage.effect('slap');
    if (!await stage.wait(.45)) return false;
    stage.say(ClubBoxLines.teacher);
    final length = ClubBoxLines.teacher.length.inMilliseconds / 1000;
    if (!await stage.wait(length + .5)) return false;
    stage.caption((en: 'Capy caught Teacher B', th: 'Capy ตกได้ครูบี'));
    if (!await stage.wait(2.2)) return false;
    stage.caption(null);
    movePanel(true, stage.clock);
    return true;
  }

  @override
  ClubBoxPainter painter({required double film, required double clock}) =>
      ClubBoxPainter(film: film, clock: clock, state: this);
}
