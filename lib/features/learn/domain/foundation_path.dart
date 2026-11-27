import '../../../domain/entities/entities.dart';
import 'foundation_v5_content.dart';

/// Node kinds served by GET /learn-path/foundation-v2.
enum FoundationNodeType {
  lesson,
  pronunciation,
  sayIt,
  emojiSpeak,
  newWords,
  numberChallenge,
  review,
  mission,
  describeIt,
  infoTask,
  interactiveScenario,
  listenUp,
  storyBites,
  explainIt,
  inOnAt,

  /// Optional chapter review (Word Cards game with the chapter's words).
  wordCards,

  /// Optional Listen Up (easy): hear the chapter's sentences, tap the words.
  listenDrill,
}

FoundationNodeType foundationNodeTypeFromApi(String raw) {
  switch (raw) {
    case 'say_it':
      return FoundationNodeType.sayIt;
    case 'emoji_speak':
      return FoundationNodeType.emojiSpeak;
    case 'new_words':
      return FoundationNodeType.newWords;
    case 'number_challenge':
      return FoundationNodeType.numberChallenge;
    case 'review':
      return FoundationNodeType.review;
    case 'mission':
    case 'conversation':
      return FoundationNodeType.mission;
    case 'describe_it':
      return FoundationNodeType.describeIt;
    case 'story_bites':
      return FoundationNodeType.storyBites;
    case 'listen_up':
      return FoundationNodeType.listenUp;
    case 'explain_it':
      return FoundationNodeType.explainIt;
    case 'in_on_at':
      return FoundationNodeType.inOnAt;
    case 'word_cards':
      return FoundationNodeType.wordCards;
    case 'listen_drill':
      return FoundationNodeType.listenDrill;
    case 'info_task':
      return FoundationNodeType.infoTask;
    case 'interactive_scenario':
      return FoundationNodeType.interactiveScenario;
    case 'pronunciation':
      return FoundationNodeType.pronunciation;
    case 'lesson':
    default:
      return FoundationNodeType.lesson;
  }
}

enum FoundationNodeStatus {
  completed,
  skipped,
  inProgress,
  notStarted,
  locked,
  comingSoon,
}

class FoundationPathNode {
  const FoundationPathNode({
    required this.id,
    required this.code,
    required this.titleEn,
    required this.titleTh,
    required this.type,
    required this.countsTowardProgress,
    required this.unlockAfterNodeIds,
    this.optional = false,
    this.comingSoon = false,
    this.estimatedMinutes,
    this.estimatedSeconds,
    this.poolId,
    this.topicId,
    this.lessonId,
    this.simulationId,
    this.scenarioId,
    this.reviewId,
    this.cutsceneUrl,
  });

  final String id;
  final String code;
  final String titleEn;
  final String titleTh;
  final FoundationNodeType type;
  final bool countsTowardProgress;
  final bool optional;
  final bool comingSoon;
  final int? estimatedMinutes;
  final int? estimatedSeconds;
  final List<String> unlockAfterNodeIds;
  final String? poolId;
  final String? topicId;
  final String? lessonId;
  final String? simulationId;
  final String? scenarioId;
  final String? reviewId;

  /// Bunny mp4 played before this conversation's intro. Null skips straight to intro.
  final String? cutsceneUrl;

  String titleFor({required bool english}) => english ? titleEn : titleTh;

  /// Map row label: no chapter codes. Missions use [LearnMissionPathCard] instead.
  String displayTitleFor({required bool english}) {
    final base = titleFor(english: english);
    if (!optional) return base;
    return '$base · ${english ? 'Optional' : 'เสริม'}';
  }

