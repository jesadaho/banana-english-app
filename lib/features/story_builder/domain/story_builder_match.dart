import '../../speak_challenge/domain/speak_challenge_match.dart';

export '../../speak_challenge/domain/speak_challenge_match.dart';

typedef StoryBuilderAnswerTier = SpeakChallengeAnswerTier;

extension StoryBuilderAnswerTierX on StoryBuilderAnswerTier {
  static StoryBuilderAnswerTier fromApi(String? apiTier) =>
      speakChallengeTierFromApi(apiTier);
}

/// Grade whether the learner's line relates to the emoji scene (past tense).
StoryBuilderAnswerTier evaluateStoryBuilderAnswer(
  String transcript,
  String emojiSet,
  String targetEn, {
  bool freeStory = false,
}) {
  if (!freeStory) {
    final tier = evaluateSpeakChallengeAnswer(
      transcript,
      targetEn,
      promptEn: emojiSet.contains('→')
          ? 'Picture sequence: $emojiSet. Tell the story.'
          : 'Emojis: $emojiSet. Tell what happened.',
      promptTh:
          'Past tense story that fits the pictures. Accept valid alternatives that relate to the sequence.',
      requirePastTense: true,
    );
    if (tier.passes) return tier;
  }

  final spoken = _normalize(transcript);
  if (spoken.isEmpty) return StoryBuilderAnswerTier.retry;
  if (!_hasPastTense(spoken)) return StoryBuilderAnswerTier.retry;

  final themes = _themesForEmojiSet(emojiSet);
  if (themes.isEmpty) return StoryBuilderAnswerTier.retry;

  var matched = 0;
  for (final theme in themes) {
    if (_spokenMentionsTheme(spoken, theme)) matched++;
  }

  final required = themes.length <= 2 ? 1 : (themes.length / 2).ceil();
  if (matched >= required) {
    return StoryBuilderAnswerTier.alsoCorrect;
  }

  return StoryBuilderAnswerTier.retry;
}

