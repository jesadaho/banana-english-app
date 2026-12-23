import '../domain/flying_photo_story.dart';
import '../domain/story_talk.dart';
import 'flying_photo_scene.dart';
import 'story_talk_story.dart';

/// "The Flying Photo", for the Story Talk screen.
class FlyingPhotoStoryScene extends FlyingPhotoState {
  @override
  StoryText get title => (en: 'The Flying Photo', th: 'รูปปลิว!');
  @override
  StoryText get picture => (
        en: 'A family photo lands on Teacher B and Max picks it up',
        th: 'รูปครอบครัวปลิวไปแปะหน้าครูบี แล้ว Max หยิบมาดู',
      );
  @override
  double get askAt => FlyingPhotoBeat.ask;
  @override
  double get chatAt => FlyingPhotoBeat.chat;
  @override
  StoryLine get opening => MaxLine.who;
  @override
  List<StoryCue> get cues => const [
        StoryCue(FlyingPhotoBeat.wind, effect: 'wind', caption: (
          en: 'The wind takes your family photo!',
          th: 'ลมพัดรูปครอบครัวหลุดจากสมุดของคุณ!',
        )),
        StoryCue(FlyingPhotoBeat.splat, effect: 'slap', clear: true),
        StoryCue(FlyingPhotoBeat.peel, effect: 'peel'),
        StoryCue(FlyingPhotoBeat.ask, line: MaxLine.who),
      ];

  @override
  void begin() {
    super.begin();
    pick = PhotoPerson.mother;
    flashAt = -9;
    snap = null;
  }

  @override
  void openChat(double clock) {
    super.openChat(clock);
    pickedAt = clock + .3;
  }

  int get _question => step.clamp(0, storyTalkSteps - 1);

  @override
  StoryText get ask => switch (_question) {
        0 => (
            en: 'Pick someone, then answer Max',
            th: 'เลือกคนในรูป แล้วบอก Max ว่า',
          ),
        1 => (
            en: "Look at your ${pick.en}'s clothes, then answer Max",
            th: 'ดูชุดของ${pick.th}ในรูป แล้วตอบ Max',
          ),
        _ => (
            en: 'Look at their faces, then answer Max',
            th: 'ดูหน้าทุกคนในรูป แล้วตอบ Max',
          ),
      };

  /// Only the first answer is guided; later ones come from the photo.
  @override
  String? get guideTh => step == 0 ? '“นี่คือ${pick.th}ของฉัน”' : null;

  @override
  List<StoryChoice> choices(double clock) => step > 0
      ? const []
      : [
          for (final person in PhotoPerson.values)
            (
              label: (en: person.en, th: person.th),
              selected: person == pick,
              pick: () {
                pick = person;
                pickedAt = clock;
              },
            ),
        ];

  @override
  StoryAnswer get answer => flyingPhotoAnswer(_question, pick);

  @override
  List<String> get expectedWords => switch (step) {
        0 => const ['this', 'is', 'my', 'mother', 'father', 'sister'],
        1 => const ['she', 'he', 'is', 'a', 'doctor', 'teacher', 'student'],
        _ => const ['they', 'are', 'happy', 'yes'],
      };

  @override
  StoryText? judge(String heard) {
    final verdict = judgeFlyingPhoto(heard, step, pick);
    pick = verdict.person ?? pick;
    return switch (verdict.miss) {
      null => null,
      StoryTalkMiss.fullSentence => (
          en: 'Nice! Now say the whole sentence',
          th: 'ใกล้แล้ว! ลองพูดทั้งประโยค',
        ),
      StoryTalkMiss.pronoun => (
          en: 'Is it He or She for ${pick.en}?',
          th: '${pick.th}ต้องใช้ He หรือ She นะ',
        ),
      StoryTalkMiss.job => (
          en: 'Look at the clothes again',
          th: 'ลองดูชุดในรูปอีกทีนะ',
        ),
      StoryTalkMiss.other => heardNudge(heard),
    };
  }

  @override
  Future<bool> reply(StoryStage stage) async {
    final last = step == storyTalkSteps - 1;
    final line = switch (step) {
      0 => MaxLine.isTeacher(pick),
      1 => MaxLine.areTheyHappy(pick),
      _ => MaxLine.end,
    };
    if (last) step = storyTalkSteps;
    stage.say(line);
    if (!await stage.wait(line.length.inMilliseconds / 1000)) return false;
    if (!last) return true;
    final size = stage.size;
    if (size != null) {
      painter(film: chatAt, clock: stage.clock).takeSnap(size);
    }
    stage.effect('shutter');
    return stage.wait(.5);
  }

  @override
  FlyingPhotoPainter painter({required double film, required double clock}) =>
      FlyingPhotoPainter(film: film, clock: clock, state: this);
}
