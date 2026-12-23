import 'package:flutter/widgets.dart';

import '../domain/story_talk.dart';
import 'club_box_story_scene.dart';
import 'flying_photo_story_scene.dart';
import 'story_art.dart';
import 'wake_up_story_scene.dart';

/// What a story can ask of the screen while it answers the learner.
abstract interface class StoryStage {
  /// Free-running seconds, the same clock the scene is painted with.
  double get clock;

  /// Size of the picture, or null before it is laid out.
  Size? get size;

  /// Max speaks; the bubble stays until the next line or [caption].
  void say(StoryLine line);

  /// Replaces what Max said with a line about the story, or with nothing.
  void caption(StoryText? text);
  void effect(String name);

  /// Slides the answer panel away for a scene without questions.
  void hidePanel();

  /// False when the learner left or started again: stop there.
  Future<bool> wait(double seconds);
}

/// Something that happens at one moment of the opening film.
class StoryCue {
  const StoryCue(this.at,
      {this.effect, this.caption, this.clear = false, this.line});

  final double at;
  final String? effect;
  final StoryText? caption;

  /// Takes the caption away.
  final bool clear;
  final StoryLine? line;
}

/// Someone or something the learner can choose to talk about.
typedef StoryChoice = ({StoryText label, bool selected, VoidCallback pick});

/// One Story Talk: its film, its three questions and its picture. The screen
/// owns the microphone, hints, price and reward, which are the same for all.
abstract class StoryTalkStory {
  StoryTalkStory();

  factory StoryTalkStory.of(String id) => switch (id) {
        'wake_up' => WakeUpStoryScene(),
        'club_box' => ClubBoxStoryScene(),
        _ => FlyingPhotoStoryScene(),
      };

  StoryText get title;

  /// Who asks the questions.
  String get friend => 'Max';

  /// The picture, for screen readers.
  StoryText get picture;

  /// Film seconds: Max asks, then the answer panel opens.
  double get askAt;
  double get chatAt;
  StoryLine get opening;
  List<StoryCue> get cues;

  /// 0–2 while Max waits for that answer.
  int step = 0;
  bool chatting = false;
  bool listening = false;
  bool still = false;

  /// The app is in English; a few words in the picture follow it.
  bool english = false;
  double mouth = 0;

  /// When the last answer was accepted; -9 means "not yet".
  double reactAt = -9;

  /// Back to the start of the film.
  @mustCallSuper
  void begin() {
    step = 0;
    chatting = listening = false;
    reactAt = -9;
  }

  @mustCallSuper
  void openChat(double clock) => chatting = true;

  StoryText get ask;

  /// Thai cue for the answer, for the questions the picture does not explain.
  String? get guideTh => null;
  List<StoryChoice> choices(double clock) => const [];
  StoryAnswer get answer;

  /// The second hint; both sentences when two are right.
  String get fullHint => answer.full;
  List<String> get expectedWords;

  /// One sentence to expect, or null when several are equally right.
  String? get likelyPhrase => answer.full;

  /// What to try again, or null when the answer is right.
  StoryText? judge(String heard);

  /// Max answers the learner. False when the run ended meanwhile.
  Future<bool> reply(StoryStage stage);

  CustomPainter painter({required double film, required double clock});
}

/// The picture moves up to clear the answer panel.
mixin StoryPanelCamera on StoryTalkStory {
  bool _panel = false;
  double _panelAt = -9;

  void movePanel(bool shown, double clock) {
    _panel = shown;
    _panelAt = clock;
  }

  void resetPanel() => movePanel(false, -9);

  double panelEase(double clock) {
    final k = artSeg(clock, _panelAt, _panelAt + .5);
    return _panel ? k : 1 - k;
  }
}