  /// Branded mini-game icon (Say It / Emoji Speak / See & Say).
  String? mapIconAsset() {
    switch (type) {
      case FoundationNodeType.sayIt:
        return 'assets/images/say_it_in_english/game_icon.webp';
      case FoundationNodeType.emojiSpeak:
      case FoundationNodeType.numberChallenge:
      case FoundationNodeType.review:
        return 'assets/images/emoji_speak/game_icon.webp';
      case FoundationNodeType.newWords:
        return 'assets/images/new_words/game_icon.webp';
      case FoundationNodeType.describeIt:
      case FoundationNodeType.infoTask:
        return 'assets/images/describe_it/game_icon.webp';
      case FoundationNodeType.interactiveScenario:
        if (id == 'a2_c08n10') {
          return 'assets/images/learn/foundation_map/icon_nina.webp';
        }
        if (id.startsWith('a2_')) return null;
        if (scenarioId == 'final_interview_minnie' || id == 'v7_u08n12') {
          return 'assets/images/learn/foundation_map/icon_minnie.webp';
        }
        return 'assets/images/learn/foundation_map/icon_final_interview_john.webp';
      case FoundationNodeType.inOnAt:
        return 'assets/images/in_on_at/game_icon.webp';
      case FoundationNodeType.wordCards:
        return 'assets/images/speak_card/game_icon.webp';
      case FoundationNodeType.listenDrill:
      case FoundationNodeType.listenUp:
      case FoundationNodeType.storyBites:
      case FoundationNodeType.explainIt:
      case FoundationNodeType.pronunciation:
      case FoundationNodeType.mission:
      case FoundationNodeType.lesson:
        return null;
    }
  }

  /// Leading emoji when there is no [mapIconAsset] (null = use lesson art).
  String? mapEmoji() {
    switch (type) {
      case FoundationNodeType.interactiveScenario:
        return id.startsWith('a2_') ? '🏆' : '🎓';
      case FoundationNodeType.mission:
        return '⭐';
      case FoundationNodeType.sayIt:
      case FoundationNodeType.emojiSpeak:
      case FoundationNodeType.newWords:
      case FoundationNodeType.numberChallenge:
      case FoundationNodeType.review:
      case FoundationNodeType.describeIt:
      case FoundationNodeType.infoTask:
        return '🎮';
      case FoundationNodeType.pronunciation:
        return '🗣️';
      case FoundationNodeType.listenUp:
      case FoundationNodeType.listenDrill:
        return '🎧';
      case FoundationNodeType.storyBites:
        return '🎬';
      case FoundationNodeType.explainIt:
        return '🧠';
      case FoundationNodeType.inOnAt:
        return '🔻';
      case FoundationNodeType.wordCards:
        return '🃏';
      case FoundationNodeType.lesson:
        return null;
    }
  }

  bool get isPlayable {
    if (comingSoon) return false;
    if (_hasContentRef) return true;
    return FoundationV5Content.resolve(this)?.isPlayable == true;
  }

  bool get _hasContentRef =>
      (simulationId != null && simulationId!.isNotEmpty) ||
      (scenarioId != null && scenarioId!.isNotEmpty) ||
      (topicId != null && topicId!.isNotEmpty) ||
      (poolId != null && poolId!.isNotEmpty) ||
      (lessonId != null && lessonId!.isNotEmpty);

  factory FoundationPathNode.fromJson(Map<String, dynamic> json) {
    final contentRef = json['contentRef'];
    String? ref(String key) {
      final top = json[key];
      if (top is String && top.isNotEmpty) return top;
      if (contentRef is Map) {
        final nested = contentRef[key];
        if (nested is String && nested.isNotEmpty) return nested;
      }
      return null;
    }

    return FoundationPathNode(
      id: json['id'] as String,
      code: json['code'] as String? ?? '',
      titleEn: json['titleEn'] as String? ?? '',
      titleTh: json['titleTh'] as String? ?? json['titleEn'] as String? ?? '',
      type: foundationNodeTypeFromApi(
        ((json['nodeType'] as String?)?.trim().isNotEmpty ?? false)
            ? json['nodeType'] as String
            : (json['type'] as String? ?? 'lesson'),
      ),
      countsTowardProgress: json['countsTowardProgress'] as bool? ?? true,
      optional: json['optional'] as bool? ?? false,
      comingSoon: json['comingSoon'] as bool? ?? false,
      estimatedMinutes: json['estimatedMinutes'] as int?,
      estimatedSeconds: json['estimatedSeconds'] as int?,
      unlockAfterNodeIds: (json['unlockAfterNodeIds'] as List<dynamic>? ??
              json['prerequisiteNodeIds'] as List<dynamic>? ??
              const [])
          .map((e) => e.toString())
          .toList(),
      poolId: ref('poolId'),
      topicId: ref('topicId'),
      lessonId: ref('lessonId'),
      simulationId: ref('simulationId'),
      scenarioId: ref('scenarioId'),
      reviewId: json['reviewId'] as String?,
      cutsceneUrl: ref('cutsceneUrl'),
    );
  }
}

class FoundationPathChapter {
  const FoundationPathChapter({
    required this.id,
    required this.number,
    required this.emoji,
    required this.titleEn,
    required this.titleTh,
    required this.items,
    this.kind = 'chapter',
    this.outcome,
    this.skipQuizEligible = false,
    this.skipQuizQuestionCount = 0,
  });

