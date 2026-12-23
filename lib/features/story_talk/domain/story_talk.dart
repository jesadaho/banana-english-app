/// The Story Talks drawn in this app. The server only places the node
/// (`story_bites:<id>`); any other id there plays a clip.
const storyTalkIds = {'flying_photo', 'wake_up', 'club_box'};

/// Learners speak three times in every story.
const storyTalkSteps = 3;

/// What Max says, with the clip that says it.
class StoryLine {
  const StoryLine(this.clip, this.en, this.th, this.loudness);

  final String clip;
  final String en;
  final String th;

  /// How loud the clip is in 50 ms steps (0–9), so his mouth follows the voice.
  final String loudness;

  String get asset => 'audio/story_talk/$clip.mp3';

  Duration get length => Duration(milliseconds: loudness.length * 50);

  /// 0–1 mouth opening [seconds] into the clip.
  double mouthAt(double seconds) {
    if (seconds < 0) return 0;
    final at = seconds * 20;
    final i = at.floor();
    if (i >= loudness.length) return 0;
    double level(int j) =>
        j < loudness.length ? (loudness.codeUnitAt(j) - 48) / 9 : 0;
    return level(i) + (level(i + 1) - level(i)) * (at - i);
  }
}

/// Something to show the learner in either app language.
typedef StoryText = ({String en, String th});

/// The sentence to say, and its opening words for the first hint.
typedef StoryAnswer = ({String full, String start});

/// Nothing we can help with: say what the microphone heard.
StoryText heardNudge(String heard) => heard.trim().isEmpty
    ? (en: 'I could not hear you', th: 'ไม่ได้ยินเสียง ลองพูดอีกครั้ง')
    : (en: 'I heard "${heard.trim()}"', th: 'ได้ยินว่า "${heard.trim()}"');