String _normalize(String raw) {
  return raw
      .toLowerCase()
      .replaceAll(RegExp(r'[^\w\s]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

bool _hasPastTense(String spoken) {
  if (RegExp(r'\b\w+ed\b').hasMatch(spoken)) return true;
  return RegExp(
    r'\b(went|had|got|ate|took|came|celebrated|was|were|bought|visited|'
    r'stayed|played|saw|did|made|enjoyed|flew|gave)\b',
  ).hasMatch(spoken);
}

List<String> _themesForEmojiSet(String emojiSet) {
  const map = {
    '🎂': 'cake',
    '🎈': 'party',
    '🎁': 'gift',
    '😊': 'happy',
    '🍰': 'cake',
    '👨‍👩‍👧': 'family',
    '👥': 'friends',
    '🍕': 'pizza',
    '👦': 'friend',
    '🎉': 'celebrate',
    '📸': 'photo',
    '🎒': 'bag',
    '🏫': 'school',
    '📱': 'phone',
    '🚌': 'bus',
    '🥤': 'drink',
    '👕': 'shirt',
    '💦': 'wet',
    '🔍': 'look',
    '🏙️': 'place',
    '🍳': 'cook',
    '🔥': 'burn',
    '🐱': 'cat',
    '🍽️': 'table',
    '🚪': 'door',
    '🌧️': 'rain',
    '👟': 'shoes',
    '🍌': 'banana',
    '⏰': 'late',
    '😴': 'woke',
    '🏃': 'ran',
    '🚶': 'walked',
    '📝': 'homework',
    '💥': 'fell',
    '🚗': 'car',
    '🏖️': 'beach',
    '🏊': 'swim',
    '🍜': 'lunch',
    '☕': 'coffee',
    '🗣️': 'talk',
    '❤️': 'happy',
    '😲': 'surprise',
    '🎫': 'concert',
    '🎤': 'concert',
    '🎶': 'music',
    '🤩': 'amazing',
    '⚽': 'football',
    '🏆': 'win',
    '✈️': 'vacation',
    '🏨': 'hotel',
    '🗺️': 'place',
    '🏞️': 'trip',
    '🏠': 'home',
    '🍿': 'movie',
    '😂': 'laugh',
    '😄': 'fun',
  };

  final themes = <String>{};
  for (final entry in map.entries) {
    if (emojiSet.contains(entry.key)) themes.add(entry.value);
  }
  return themes.toList(growable: false);
}

bool _spokenMentionsTheme(String spoken, String theme) {
  switch (theme) {
    case 'birthday':
      return spoken.contains('birthday');
    case 'party':
      return spoken.contains('party');
    case 'gift':
      return spoken.contains('gift') || spoken.contains('present');
    case 'happy':
      return spoken.contains('happy') || spoken.contains('glad');
    case 'cake':
      return spoken.contains('cake');
    case 'family':
      return spoken.contains('family') ||
          spoken.contains('mom') ||
          spoken.contains('dad') ||
          spoken.contains('parent');
    case 'friends':
      return spoken.contains('friend');
    case 'pizza':
      return spoken.contains('pizza');
    case 'friend':
      return spoken.contains('friend');
    case 'celebrate':
      return spoken.contains('celebrat') || spoken.contains('party');
    case 'photo':
      return spoken.contains('photo') || spoken.contains('picture');
    case 'bag':
      return spoken.contains('bag');
    case 'school':
      return spoken.contains('school');
    case 'phone':
      return spoken.contains('phone');
    case 'bus':
      return spoken.contains('bus');
    case 'drink':
      return spoken.contains('drink') || spoken.contains('spill');
    case 'shirt':
      return spoken.contains('shirt');
    case 'wet':
      return spoken.contains('wet') || spoken.contains('spill');
    case 'look':
      return spoken.contains('look') || spoken.contains('found');
    case 'place':
      return spoken.contains('place') || spoken.contains('wrong');
    case 'cook':
      return spoken.contains('cook');
    case 'burn':
      return spoken.contains('burn');
    case 'cat':
      return spoken.contains('cat');
    case 'table':
      return spoken.contains('table');
    case 'door':
      return spoken.contains('door');
    case 'rain':
      return spoken.contains('rain');
    case 'shoes':
      return spoken.contains('shoe');
    case 'banana':
      return spoken.contains('banana') || spoken.contains('slip');
    case 'late':
      return spoken.contains('late');
    case 'woke':
      return spoken.contains('woke') || spoken.contains('wake');
    case 'ran':
      return spoken.contains('ran') || spoken.contains('run');
    case 'walked':
      return spoken.contains('walk');
    case 'homework':
      return spoken.contains('homework');
    case 'fell':
      return spoken.contains('fell') ||
          spoken.contains('drop') ||
          spoken.contains('laugh');
    case 'car':
      return spoken.contains('car') || spoken.contains('drove');
    case 'beach':
      return spoken.contains('beach');
    case 'swim':
      return spoken.contains('swim');
    case 'lunch':
      return spoken.contains('lunch') ||
          spoken.contains('ate') ||
          spoken.contains('food');
    case 'coffee':
      return spoken.contains('coffee');
    case 'talk':
      return spoken.contains('talk') || spoken.contains('spoke');
    case 'surprise':
      return spoken.contains('surpris');
    case 'concert':
      return spoken.contains('concert') || spoken.contains('sang');
    case 'music':
      return spoken.contains('music') || spoken.contains('song');
    case 'amazing':
      return spoken.contains('amaz') || spoken.contains('great');
    case 'football':
      return spoken.contains('football') || spoken.contains('soccer');
    case 'win':
      return spoken.contains('won') || spoken.contains('win');
    case 'vacation':
      return spoken.contains('vacation') ||
          spoken.contains('travel') ||
          spoken.contains('flew');
    case 'hotel':
      return spoken.contains('hotel') || spoken.contains('stayed');
    case 'trip':
      return spoken.contains('trip') || spoken.contains('park');
    case 'home':
      return spoken.contains('home') || spoken.contains('house');
    case 'movie':
      return spoken.contains('movie') || spoken.contains('watch');
    case 'laugh':
      return spoken.contains('laugh');
    case 'fun':
      return spoken.contains('fun') || spoken.contains('happy');
    default:
      return spoken.contains(theme);
  }
}
