import 'story_talk.dart';

/// "The Club Box": Bogy's box of club gear bursts open and Teacher B lands in
/// it, head first. Nobody sees him while Bogy asks the learner about baking,
/// about their own hobby, and about Capy, who then reels him in.
enum ClubHobby { hiking, skating, surfing }

abstract final class ClubBoxLines {
  static const baking = StoryLine(
      'club_baking',
      'Do you like baking?',
      'คุณชอบทำขนมไหม',
      '00000031887642237989667100145867711310688720596434300000000');
  static const _yes = StoryLine(
      'club_yes',
      'Great! What do you like?',
      'เยี่ยม! แล้วคุณชอบอะไรอีก',
      '00000220599558764110002132385004423489621774322200100000');
  static const _no = StoryLine(
      'club_no',
      'Oh no! What do you like?',
      'อ้าว! งั้นคุณชอบอะไร',
      '000000067798898787656566565430000026586500585335998213755544530120000');
  static const _hiking = StoryLine(
      'club_hiking',
      'Hiking! What does Capy like?',
      'เดินป่าเหรอ! แล้ว Capy ชอบอะไรล่ะ',
      '00000011266454018999751000003755960078654021673430475556763242011100');
  static const _skating = StoryLine(
      'club_skating',
      'Skating! What does Capy like?',
      'เล่นสเก็ตเหรอ! แล้ว Capy ชอบอะไรล่ะ',
      '00000111201447898165679610000013258600372100133765304559966642310100000');
  static const _surfing = StoryLine(
      'club_surfing',
      'Surfing! What does Capy like?',
      'เล่นเซิร์ฟเหรอ! แล้ว Capy ชอบอะไรล่ะ',
      '000000111166669700775556510000024459730295200114248800978677743331010000');
  static const _wow = StoryLine(
      'club_wow',
      'Wow! What does Capy like?',
      'ว้าว! แล้ว Capy ชอบอะไรล่ะ',
      '000015322385234576777765300000144437975000265455732100232169852097786997543353101110000');
  static const fishing = StoryLine(
      'club_fishing',
      'Wow! A big fish!',
      'ว้าว! ปลาตัวใหญ่!',
      '000000133684344455998201200585420028667664500000878899535671000');
  static const teacher = StoryLine('club_end', 'Oh! Teacher B!',
      'อ้าว! ครูบีนี่นา!', '000000065679892000001764213684200696564664332100');

  static StoryLine whatDoYouLike({required bool likesBaking}) =>
      likesBaking ? _yes : _no;

  /// Any hobby is a right answer; Bogy names the ones he has gear for.
  static StoryLine whatDoesCapyLike(ClubHobby? hobby) => switch (hobby) {
        ClubHobby.hiking => _hiking,
        ClubHobby.skating => _skating,
        ClubHobby.surfing => _surfing,
        null => _wow,
      };

  static List<StoryLine> get all => [
        baking,
        _yes,
        _no,
        for (final hobby in [...ClubHobby.values, null])
          whatDoesCapyLike(hobby),
        fishing,
        teacher,
      ];
}

/// The model sentence; [said] replaces it with the learner's own hobby.
StoryAnswer clubBoxAnswer(int step,
        {bool likesBaking = true,
        ClubHobby hobby = ClubHobby.hiking,
        String? said}) =>
    switch (step) {
      0 => (
          full:
              likesBaking ? 'Yes, I like baking.' : "No, I don't like baking.",
          start: "Yes, I like …\nNo, I don't like …",
        ),
      1 => (full: said ?? 'I enjoy ${hobby.name}.', start: 'I enjoy …'),
      _ => (full: 'Capy enjoys fishing.', start: 'Capy enjoys …'),
    };

enum ClubBoxMiss {
  other,
  fullSentence,

  /// Told Bogy what they do not like.
  dislike,

  /// Another hobby than the one Capy is busy with.
  capy,
}

class ClubBoxVerdict {
  const ClubBoxVerdict.pass({this.likesBaking, this.hobby, this.said})
      : miss = null;
  const ClubBoxVerdict.retry(ClubBoxMiss this.miss)
      : likesBaking = null,
        hobby = null,
        said = null;

  final ClubBoxMiss? miss;

  /// Step 0: both answers are right.
  final bool? likesBaking;

  /// Step 1: the hobby, when Bogy has gear for it, and their sentence.
  final ClubHobby? hobby;
  final String? said;
}

/// Everyday STT slips for short words said by Thai speakers.
const _aliases = <String, String>{
  'likes': 'like',
  'liked': 'like',
  'light': 'like',
  'loves': 'love',
  'enjoys': 'enjoy',
  'enjoyed': 'enjoy',
  'yeah': 'yes',
  'yep': 'yes',
  'nope': 'no',
  'know': 'no',
  'bake': 'baking',
  'biking': 'baking',
  'making': 'baking',
  'banking': 'baking',
  'cappy': 'capy',
  'cappie': 'capy',
  'capi': 'capy',
  'copy': 'capy',
  'kathy': 'capy',
  'cathy': 'capy',
  'capybara': 'capy',
  'fish': 'fishing',
  'phishing': 'fishing',
  'fission': 'fishing',
  'finishing': 'fishing',
};

