import 'story_talk.dart';

/// "The Flying Photo": Max finds the learner's family photo and asks about it.
/// The learner answers three times. Lines, audio and scene ship with the app;
/// the server only places the node (`story_bites:flying_photo`).
abstract final class FlyingPhotoStory {
  static const id = 'flying_photo';
  static const steps = storyTalkSteps;
}

/// Someone in the family photo.
enum PhotoPerson {
  mother('mother', 'แม่', 'She', 'doctor', 'หมอ'),
  father('father', 'พ่อ', 'He', 'teacher', 'ครู'),
  sister('sister', 'พี่สาว', 'She', 'student', 'นักเรียน');

  const PhotoPerson(this.en, this.th, this.pronoun, this.job, this.jobTh);

  final String en;
  final String th;
  final String pronoun;
  final String job;
  final String jobTh;
}

/// What Max says in this story.
abstract final class MaxLine {
  static const who =
      StoryLine('who', 'Oh! Who is this?', 'โอ้! นี่ใครเหรอ', _who);
  static const end =
      StoryLine('end', 'Aww! Thank you!', 'น่ารักจัง ขอบคุณนะ!', _end);

  static StoryLine isTeacher(PhotoPerson p) => StoryLine(
        p.en,
        'Your ${p.en}! Is ${p.pronoun.toLowerCase()} a teacher?',
        '${p.th}ของคุณนี่เอง! เป็นครูหรือเปล่า',
        _loudness[p.en]!,
      );

  static StoryLine areTheyHappy(PhotoPerson p) => StoryLine(
        p.job,
        'A ${p.job}! Are they happy?',
        '${p.jobTh}เหรอ! แล้วทุกคนมีความสุขไหม',
        _loudness[p.job]!,
      );

  static const _who = '000000026655564420000016479500004565644210100000';
  static const _end = '000000048898778663000057223101335956645410000';
  static const _loudness = <String, String>{
    'mother': '0000012684434686039642100000043222236730111220215763100000',
    'father': '00001266200067789725666630000007711114376101323343034677620000',
    'sister': '000001286111177512047763100000554334669810124320125754200000',
    'doctor': '00000376310019679400178777100000016611487551135441056554200000',
    'teacher': '0000049300245687001385643100000651533112433106764510000',
    'student': '00000078533210278576785553111000002996276431125553033334520000',
  };
}

/// The sentence for [step], and its opening words for the first hint.
StoryAnswer flyingPhotoAnswer(int step, PhotoPerson p) => switch (step) {
      0 => (full: 'This is my ${p.en}.', start: 'This is my …'),
      1 => (
          full: '${p.pronoun} is a ${p.job}.',
          start: '${p.pronoun} is a …',
        ),
      _ => (full: 'They are happy.', start: 'They are …'),
    };

/// What was wrong with an answer, so the retry can say something useful.
enum StoryTalkMiss {
  /// Nothing that belongs to this question.
  other,

  /// The person or feeling alone, without the rest of the sentence.
  fullSentence,

  /// "He" for mother or sister, "She" for father.
  pronoun,

  /// Right person, but not the job the photo shows.
  job,
}

class StoryTalkVerdict {
  const StoryTalkVerdict.pass({this.person}) : miss = null;
  const StoryTalkVerdict.retry(StoryTalkMiss this.miss) : person = null;

  final StoryTalkMiss? miss;

  /// Step 0 only: who the learner named, which may not be the chip they picked.
  final PhotoPerson? person;

  bool get passed => miss == null;
}

const _personWords = <String, PhotoPerson>{
  'mother': PhotoPerson.mother,
  'mom': PhotoPerson.mother,
  'mum': PhotoPerson.mother,
  'mommy': PhotoPerson.mother,
  'mama': PhotoPerson.mother,
  'father': PhotoPerson.father,
  'dad': PhotoPerson.father,
  'daddy': PhotoPerson.father,
  'papa': PhotoPerson.father,
  'sister': PhotoPerson.sister,
};

/// Everyday STT slips for short words said by Thai speakers.
const _aliases = <String, String>{
  'doctors': 'doctor',
  'dr': 'doctor',
  'teachers': 'teacher',
  'students': 'student',
  'mothers': 'mother',
  'fathers': 'father',
  'sisters': 'sister',
  'sea': 'she',
  'see': 'she',
  'shi': 'she',
  'their': 'they',
  'there': 'they',
  'dey': 'they',
  'day': 'they',
};

List<String> _tokens(String text) => text
    .toLowerCase()
    .replaceAll(RegExp('[’‘]'), "'")
    // "she's a doctor" → "she is a doctor"
    .replaceAll("n't", ' not')
    .replaceAll("'s", ' is')
    .replaceAll("'re", ' are')
    .replaceAll(RegExp('[^a-z ]+'), ' ')
    .split(RegExp(r'\s+'))
    .where((w) => w.isNotEmpty)
    .map((w) => _aliases[w] ?? w)
    .toList();

/// Judges meaning, not a script: "Yes, they are" and "She's a doctor" pass.
/// Articles are never the reason to fail a first conversation.
StoryTalkVerdict judgeFlyingPhoto(
  String transcript,
  int step,
  PhotoPerson picked,
) {
  final heard = _tokens(transcript);
  final said = heard.toSet();
  switch (step) {
    case 0:
      final people = {
        for (final w in heard)
          if (_personWords[w] != null) _personWords[w]!,
      };
      if (people.isEmpty) {
        return const StoryTalkVerdict.retry(StoryTalkMiss.other);
      }
      if (!said.contains('my')) {
        return const StoryTalkVerdict.retry(StoryTalkMiss.fullSentence);
      }
      return StoryTalkVerdict.pass(
        person: people.contains(picked) ? picked : people.first,
      );
    case 1:
      final right = picked.pronoun.toLowerCase();
      final wrong = right == 'she' ? 'he' : 'she';
      final jobs = PhotoPerson.values.map((p) => p.job).where(said.contains);
      // Max asks "Is he a teacher?": for the father, the short answer is right.
      final denies = said.contains('no') || said.contains('not');
      if (jobs.isEmpty && said.contains(right) && said.contains('is')) {
        if (denies) return const StoryTalkVerdict.retry(StoryTalkMiss.job);
        if (said.contains('yes')) {
          return picked == PhotoPerson.father
              ? const StoryTalkVerdict.pass()
              : const StoryTalkVerdict.retry(StoryTalkMiss.job);
        }
      }
      if (!said.contains(picked.job)) {
        return StoryTalkVerdict.retry(
          jobs.isEmpty ? StoryTalkMiss.other : StoryTalkMiss.job,
        );
      }
      if (said.contains(right) || _personWords.keys.any(said.contains)) {
        return const StoryTalkVerdict.pass();
      }
      return StoryTalkVerdict.retry(
        said.contains(wrong)
            ? StoryTalkMiss.pronoun
            : StoryTalkMiss.fullSentence,
      );
    default:
      final sad = said.contains('not') || said.contains('no');
      if (said.contains('they') && !sad) {
        if (said.contains('happy')) return const StoryTalkVerdict.pass();
        if (said.contains('yes') && said.contains('are')) {
          return const StoryTalkVerdict.pass();
        }
      }
      return StoryTalkVerdict.retry(
        said.contains('happy') && !sad
            ? StoryTalkMiss.fullSentence
            : StoryTalkMiss.other,
      );
  }
}
