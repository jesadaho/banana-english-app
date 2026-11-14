import 'foundation_path.dart';
import 'lesson_briefings.dart';

class FoundationV5ResolvedContent {
  const FoundationV5ResolvedContent({
    this.lessonId,
    this.topicId,
    this.poolId,
    this.simulationId,
    this.scenarioId,
  });

  final String? lessonId;
  final String? topicId;
  final String? poolId;
  final String? simulationId;
  final String? scenarioId;

  bool get isPlayable =>
      lessonId != null ||
      topicId != null ||
      poolId != null ||
      simulationId != null ||
      scenarioId != null;
}

/// Maps Foundation V5 catalog titles onto shipped V2 lessons / games.
abstract final class FoundationV5Content {
  static final _v5NodeId = RegExp(r'^u\d{2}n\d{2}$');

  static bool isV5Node(FoundationPathNode node) => _v5NodeId.hasMatch(node.id);

  static FoundationV5ResolvedContent? resolve(FoundationPathNode node) {
    if (node.lessonId != null && node.lessonId!.isNotEmpty) {
      return FoundationV5ResolvedContent(lessonId: node.lessonId);
    }
    if (LessonBriefings.isPlayable(node.id)) {
      return FoundationV5ResolvedContent(lessonId: node.id);
    }
    if (node.topicId != null && node.topicId!.isNotEmpty) {
      return FoundationV5ResolvedContent(topicId: node.topicId);
    }
    if (node.poolId != null && node.poolId!.isNotEmpty) {
      return FoundationV5ResolvedContent(poolId: node.poolId);
    }
    if (node.simulationId != null && node.simulationId!.isNotEmpty) {
      return FoundationV5ResolvedContent(simulationId: node.simulationId);
    }
    if (node.scenarioId != null && node.scenarioId!.isNotEmpty) {
      return FoundationV5ResolvedContent(scenarioId: node.scenarioId);
    }
    if (!isV5Node(node)) return null;

    final title = _norm(node.titleEn);
    switch (node.type) {
      case FoundationNodeType.sayIt:
        final topic = _sayItTopics[title];
        return topic == null
            ? null
            : FoundationV5ResolvedContent(topicId: topic);
      case FoundationNodeType.emojiSpeak:
      case FoundationNodeType.numberChallenge:
      case FoundationNodeType.review:
        final pool = _emojiPools[title];
        return pool == null ? null : FoundationV5ResolvedContent(poolId: pool);
      case FoundationNodeType.mission:
        final sim = _missions[title];
        return sim == null
            ? null
            : FoundationV5ResolvedContent(simulationId: sim);
      case FoundationNodeType.newWords:
        return null;
      case FoundationNodeType.lesson:
      case FoundationNodeType.pronunciation:
      case FoundationNodeType.describeIt:
      case FoundationNodeType.infoTask:
        final lessonId = _lessons[title];
        if (lessonId == null || !LessonBriefings.isPlayable(lessonId)) {
          return null;
        }
        return FoundationV5ResolvedContent(lessonId: lessonId);
      case FoundationNodeType.interactiveScenario:
      case FoundationNodeType.listenUp:
      case FoundationNodeType.storyBites:
      case FoundationNodeType.explainIt:
      case FoundationNodeType.inOnAt:
      case FoundationNodeType.wordCards:
      case FoundationNodeType.listenDrill:
        return null;
    }
  }

  static String _norm(String raw) => raw
      .toLowerCase()
      .replaceAll('’', "'")
      .replaceAll('‘', "'")
      .replaceAll('...', '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static const _lessons = <String, String>{
    'greetings': 'greetings',
    'introductions': 'introductions',
    'yes / no / maybe': 'yes_no_maybe',
    'polite expressions': 'polite_expressions',
    'asking for help': 'asking_for_help',
    'say it again': 'fnd_v2_say_it_again',
    'i am / you are': 'meet_people',
    "i'm / you're": 'meet_people',
    'he / she / it / we / they': 'fnd_v2_we_they',
    'he / she / it': 'talk_about_groups',
    'we / they': 'fnd_v2_we_they',
    'family': 'ee_about_me_family',
    'how do you feel?': 'fnd_v2_how_do_you_feel',
    'color and size': 'fnd_v2_basic_colors',
    'basic colors': 'fnd_v2_basic_colors',
    'numbers 0–10': 'numbers',
    'numbers 0-10': 'numbers',
    'numbers 11–20 and age': 'fnd_v2_numbers_11_20',
    'numbers 11-20 and age': 'fnd_v2_numbers_11_20',
    'numbers 11–20': 'fnd_v2_numbers_11_20',
    'numbers 20–100': 'everyday_numbers',
    'numbers 20-100': 'everyday_numbers',
    'telling time': 'telling_time',
    'money and prices': 'money_prices',
    'money & prices': 'money_prices',
    'likes and dislikes': 'likes_dislikes',
    'likes & dislikes': 'likes_dislikes',
    'want, need, have': 'wants_needs',
    'wants / needs / have': 'wants_needs',
    'action verbs': 'fnd_v2_daily_actions',
    'daily actions': 'fnd_v2_daily_actions',
    "can / can't": 'can_cant',
    'my day': 'ee_about_me_daily_routine',
    'do / does questions': 'asking_questions',
    'asking questions': 'asking_questions',
    'in, on, under, next to': 'directions',
    'places & simple directions': 'fnd_v2_places_directions',
  };

  static const _sayItTopics = <String, String>{
    'first conversation': 'fnd_v2_first_conversation',
    'introduce yourself': 'fnd_v2_first_conversation',
    'be polite': 'fnd_v2_be_polite',
    'people & family': 'fnd_v2_people_family',
    'people and family': 'fnd_v2_people_family',
    'about me': 'fnd_v2_about_me',
    'three lines about me': 'fnd_v2_about_me',
    'three things about me': 'fnd_v2_about_me',
    'talk about yourself': 'fnd_v2_about_me',
  };

  static const _emojiPools = <String, String>{
    'people & things': 'fnd_v2_emoji_people_things',
    'people and things': 'fnd_v2_emoji_people_things',
    'one or many': 'fnd_v2_emoji_numbers_0_20',
    'food and things': 'fnd_v2_emoji_food_drinks',
    'actions': 'fnd_v2_emoji_daily_actions',
    'feelings': 'fnd_v2_emoji_feelings',
    'family words': 'fnd_v2_emoji_family',
  };

  static const _missions = <String, String>{
    'meet max': 'foundation_first_conversation',
    'first conversation': 'foundation_first_conversation',
    'i need help': 'foundation_survival_help',
    'meet my family': 'foundation_talk_about_family',
    'buy one thing': 'foundation_buy_something',
    'three things about me': 'foundation_three_things_about_me',
    'talk about yourself': 'foundation_three_things_about_me',
  };
}