  final String id;
  final int number;
  final String emoji;
  final String titleEn;
  final String titleTh;
  final List<FoundationPathNode> items;

  /// `chapter` (default) or `finale` for Path Finale block.
  final String kind;

  /// Optional learner outcome blurb (Path Finale).
  final String? outcome;

  bool get isFinale => kind == 'finale';

  /// Previous chapter has enough Say It content for a skip quiz.
  final bool skipQuizEligible;

  /// Exact deal size the skip quiz will serve (when eligible).
  final int skipQuizQuestionCount;

  String titleFor({required bool english}) => english ? titleEn : titleTh;

  factory FoundationPathChapter.fromJson(Map<String, dynamic> json) {
    final items = (json['items'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(FoundationPathNode.fromJson)
        .toList();
    return FoundationPathChapter(
      id: json['id'] as String,
      number: json['number'] as int? ?? 0,
      emoji: json['emoji'] as String? ?? '',
      titleEn: json['titleEn'] as String? ?? '',
      titleTh: json['titleTh'] as String? ?? '',
      items: items,
      kind: json['kind'] as String? ?? 'chapter',
      outcome: json['outcome'] as String?,
      skipQuizEligible: json['skipQuizEligible'] as bool? ?? false,
      skipQuizQuestionCount: json['skipQuizQuestionCount'] as int? ?? 0,
    );
  }
}

class FoundationPathProgress {
  const FoundationPathProgress({
    required this.completedNodeIds,
    required this.currentNodeId,
    required this.completedCount,
    required this.totalCount,
    this.skippedNodeIds = const {},
    this.placementUnlockedNodeIds = const {},
    this.replayFreeNodeIds = const {},
    this.lastCompletedNodeId,
  });

  final Set<String> completedNodeIds;

  /// Server: node finished most recently (any device). Resume hint.
  final String? lastCompletedNodeId;
  final Set<String> skippedNodeIds;
  final Set<String> placementUnlockedNodeIds;

  /// Nodes finished today in the learner timezone — path replay is free.
  final Set<String> replayFreeNodeIds;
  final String? currentNodeId;
  final int completedCount;
  final int totalCount;

  /// Nodes that satisfy unlock / progress (completed ∪ skipped).
  Set<String> get doneNodeIds => {...completedNodeIds, ...skippedNodeIds};

  /// Unlock chain for placement entry (not marked completed).
  Set<String> get unlockNodeIds =>
      {...doneNodeIds, ...placementUnlockedNodeIds};

  double get fraction => totalCount == 0 ? 0 : completedCount / totalCount;

  FoundationPathProgress withPlacementUnlocked(Set<String> ids, String entry) =>
      FoundationPathProgress(
        completedNodeIds: completedNodeIds,
        skippedNodeIds: skippedNodeIds,
        placementUnlockedNodeIds: ids,
        replayFreeNodeIds: replayFreeNodeIds,
        lastCompletedNodeId: lastCompletedNodeId,
        currentNodeId: entry,
        completedCount: completedCount,
        totalCount: totalCount,
      );

  factory FoundationPathProgress.fromJson(Map<String, dynamic> json) {
    final ids = (json['completedNodeIds'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .toSet();
    final skipped = (json['skippedNodeIds'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .toSet();
    final placementUnlocked =
        (json['placementUnlockedNodeIds'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toSet();
    final replayFree = (json['replayFreeNodeIds'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .toSet();
    return FoundationPathProgress(
      completedNodeIds: ids,
      skippedNodeIds: skipped,
      placementUnlockedNodeIds: placementUnlocked,
      replayFreeNodeIds: replayFree,
      currentNodeId: json['currentNodeId'] as String?,
      lastCompletedNodeId: json['lastCompletedNodeId'] as String?,
      completedCount: json['completedCount'] as int? ?? 0,
      totalCount: json['totalCount'] as int? ?? 46,
    );
  }
}

/// Eight chapters per zone on the Foundation map.
class FoundationZone {
  const FoundationZone({
    required this.number,
    required this.chapters,
  });

  final int number;
  final List<FoundationPathChapter> chapters;

  int get firstChapterNumber => chapters
      .firstWhere((c) => !c.isFinale, orElse: () => chapters.first)
      .number;

  int get lastChapterNumber {
    for (var i = chapters.length - 1; i >= 0; i--) {
      if (!chapters[i].isFinale) return chapters[i].number;
    }
    return chapters.last.number;
  }

  String sectionTitle({required bool english}) =>
      english ? 'Section $number' : 'ส่วนที่ $number';

  String chaptersRangeLabel({required bool english}) {
    if (chapters.isEmpty) return '';
    if (firstChapterNumber == lastChapterNumber) {
      return english
          ? 'Chapter $firstChapterNumber'
          : 'บทที่ $firstChapterNumber';
    }
    return english
        ? 'Chapters $firstChapterNumber–$lastChapterNumber'
        : 'บทที่ $firstChapterNumber–$lastChapterNumber';
  }

  String rangeBlurb({required bool english}) {
    if (chapters.isEmpty) return '';
    final numbered = chapters.where((c) => !c.isFinale).toList();
    final first = (numbered.isNotEmpty ? numbered.first : chapters.first)
        .titleFor(english: english);
    final last = (numbered.isNotEmpty ? numbered.last : chapters.last)
        .titleFor(english: english);
    if (first == last) return first;
    return english ? 'From $first to $last' : 'จาก $first ถึง $last';
  }

  bool containsNode(String nodeId) {
    for (final chapter in chapters) {
      for (final node in chapter.items) {
        if (node.id == nodeId) return true;
      }
    }
    return false;
  }

  FoundationPathNode? get firstPlayableNode {
    for (final chapter in chapters) {
      for (final node in chapter.items) {
        if (node.isPlayable && node.countsTowardProgress) return node;
      }
    }
    return null;
  }

  /// Last playable conversation in the zone's final numbered chapter
  /// (Path Finale is not a zone boss for unlock purposes).
  FoundationPathNode? get bossNode {
    if (chapters.isEmpty) return null;
    FoundationPathChapter? numbered;
    for (var i = chapters.length - 1; i >= 0; i--) {
      if (!chapters[i].isFinale) {
        numbered = chapters[i];
        break;
      }
    }
    final items = (numbered ?? chapters.last).items;
    for (var i = items.length - 1; i >= 0; i--) {
      final node = items[i];
      if (node.type == FoundationNodeType.mission && node.isPlayable) {
        return node;
      }
    }
    for (var i = items.length - 1; i >= 0; i--) {
      final node = items[i];
      if (node.isPlayable && node.countsTowardProgress) return node;
    }
    return null;
  }
}

class FoundationPath {
  const FoundationPath({
    required this.pathId,
    required this.version,
    required this.chapters,
    required this.progress,
    this.pathFinale,
  });

  static const chaptersPerZone = 8;

  final String pathId;
  final int version;
  final List<FoundationPathChapter> chapters;
  final FoundationPathProgress progress;

  /// Path Finale — separate from numbered chapters (not counted in [chapterCount]).
  final FoundationPathChapter? pathFinale;

  /// Numbered chapters only (typically 16); finale is separate.
  int get chapterCount => chapters.length;

  List<FoundationPathNode> get flatNodes => [
        for (final c in chapters) ...c.items,
        if (pathFinale != null) ...pathFinale!.items,
      ];

  /// Debug preview: act as if the Level Test placed the learner at
  /// [entryNodeId] (mirrors the API's `placementUnlockPrefix`).
  FoundationPath withDebugPlacementEntry(String entryNodeId) {
    if (nodeById(entryNodeId) == null) return this;
    final prefix = <String>{};
    for (final n in flatNodes) {
      if (n.id == entryNodeId) break;
      if (n.isPlayable) prefix.add(n.id);
    }
    return FoundationPath(
      pathId: pathId,
      version: version,
      chapters: chapters,
      progress: progress.withPlacementUnlocked(prefix, entryNodeId),
      pathFinale: pathFinale,
    );
  }

  FoundationPathNode? nodeByContentId(String contentId) {
    for (final n in flatNodes) {
      if (n.id == contentId ||
          n.lessonId == contentId ||
          n.topicId == contentId ||
          n.poolId == contentId ||
          n.simulationId == contentId ||
          n.scenarioId == contentId) {
        return n;
      }
    }
    return null;
  }

  bool isContentCompleted(String contentId) {
    final node = nodeByContentId(contentId);
    return node != null && progress.doneNodeIds.contains(node.id);
  }

  /// True when this mini-game node was finished today (not merely skipped).
  /// Used to waive banana charge on same-day path replay in the UI.
  bool isMiniGameReplayFree(String contentId) {
    final node = nodeByContentId(contentId);
    return node != null && progress.replayFreeNodeIds.contains(node.id);
  }

  FoundationPathNode? nodeById(String id) {
    for (final n in flatNodes) {
      if (n.id == id) return n;
    }
    return null;
  }

  FoundationPathChapter? chapterForNode(String nodeId) {
    for (final c in chapters) {
      for (final n in c.items) {
        if (n.id == nodeId) return c;
      }
    }
    final finale = pathFinale;
    if (finale != null) {
      for (final n in finale.items) {
        if (n.id == nodeId) return finale;
      }
    }
    return null;
  }

  FoundationPathChapter? chapterById(String chapterId) {
    for (final c in chapters) {
      if (c.id == chapterId) return c;
    }
    return null;
  }

  List<FoundationZone> get zones {
    if (chapters.isEmpty) return const [];
    final result = <FoundationZone>[];
    for (var i = 0; i < chapters.length; i += chaptersPerZone) {
      final end = i + chaptersPerZone > chapters.length
          ? chapters.length
          : i + chaptersPerZone;
      result.add(
        FoundationZone(
          number: result.length + 1,
          chapters: chapters.sublist(i, end),
        ),
      );
    }
    // Path Finale sits after Chapter 16 on the last section map (not Chapter 17).
    final finale = pathFinale;
    if (finale != null && result.isNotEmpty) {
      final last = result.removeLast();
      result.add(
        FoundationZone(
          number: last.number,
          chapters: [...last.chapters, finale],
        ),
      );
    }
    return result;
  }

  FoundationZone? zoneForNode(String nodeId) {
    for (final zone in zones) {
      if (zone.containsNode(nodeId)) return zone;
    }
    return null;
  }

  /// Section to open when the map has no explicit selection.
  ///
  /// A leftover earlier [currentId] (A2 opens later sections without finishing
  /// Section 1) must not beat the furthest finished node.
  int? preferredResumeZoneNumber(String? currentId) {
    final currentZone =
        currentId == null ? null : zoneForNode(currentId)?.number;
    int? furthest;
    for (var i = flatNodes.length - 1; i >= 0; i--) {
      if (!progress.doneNodeIds.contains(flatNodes[i].id)) continue;
      furthest = zoneForNode(flatNodes[i].id)?.number;
      if (furthest != null) break;
    }
    if (currentZone != null && (furthest == null || currentZone >= furthest)) {
      return currentZone;
    }
    return furthest;
  }

  FoundationZone? zoneByNumber(int number) {
    for (final zone in zones) {
      if (zone.number == number) return zone;
    }
    return null;
  }

  /// Next zone unlocks after the previous zone's last-chapter boss, unless
  /// the API opens its first node with no prerequisite (A2 Section 2).
  /// A placement quiz will also unlock a zone later.
  bool isZoneUnlocked(
    FoundationZone zone, {
    bool forceUnlock = false,
    Set<int> quizUnlockedZoneNumbers = const {},
    Set<String>? completedNodeIds,
  }) {
    if (forceUnlock || zone.number <= 1) return true;
    if (quizUnlockedZoneNumbers.contains(zone.number)) return true;
    if (zone.firstPlayableNode?.unlockAfterNodeIds.isEmpty ?? false)
      return true;
    final boss = zoneByNumber(zone.number - 1)?.bossNode;
    if (boss == null) return true;
    // A Level Test entry past this zone (e.g. Seed++ → Ch9) passes its boss.
    if (progress.placementUnlockedNodeIds.contains(boss.id)) return true;
    return (completedNodeIds ?? progress.doneNodeIds).contains(boss.id);
  }

  bool isNodeUnlocked(
    FoundationPathNode node, {
    bool forceUnlock = false,
    Set<int> quizUnlockedZoneNumbers = const {},
  }) {
    if (forceUnlock) return true;
    return _unlockedWith(
      node,
      progress.unlockNodeIds,
      quizUnlockedZoneNumbers: quizUnlockedZoneNumbers,
    );
  }

  FoundationNodeStatus nodeStatus(
    FoundationPathNode node, {
    LessonProgress? lessonProgress,
    bool forceUnlock = false,
  }) {
    if (progress.completedNodeIds.contains(node.id)) {
      return FoundationNodeStatus.completed;
    }
    // Level Test placement passes the stages before the entry point; show
    // them like quiz-skipped stages (they stay playable).
    if (progress.skippedNodeIds.contains(node.id) ||
        progress.placementUnlockedNodeIds.contains(node.id)) {
      return FoundationNodeStatus.skipped;
    }
    if (!node.isPlayable) return FoundationNodeStatus.comingSoon;
    if (!isNodeUnlocked(node, forceUnlock: forceUnlock)) {
      return FoundationNodeStatus.locked;
    }
    if (progress.currentNodeId == node.id) {
      return FoundationNodeStatus.inProgress;
    }
    if (node.type == FoundationNodeType.lesson ||
        node.type == FoundationNodeType.pronunciation) {
      final status = lessonProgress?.itemFor(node.id)?.status;
      if (status == LessonProgressStatus.inProgress) {
        return FoundationNodeStatus.inProgress;
      }
    }
    return FoundationNodeStatus.notStarted;
  }

  static String routeForNode(FoundationPathNode node) {
    final resolved = FoundationV5Content.resolve(node);
    switch (node.type) {
      case FoundationNodeType.emojiSpeak:
        final pool = resolved?.poolId ?? node.poolId ?? node.id;
        return '/learn/emoji-speak/$pool/intro';
      case FoundationNodeType.newWords:
        final pool = resolved?.poolId ?? node.poolId ?? node.id;
        return '/learn/new-words/$pool/intro';
      case FoundationNodeType.sayIt:
        final topic = resolved?.topicId ?? node.topicId ?? node.id;
        return '/games/say-it-in-english/$topic/intro?from=foundation';
      case FoundationNodeType.mission:
        final sim = resolved?.simulationId ?? node.simulationId ?? node.id;
        return '/mission/$sim';
      case FoundationNodeType.describeIt:
        final pool = node.poolId ?? node.id;
        return '/games/describe-it/$pool/intro?from=foundation';
      case FoundationNodeType.infoTask:
        final pool = node.poolId ?? node.id;
        return '/learn/info-task/$pool';
      case FoundationNodeType.listenUp:
        return '/learn/listen-up/${node.poolId ?? node.id}/intro';
      case FoundationNodeType.storyBites:
        return '/learn/story-bites/${node.poolId ?? node.id}';
      case FoundationNodeType.wordCards:
        return '/learn/word-cards/${node.poolId ?? node.id}';
      case FoundationNodeType.listenDrill:
        return '/learn/listen-drill/${node.poolId ?? node.id}/intro';
      case FoundationNodeType.inOnAt:
      case FoundationNodeType.numberChallenge:
      case FoundationNodeType.review:
      case FoundationNodeType.explainIt:
        // Coming soon until dedicated screens ship.
        return '/train';
      case FoundationNodeType.pronunciation:
        final pronunciationId = resolved?.lessonId ?? node.id;
        // Keep foundation continue-path (not Games → Pronunciation catalog).
        return '/learn/lesson/$pronunciationId?from=foundation';
      case FoundationNodeType.lesson:
        return '/learn/lesson/${resolved?.lessonId ?? node.id}';
      case FoundationNodeType.interactiveScenario:
        final scenario = resolved?.scenarioId ?? node.scenarioId ?? node.id;
        return '/learn/scenario/$scenario';
    }
  }

  FoundationPathNode? nextPathItemAfter(String itemId) {
    final flat = flatNodes;
    final current = nodeByContentId(itemId);
    if (current == null) return null;
    final index = flat.indexWhere((n) => n.id == current.id);
    if (index < 0) return null;
    // Optimistically treat this node as done so result CTAs unlock the next row
    // before the path provider refetches.
    final completed = {
      ...progress.doneNodeIds,
      itemId,
      current.id,
    };
    for (var i = index + 1; i < flat.length; i++) {
      final n = flat[i];
      if (!n.isPlayable) continue;
      if (completed.contains(n.id)) continue;
      if (!_unlockedWith(n, completed)) continue;
      return n;
    }
    return null;
  }

  bool _unlockedWith(
    FoundationPathNode node,
    Set<String> completed, {
    Set<int> quizUnlockedZoneNumbers = const {},
  }) {
    if (node.comingSoon) return false;
    if (_unlockedByZoneSkip(
      node,
      completed,
      quizUnlockedZoneNumbers: quizUnlockedZoneNumbers,
    )) {
      return true;
    }
    final byId = {for (final n in flatNodes) n.id: n};
    return node.unlockAfterNodeIds.every(
      (id) => _prereqSatisfied(id, completed, byId),
    );
  }

  bool _unlockedByZoneSkip(
    FoundationPathNode node,
    Set<String> completed, {
    Set<int> quizUnlockedZoneNumbers = const {},
  }) {
    final zone = zoneForNode(node.id);
    if (zone == null ||
        !isZoneUnlocked(
          zone,
          quizUnlockedZoneNumbers: quizUnlockedZoneNumbers,
          completedNodeIds: completed,
        )) {
      return false;
    }
    return zone.firstPlayableNode?.id == node.id;
  }

  bool _prereqSatisfied(
    String id,
    Set<String> completed,
    Map<String, FoundationPathNode> byId,
  ) {
    if (completed.contains(id)) return true;
    final prereq = byId[id];
    if (prereq == null) return false;
    if (!prereq.countsTowardProgress) return true;
    if (!prereq.isPlayable) {
      return prereq.unlockAfterNodeIds.every(
        (pid) => _prereqSatisfied(pid, completed, byId),
      );
    }
    return false;
  }

  /// Next stage to resume: first unlocked incomplete node *after* the furthest
  /// finished one. Walking from chapter 1 would yank Section 2 learners back
  /// to a leftover Section 1 node (new mechanic, skipped row, stale id).
  String? nextPlayableCoreNodeId({bool forceUnlock = false}) {
    final done = {
      ...progress.doneNodeIds,
      ...recentlyCompletedLearnPathNodeIds,
    };
    final unlocked = {...progress.unlockNodeIds, ...done};
    final core = [
      for (final n in flatNodes)
        if (n.countsTowardProgress) n,
    ];
    var lastDoneIndex = -1;
    for (var i = 0; i < core.length; i++) {
      if (done.contains(core[i].id)) lastDoneIndex = i;
    }

    String? firstUnlockedFrom(int start) {
      for (var i = start; i < core.length; i++) {
        final n = core[i];
        if (!n.isPlayable) continue;
        if (done.contains(n.id)) continue;
        if (progress.placementUnlockedNodeIds.contains(n.id)) continue;
        if (forceUnlock) return n.id;
        if (!_unlockedWith(n, unlocked)) continue;
        return n.id;
      }
      return null;
    }

    // Just finished a node this session → the next one after it, not the
    // furthest done node (a Final Interview played earlier must not win).
    // This session → server (any device) → saved on this device.
    final recentId = lastCompletedLearnPathNodeId ??
        progress.lastCompletedNodeId ??
        restoredLastCompletedLearnPathNodeId;
    if (recentId != null) {
      final recentIndex = core.indexWhere((n) => n.id == recentId);
      if (recentIndex >= 0) {
        final next = firstUnlockedFrom(recentIndex + 1);
        if (next != null) return next;
      }
    }

    final forward = firstUnlockedFrom(lastDoneIndex + 1);
    if (forward != null) return forward;
    // Stay on the latest finished node. Do not skip ahead to a later
    // open-section leftover, and do not rewind to chapter 1.
    if (lastDoneIndex >= 0) return core[lastDoneIndex].id;
    return firstUnlockedFrom(0) ?? progress.currentNodeId;
  }

  factory FoundationPath.fromJson(Map<String, dynamic> json) {
    final chapters = (json['chapters'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(FoundationPathChapter.fromJson)
        .toList();
    final progressRaw = json['progress'];
    final progress = progressRaw is Map<String, dynamic>
        ? FoundationPathProgress.fromJson(progressRaw)
        : const FoundationPathProgress(
            completedNodeIds: {},
            skippedNodeIds: {},
            currentNodeId: null,
            completedCount: 0,
            totalCount: 46,
          );
    final finaleRaw = json['pathFinale'];
    final pathFinale = finaleRaw is Map<String, dynamic>
        ? FoundationPathChapter.fromJson(finaleRaw)
        : null;

    return FoundationPath(
      pathId: json['pathId'] as String? ?? 'foundation_v2',
      version: json['version'] as int? ?? 4,
      chapters: chapters,
      progress: progress,
      pathFinale: pathFinale,
    );
  }
}

/// Session-wide active foundation path (set when Basics loads foundation-v2).
FoundationPath? activeFoundationPath;

/// Other loaded Learn courses (e.g. Adventure A2), keyed by [FoundationPath.pathId].
final Map<String, FoundationPath> _activeCoursePaths = {};

void setActiveFoundationPath(FoundationPath? path) {
  activeFoundationPath = path;
}

/// True when [contentId] is on the loaded Foundation (A1) path.
/// A1 lessons stay on Teacher B even if Settings teaching language is English.
bool isFoundationPathContentId(String contentId) =>
    activeFoundationPath?.nodeByContentId(contentId) != null;

void setActiveCoursePath(FoundationPath path) {
  _activeCoursePaths[path.pathId] = path;
}

void clearActiveCoursePaths() {
  _activeCoursePaths.clear();
  _pinnedLearnPathZones.clear();
  _pinnedLearnPathNodes.clear();
  recentlyCompletedLearnPathNodeIds.clear();
  lastCompletedLearnPathNodeId = null;
  restoredLastCompletedLearnPathNodeId = null;
}

/// SharedPreferences key for [lastCompletedLearnPathNodeId].
const lastCompletedLearnPathNodeKey = 'learn_path_last_completed_node_id';

/// Saves [lastCompletedLearnPathNodeId] so resume survives an app restart.
/// Wired once in `main()`; null in tests.
void Function(String? nodeId)? persistLastCompletedLearnPathNode;

/// Launch: restore the node saved by [persistLastCompletedLearnPathNode].
/// Used only when the server sends no `lastCompletedNodeId`.
void restoreLastCompletedLearnPathNode(String? nodeId) {
  if (nodeId == null || nodeId.isEmpty) return;
  restoredLastCompletedLearnPathNodeId = nodeId;
}

/// Saved on this device at the last launch (fallback for the server hint).
String? restoredLastCompletedLearnPathNodeId;

/// Sign-out / account switch: forget the previous learner's resume point.
void resetLastCompletedLearnPathNode() {
  lastCompletedLearnPathNodeId = null;
  restoredLastCompletedLearnPathNodeId = null;
  persistLastCompletedLearnPathNode?.call(null);
}

/// Nodes finished this session but not yet in the cached path payload.
final Set<String> recentlyCompletedLearnPathNodeIds = {};

/// The node the learner finished most recently this session. Resume
/// continues right after it, even when a later node (e.g. a Final Interview
/// played out of order) is already done.
String? lastCompletedLearnPathNodeId;

void markLearnPathNodeCompleted(String contentId) {
  final path = activeLearnPathFor(contentId);
  final node = path?.nodeByContentId(contentId);
  if (node == null) return;
  recentlyCompletedLearnPathNodeIds.add(node.id);
  lastCompletedLearnPathNodeId = node.id;
  persistLastCompletedLearnPathNode?.call(node.id);
}

/// Course map id (`foundation` / `adventure_a2`) for a loaded path.
String learnMapCourseIdForPath(FoundationPath path) =>
    path.pathId == 'adventure_a2' ? 'adventure_a2' : 'foundation';

final Map<String, int> _pinnedLearnPathZones = {};
final Map<String, String> _pinnedLearnPathNodes = {};

/// Keep this section on the map after result → next intro → Back.
void pinLearnPathZone({required String courseId, required int zoneNumber}) {
  _pinnedLearnPathZones[courseId] = zoneNumber;
}

void pinLearnPathZoneForContent(String contentId) {
  final path = activeLearnPathFor(contentId);
  if (path == null) return;
  final node = path.nodeByContentId(contentId);
  if (node == null) return;
  final zone = path.zoneForNode(node.id);
  if (zone == null) return;
  final courseId = learnMapCourseIdForPath(path);
  pinLearnPathZone(courseId: courseId, zoneNumber: zone.number);
  _pinnedLearnPathNodes[courseId] = node.id;
}

int? takePinnedLearnPathZone(String courseId) =>
    _pinnedLearnPathZones.remove(courseId);

String? takePinnedLearnPathNode(String courseId) =>
    _pinnedLearnPathNodes.remove(courseId);

/// The loaded course that owns [contentId]; falls back to the Foundation path
/// so callers that only check Foundation membership keep working.
FoundationPath? activeLearnPathFor(String contentId) {
  final foundation = activeFoundationPath;
  if (foundation?.nodeByContentId(contentId) != null) return foundation;
  for (final path in _activeCoursePaths.values) {
    if (path.nodeByContentId(contentId) != null) return path;
  }
  return foundation;
}

/// Analytics `chapter_id` bucket for a path node (`basics` / `adventure_a2`).
String learnCourseAnalyticsId(String nodeId) =>
    nodeId.startsWith('a2_') ? 'adventure_a2' : 'basics';