const _likes = {'like', 'love', 'enjoy'};

/// Words that name no hobby on their own.
const _small = {
  'i', 'you', 'he', 'she', 'it', 'we', 'they', 'my', 'a', 'an', 'the', 'is',
  'am', 'are', 'to', 'do', 'does', 'yes', 'no', 'not', 'and', 'so', 'very',
  'much', 'really', 'too', 'also', 'um', 'uh', 'well', 'hobby', 'capy', //
  ..._likes,
};

List<String> _words(String text) => text
    .toLowerCase()
    .replaceAll(RegExp('[’‘]'), "'")
    .replaceAll(RegExp(r"\bdon'?t\b|\bdoesn'?t\b"), 'do not')
    .replaceAll("n't", ' not')
    .replaceAll("'s", ' is')
    .replaceAll("'m", ' am')
    .replaceAll(RegExp('[^a-z ]+'), ' ')
    .split(RegExp(r'\s+'))
    .where((w) => w.isNotEmpty)
    .toList();

bool _isActivity(String word) =>
    word.endsWith('ing') &&
    !const {'morning', 'evening', 'something', 'nothing', 'thing'}
        .contains(word);

ClubHobby? _gearFor(Iterable<String> words) {
  for (final word in words) {
    if (word.startsWith('hik')) return ClubHobby.hiking;
    if (word.startsWith('skat')) return ClubHobby.skating;
    if (word.startsWith('surf')) return ClubHobby.surfing;
  }
  return null;
}

/// Judges meaning, not a script: "Yes, I do", "I like cooking" and "He is
/// fishing" all pass.
ClubBoxVerdict judgeClubBox(String transcript, int step) {
  final raw = _words(transcript);
  final words = [for (final w in raw) _aliases[w] ?? w];
  final said = words.toSet();
  final denies = said.contains('no') || said.contains('not');
  final verb = said.any(_likes.contains);
  switch (step) {
    case 0:
      final about = said.contains('baking') || said.contains('it');
      final short = said.contains('do') && (denies || said.contains('yes'));
      final other = words.any((w) => !_small.contains(w) && w != 'baking');
      if (said.contains('i') && (verb && (about || !other) || short && !verb)) {
        return ClubBoxVerdict.pass(likesBaking: !denies);
      }
      return ClubBoxVerdict.retry(
          about || denies || said.contains('yes') || verb && !other
              ? ClubBoxMiss.fullSentence
              : ClubBoxMiss.other);
    case 1:
      final at = words.indexWhere(_likes.contains);
      final hobby = raw.skip(at + 1).where((w) => w != 'very' && w != 'much');
      final named = hobby.any((w) => !_small.contains(w));
      if (at >= 0 && denies) {
        return const ClubBoxVerdict.retry(ClubBoxMiss.dislike);
      }
      if (at >= 0 && named && (said.contains('i') || said.contains('we'))) {
        return ClubBoxVerdict.pass(
            hobby: _gearFor(hobby),
            said: 'I ${words[at]} ${hobby.take(5).join(' ')}.');
      }
      final isHobby = raw.indexOf('is');
      if (raw.contains('hobby') && isHobby >= 0) {
        final about = raw.skip(isHobby + 1);
        if (!denies && about.any((w) => !_small.contains(w))) {
          return ClubBoxVerdict.pass(
              hobby: _gearFor(about),
              said: 'My hobby is ${about.take(5).join(' ')}.');
        }
      }
      final alone = raw.any(_isActivity) || _gearFor(raw) != null;
      return ClubBoxVerdict.retry(
          at >= 0 || alone ? ClubBoxMiss.fullSentence : ClubBoxMiss.other);
    default:
      final who = ['capy', 'he', 'she', 'it'].any(said.contains);
      if (said.contains('fishing') && !denies) {
        return who && (verb || said.contains('is'))
            ? const ClubBoxVerdict.pass()
            : const ClubBoxVerdict.retry(ClubBoxMiss.fullSentence);
      }
      return ClubBoxVerdict.retry(
          who && verb || _gearFor(raw) != null || raw.any(_isActivity)
              ? ClubBoxMiss.capy
              : ClubBoxMiss.other);
  }
}

StoryText clubBoxNudge(ClubBoxMiss miss, String heard) => switch (miss) {
      ClubBoxMiss.fullSentence => (
          en: 'Nice! Now say the whole sentence',
          th: 'ใกล้แล้ว! ลองพูดทั้งประโยค',
        ),
      ClubBoxMiss.dislike => (
          en: 'Now tell Bogy something you do like',
          th: 'ลองบอกสิ่งที่คุณชอบทำดูนะ',
        ),
      ClubBoxMiss.capy => (
          en: 'Look at what Capy is holding',
          th: 'ลองดูว่า Capy ถืออะไรอยู่',
        ),
      ClubBoxMiss.other => heardNudge(heard),
    };
