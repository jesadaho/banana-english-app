enum ChatSpeaker { user, ai }

enum SessionType { intro, legacy, simulation, training, interactiveScenario }

enum TtsMode {
  server,
  client,

  /// Google Cloud Text-to-Speech Gemini TTS (client-direct pipelined unary).
  cloud,

  /// Google Cloud Text-to-Speech Gemini TTS via gRPC StreamingSynthesize.
  cloudGrpc,

  /// Cloud TTS WaveNet voice. Debug listen-test only. English, no style prompt.
  waveNet,

  /// Device TTS — one voice for the whole utterance (Android default).
  device,

  /// Device TTS — tokenize and switch th/en voices per segment (iOS-style).
  deviceAuto,
}

class Topic {
  const Topic({
    required this.id,
    required this.titleTh,
    required this.titleEn,
    required this.icon,
  });

  final String id;
  final String titleTh;
  final String titleEn;
  final String icon;
}

class ConversationSession {
  const ConversationSession({
    required this.id,
    required this.sessionType,
    this.topicId,
    this.simulationId,
    required this.startedAt,
    this.durationLimit,
    this.currentTurn = 0,
    this.maxTurns = 0,
    this.progressTurn,
    this.progressMax,
    this.checkpointStates = const {},
    this.isComplete = false,
  });

  final String id;
  final SessionType sessionType;
  final String? topicId;
  final String? simulationId;
  final DateTime startedAt;
  final Duration? durationLimit;
  final int currentTurn;
  final int maxTurns;

  /// Core Flow progress step when the lesson sets [progressMax].
  final int? progressTurn;

  /// Designed Core Flow beat count (progress bar denominator).
  final int? progressMax;
  final Map<String, bool> checkpointStates;
  final bool isComplete;

  bool get isSimulation => sessionType == SessionType.simulation;
}

class TurnFeedback {
  const TurnFeedback({
    required this.status,
    required this.headlineTh,
    this.detailTh,
    this.suggestionEn,
    this.suggestionReasonTh,
  });

  final TurnFeedbackStatus status;
  final String headlineTh;
  final String? detailTh;
  final String? suggestionEn;
  final String? suggestionReasonTh;

  bool get hasSuggestion =>
      suggestionEn != null && suggestionEn!.trim().isNotEmpty;

  bool get needsImprovement => status == TurnFeedbackStatus.needsImprovement;
}

enum TurnFeedbackStatus { great, good, needsImprovement }

class ChatTurn {
  const ChatTurn({
    required this.speaker,
    required this.textEn,
    this.ttsText,
    this.ttsInstruction,
    this.textTh,
    this.audioUrl,
    this.praiseAudioUrl,
    this.originalTextEn,
    this.feedback,
    this.suggestionDebug,
    this.aiDebug,
    this.scene,
    this.hideNpcTranscript = false,
  });

  final ChatSpeaker speaker;
  final String textEn;

  /// Speech-only copy from the API. Display stays [textEn].
  final String? ttsText;

  /// Non-spoken Cloud/Gemini style instruction. Never concatenate into speech.
  final String? ttsInstruction;

  final String? textTh;
  final String? audioUrl;

  /// Short praise clip played before [audioUrl].
  final String? praiseAudioUrl;

  /// Raw spoken / STT text before Thai Mix. Prefer this for history display.
  final String? originalTextEn;
  final TurnFeedback? feedback;

  /// Free Talk suggestion gate debug (API only; shown when Chat debug logs on).
  final FreeTalkSuggestionDebug? suggestionDebug;

  /// Gemini / handler timing (API only; shown when Chat debug logs on).
  final AiDebug? aiDebug;

  /// Multi-speaker Scene dialogue (Watch & Listen).
  final LessonScene? scene;

  /// Placement A2+: keep the NPC line layout but mask the words.
  final bool hideNpcTranscript;

  /// Copy sent to TTS. Chat bubbles keep [textEn].
  String get speechText {
    final spoken = ttsText?.trim();
    if (spoken != null && spoken.isNotEmpty) return spoken;
    return textEn;
  }

  /// True when the API already prepared spoken copy — skip FE digit expansion.
  bool get hasBackendTtsCopy {
    final spoken = ttsText?.trim();
    return spoken != null && spoken.isNotEmpty;
  }

  /// Text to show in Mission History (original when available).
  String get displayTextEn {
    if (hideNpcTranscript) return '';
    final original = originalTextEn?.trim();
    if (original != null && original.isNotEmpty) return original;
    return textEn;
  }

  /// True when Thai Mix (or similar) changed the learner utterance.
  bool get wasCorrected {
    final original = originalTextEn?.trim();
    if (original == null || original.isEmpty) return false;
    return original != textEn.trim();
  }
}

class FreeTalkSuggestionChannelDebug {
  const FreeTalkSuggestionChannelDebug({
    required this.damage,
    required this.eligible,
    required this.chance,
    required this.roll,
    required this.rollPassed,
    required this.passed,
    required this.used,
    required this.max,
    required this.skipReason,
  });

  final String damage;
  final bool eligible;
  final double? chance;
  final double? roll;
  final bool rollPassed;
  final bool passed;
  final int used;
  final int max;
  final String? skipReason;

  String get summary {
    final chancePct = chance == null ? '-' : '${(chance! * 100).round()}%';
    final rollStr = roll == null ? '-' : roll!.toStringAsFixed(2);
    final skip = skipReason == null ? '' : ' ($skipReason)';
    return '$damage chance=$chancePct roll=$rollStr '
        '${passed ? 'HIT' : 'miss'} budget=$used/$max$skip';
  }
}

class FreeTalkSuggestionDebug {
  const FreeTalkSuggestionDebug({
    required this.languageLevel,
    required this.grammarDamage,
    required this.naturalnessDamage,
    required this.issueNote,
    required this.hasSoftRecast,
    required this.grammar,
    required this.naturalness,
    required this.applied,
    required this.appliedKind,
  });

  final String languageLevel;
  final String grammarDamage;
  final String naturalnessDamage;
  final String issueNote;
  final bool hasSoftRecast;
  final FreeTalkSuggestionChannelDebug grammar;
  final FreeTalkSuggestionChannelDebug naturalness;
  final bool applied;
  final String? appliedKind;

  String get displayText {
    final buf = StringBuffer()
      ..writeln(
        'FT suggest [${languageLevel}] '
        '${applied ? 'APPLIED:${appliedKind ?? '?'}' : 'no teach'} '
        'softRecast=${hasSoftRecast ? 'yes' : 'no'}',
      )
      ..writeln('G: ${grammar.summary}')
      ..write('N: ${naturalness.summary}');
    final note = issueNote.trim();
    if (note.isNotEmpty) {
      buf.write('\nnote: $note');
    }
    return buf.toString();
  }
}

class AiDebug {
  const AiDebug({
    required this.source,
    required this.geminiMs,
    required this.geminiAttempts,
    this.model,
    this.thoughtTokens,
    this.handlerMs,
  });

  final String source;
  final int geminiMs;
  final int geminiAttempts;
  final String? model;
  final int? thoughtTokens;
  final int? handlerMs;

  String get displayText {
    final buf = StringBuffer()
      ..writeln('AI [$source] llm=${geminiMs}ms attempts=$geminiAttempts');
    if (handlerMs != null) {
      buf.writeln('handler=${handlerMs}ms');
    }
    final modelId = model?.trim();
    if (modelId != null && modelId.isNotEmpty) {
      buf.write('model=$modelId');
    }
    if (thoughtTokens != null && thoughtTokens! > 0) {
      if (buf.isNotEmpty && !buf.toString().endsWith('\n')) buf.write(' ');
      buf.write('think=$thoughtTokens');
    }
    return buf.toString().trim();
  }
}

class VocabDrillWord {
  const VocabDrillWord({
    required this.word,
    required this.pronunciation,
    required this.meaningTh,
    this.expectedSentences = const [],
  });

  final String word;

  /// Thai phonetic reading, e.g. "ลา-เท"
  final String pronunciation;

  final String meaningTh;

  /// Optional authored STT / grade variants (plus auto frames for single words).
  final List<String> expectedSentences;
}

class SimulationGoalHint {
  const SimulationGoalHint({
    required this.intentTh,
    required this.starterEn,
    required this.modelEn,
    this.cueTh,
  });

  final String intentTh;
  final String starterEn;
  final String modelEn;

  /// Shown above the mic as soon as this becomes the next open goal.
  final String? cueTh;

  factory SimulationGoalHint.fromJson(Map<String, dynamic> json) {
    return SimulationGoalHint(
      intentTh: json['intentTh'] as String? ?? '',
      starterEn: json['starterEn'] as String? ?? '',
      modelEn: json['modelEn'] as String? ?? '',
      cueTh: (json['cueTh'] as String?)?.trim().isNotEmpty == true
          ? (json['cueTh'] as String).trim()
          : null,
    );
  }
}

class SimulationConfig {
  const SimulationConfig({
    required this.simulationId,
    required this.title,
    required this.missionNumber,
    required this.missionTitleTh,
    required this.scenarioTh,
    required this.goalsTh,
    this.goalsEn = const [],
    this.introGoalsTh = const [],
    this.introGoalsEn = const [],
    this.introGoalIndexes = const [],
    this.goalHints = const [],
    this.goalExamples = const [],
    required this.difficulty,
    required this.estimatedMinutes,
    required this.bananaCost,
    required this.systemInstruction,
    required this.successCriteria,
    required this.maxTurns,
    this.vocabDrill = const [],
  });

  final String simulationId;
  final String title;
  final int missionNumber;
  final String missionTitleTh;
  final String scenarioTh;
  final List<String> goalsTh;
  final List<String> goalsEn;

  /// Short learner-facing goals for the intro; empty means use [goalsTh].
  final List<String> introGoalsTh;
  final List<String> introGoalsEn;

  /// Index into [successCriteria] behind each intro goal (for ticking short labels).
  final List<int> introGoalIndexes;
  final List<SimulationGoalHint?> goalHints;

  /// Expected learner line for each goal, same order as [successCriteria].
  final List<String> goalExamples;
  final String difficulty;
  final int estimatedMinutes;
  final int bananaCost;
  final String systemInstruction;
  final List<String> successCriteria;
  final int maxTurns;
  final List<VocabDrillWord> vocabDrill;
}

class SeriesMissionProgress {
  const SeriesMissionProgress({
    required this.simulationId,
    required this.order,
    required this.isCompleted,
  });

  final String simulationId;
  final int order;
  final bool isCompleted;
}

class Series {
  const Series({
    required this.seriesId,
    required this.titleEn,
    required this.titleTh,
    required this.subtitleTh,
    required this.order,
    required this.coverImage,
    required this.isUnlocked,
    required this.isCompleted,
    required this.completedMissions,
    required this.totalMissions,
    required this.currentSimulationId,
    required this.missions,
  });

  final String seriesId;
  final String titleEn;
  final String titleTh;
  final String subtitleTh;
  final int order;
  final String coverImage;
  final bool isUnlocked;
  final bool isCompleted;
  final int completedMissions;
  final int totalMissions;
  final String? currentSimulationId;
  final List<SeriesMissionProgress> missions;
}

class FeedbackHints {
  const FeedbackHints({
    this.grammarTip,
    this.mispronouncedWords = const [],
  });

  final String? grammarTip;
  final List<String> mispronouncedWords;
}

enum TurnVisualLayout { besideTeacher, focusImage }

TurnVisualLayout? turnVisualLayoutFromApi(String? raw) {
  switch (raw) {
    case 'beside_teacher':
      return TurnVisualLayout.besideTeacher;
    case 'focus_image':
      return TurnVisualLayout.focusImage;
    default:
      return null;
  }
}

class TurnVisualCue {
  const TurnVisualCue({
    this.imageAsset,
    this.sceneId,
    this.layout,
    this.imageUrl,
  });

  final String? imageAsset;
  final String? sceneId;
  final TurnVisualLayout? layout;

  /// Remote stimulus card shown beside the teacher (Firebase Storage).
  final String? imageUrl;
}

class TurnExchangeResponse {
  const TurnExchangeResponse({
    required this.aiResponse,
    this.ttsText,
    this.ttsInstruction,
    required this.textTh,
    this.audioUrl,
    this.praiseAudioUrl,
    this.audioBase64,
    this.contentType,
    required this.isTaskComplete,
    required this.updatedCheckpoints,
    required this.feedbackHints,
    required this.currentTurn,
    this.progressTurn,
    this.progressMax,
    this.progressScores,
    this.expectsUserSpeech = true,
    this.expectedSpeech,
    this.scene,
    this.emojiSpeak,
    this.emojiSpeakSet,
    this.emojiChoice,
    this.guidedSpeaking,
    this.roleplayIntro,
    this.roleplayNpc,
    this.assessmentTier,
    this.aiDebug,
    this.visual,
    this.canSkip = false,
    this.hideNpcTranscript = false,
    this.placementResultLabel,
    this.placementResult,
    this.placementDebug,
  });

  final String aiResponse;

  /// Repeat-after-me lesson turn — the learner may tap Skip instead of speaking.
  final bool canSkip;

  /// Speech-only copy; use instead of [aiResponse] for TTS.
  final String? ttsText;

  /// Pass to instruction-aware TTS; never concatenate into spoken text.
  final String? ttsInstruction;

  /// Pre-generated clip. When set, playback uses this URL before live TTS.
  final String? audioUrl;

  /// Short praise clip played before [audioUrl].
  final String? praiseAudioUrl;

  final String textTh;
  final String? audioBase64;
  final String? contentType;
  final bool isTaskComplete;
  final Map<String, bool> updatedCheckpoints;
  final FeedbackHints feedbackHints;
  final int currentTurn;

  /// Core Flow progress step (lessons with [progressMax]).
  final int? progressTurn;

  /// Designed Core Flow beat count for the teaching progress bar.
  final int? progressMax;

  /// Placement: one slot per question. null until scored; 0 / 1 / 2 after.
  final List<int?>? progressScores;

  /// False when the tutor is not asking for speech, so the learner taps
  /// Continue instead of holding the mic.
  final bool expectsUserSpeech;

  /// Exact English the learner should say (single-word vocab / พูดตาม).
  final String? expectedSpeech;

  /// Multi-speaker Scene dialogue (Watch & Listen).
  final LessonScene? scene;

  /// In-chat Emoji Speak card — app shows "ขอเฉลย" when present.
  final EmojiSpeakPrompt? emojiSpeak;

  /// Full Emoji Speak batch — app runs locally without per-word AI turns.
  final List<EmojiSpeakPrompt>? emojiSpeakSet;

  /// Visual emoji scaffolds while the learner speaks via mic.
  final EmojiChoicePrompt? emojiChoice;

  /// Guided Speaking — stem + single emoji for the learner to complete aloud.
  final GuidedSpeakingPrompt? guidedSpeaking;

  /// Roleplay Intro card (listen-only → tap Continue).
  final RoleplayIntroPrompt? roleplayIntro;

  /// Active roleplay NPC chrome (tag + bubble avatar).
  final RoleplayNpcPrompt? roleplayNpc;

  /// Training v2 — how the learner's last spoken answer was assessed.
  final String? assessmentTier;

  /// Gemini / handler timing — only when Chat debug logs is on.
  final AiDebug? aiDebug;

  /// Scenario / lesson visual cue — omit when null (legacy unchanged).
  final TurnVisualCue? visual;

  /// Placement audio-only: TTS still uses [aiResponse], the bubble does not.
  final bool hideNpcTranscript;

  /// Closing label from the Teacher Bee placement runtime.
  final String? placementResultLabel;

  /// Full v1.5 placement payload on the closing turn.
  final Map<String, dynamic>? placementResult;

  /// Latest placement item debug (question id, score, reason).
  final Map<String, dynamic>? placementDebug;

  /// Copy sent to TTS. Chat bubbles keep [aiResponse].
  String get speechText {
    final spoken = ttsText?.trim();
    if (spoken != null && spoken.isNotEmpty) return spoken;
    return aiResponse;
  }

  /// True when the API already prepared spoken copy — skip FE digit expansion.
  bool get hasBackendTtsCopy {
    final spoken = ttsText?.trim();
    return spoken != null && spoken.isNotEmpty;
  }

  ChatTurn toChatTurn() {
    return ChatTurn(
      speaker: ChatSpeaker.ai,
      textEn: aiResponse,
      ttsText: ttsText ?? (hideNpcTranscript ? aiResponse : null),
      ttsInstruction: ttsInstruction,
      textTh: textTh,
      audioUrl: audioUrl,
      praiseAudioUrl: praiseAudioUrl,
      scene: scene,
      aiDebug: aiDebug,
      hideNpcTranscript: hideNpcTranscript,
    );
  }
}

/// In-chat Emoji Speak prompt (Stories vocab turns).
class EmojiSpeakPrompt {
  const EmojiSpeakPrompt({
    required this.emoji,
    required this.answer,
    this.hint,
    this.index,
    this.total,
  });

  final String emoji;
  final String answer;

  /// Letter-blank puzzle (e.g. `b _ _ _ k f _ _ t`).
  final String? hint;

  /// 1-based index in this lesson's set.
  final int? index;

  /// Total words in this lesson's set.
  final int? total;

  String get displayHint {
    final raw = hint?.trim();
    if (raw != null && raw.isNotEmpty) return raw;
    return _fallbackHintForAnswer(answer) ?? answer;
  }

  String get progressLabel {
    final i = index;
    final t = total ?? 4;
    if (i == null || i < 1) return '';
    return '$i / $t';
  }
}

/// One option in an Emoji Choice scaffold.
class EmojiChoiceOption {
  const EmojiChoiceOption({
    required this.emoji,
    required this.speak,
    this.label,
  });

  final String emoji;
  final String speak;
  final String? label;
}

/// In-chat Emoji Choice prompt — visual options while the learner speaks.
class EmojiChoicePrompt {
  const EmojiChoicePrompt({required this.options});

  final List<EmojiChoiceOption> options;
}

/// Guided Speaking — sentence stem + emoji cue(s) for the learner to complete.
///
/// Single-cue mode (Explore City): [emoji] + [speak] (+ optional [label]).
/// Multi-card mode (e.g. Transport Hook): [options] under the same [stem]
/// (tap selects STT bias; learner still speaks via mic).
class GuidedSpeakingPrompt {
  const GuidedSpeakingPrompt({
    required this.stem,
    required this.emoji,
    required this.speak,
    this.label,
    this.options = const [],
  });

  final String stem;
  final String emoji;
  final String speak;
  final String? label;

  /// When non-empty, UI shows stem + these cards (2–4 typical).
  final List<EmojiChoiceOption> options;

  bool get hasMultipleOptions => options.length >= 2;
}

/// Roleplay Intro — dual avatar card before NPC dialogue.
class RoleplayIntroPrompt {
  const RoleplayIntroPrompt({
    required this.subtitle,
    required this.npcEmoji,
    required this.npcLabel,
    this.npcName,
    this.userLabel,
  });

  final String subtitle;
  final String npcEmoji;
  final String npcLabel;
  final String? npcName;
  final String? userLabel;
}

/// Active roleplay NPC identity for chat chrome.
class RoleplayNpcPrompt {
  const RoleplayNpcPrompt({
    required this.emoji,
    required this.name,
    this.objective,
  });

  final String emoji;
  final String name;

  /// Mission-style objective under ROLEPLAY (e.g. ask for directions).
  final String? objective;
}

String? _fallbackHintForAnswer(String answer) {
  switch (answer.trim().toLowerCase()) {
    case 'yesterday':
      return 'y _ s _ _ _ d _ y';
    case 'breakfast':
      return 'b _ _ _ k f _ _ t';
    case 'last night':
      return 'l _ _ t n _ _ h t';
    case 'work':
      return 'w _ _ k';
    case 'lunch':
      return 'l _ _ _ h';
    case 'dinner':
      return 'd _ n _ _ r';
    case 'morning':
      return 'm _ r _ _ _ g';
    default:
      return null;
  }
}

/// One line in a lesson Scene dialogue.
class LessonSceneLine {
  const LessonSceneLine({
    required this.speaker,
    required this.role,
    required this.textEn,
    this.textTh,
    this.voice,
  });

  final String speaker;
  final String role; // npc | teacher
  final String textEn;
  final String? textTh;
  final String? voice;

  bool get isTeacher => role == 'teacher';
}

class LessonScene {
  const LessonScene({
    this.title,
    required this.lines,
  });

  final String? title;
  final List<LessonSceneLine> lines;
}

class StartSimulationResult {
  const StartSimulationResult({
    required this.session,
    required this.simulation,
    required this.opening,
  });

  final ConversationSession session;
  final SimulationConfig simulation;
  final TurnExchangeResponse opening;
}

class StartTrainingResult {
  const StartTrainingResult({
    required this.session,
    required this.opening,
  });

  final ConversationSession session;
  final TurnExchangeResponse opening;
}

class InteractiveScenarioConfig {
  const InteractiveScenarioConfig({
    required this.id,
    required this.mode,
    required this.teacher,
    required this.titleEn,
    required this.titleTh,
    required this.goalsTh,
    required this.goalsEn,
    required this.goalHints,
    required this.successCriteria,
    this.imageUrls = const [],
    this.hasIntroBeat = false,
  });

  final String id;
  final String mode;
  final String teacher;
  final String titleEn;
  final String titleTh;
  final List<String> goalsTh;
  final List<String> goalsEn;
  final List<SimulationGoalHint> goalHints;
  final List<String> successCriteria;
  final List<String> imageUrls;

  /// First beat is an ungraded warm-up ("Are you ready?") with no goal.
  final bool hasIntroBeat;

  List<String> goalsFor({required bool english}) => english ? goalsEn : goalsTh;
}

class StartInteractiveScenarioResult {
  const StartInteractiveScenarioResult({
    required this.session,
    required this.scenario,
    required this.opening,
  });

  final ConversationSession session;
  final InteractiveScenarioConfig scenario;
  final TurnExchangeResponse opening;
}

enum LessonProgressStatus {
  locked,
  available,
  inProgress,
  completed,
}

class LessonRewardInfo {
  const LessonRewardInfo({
    required this.xp,
    required this.seeds,
  });

  final int xp;
  final int seeds;
}

class LessonProgressItem {
  const LessonProgressItem({
    required this.lessonId,
    required this.order,
    required this.titleEn,
    required this.titleTh,
    required this.estimatedMinutesMin,
    required this.estimatedMinutesMax,
    required this.status,
    required this.isPlayable,
    this.bananaCost,
  });

  final String lessonId;
  final int order;
  final String titleEn;
  final String titleTh;
  final int estimatedMinutesMin;
  final int estimatedMinutesMax;
  final LessonProgressStatus status;
  final bool isPlayable;

  /// Per-lesson start price from the API. `null` on older payloads.
  final int? bananaCost;
}

class LessonProgress {
  const LessonProgress({
    required this.bananaCost,
    required this.lessonReward,
    this.reviewReward = const LessonRewardInfo(xp: 5, seeds: 2),
    required this.completedCount,
    required this.totalPlayable,
    required this.currentLessonId,
    this.lastStudiedLessonId,
    required this.lessons,
  });

  final int bananaCost;
  final LessonRewardInfo lessonReward;
  final LessonRewardInfo reviewReward;
  final int completedCount;
  final int totalPlayable;
  final String? currentLessonId;

  /// Most recently started training lesson (completed or not).
  final String? lastStudiedLessonId;
  final List<LessonProgressItem> lessons;

  double get progressFraction =>
      totalPlayable == 0 ? 0 : completedCount / totalPlayable;

  int get progressPercent => (progressFraction * 100).round();

  LessonProgressItem? itemFor(String lessonId) {
    for (final lesson in lessons) {
      if (lesson.lessonId == lessonId) return lesson;
    }
    return null;
  }

  LessonProgressItem? nextLessonAfter(String lessonId) {
    final index = lessons.indexWhere((lesson) => lesson.lessonId == lessonId);
    if (index < 0 || index >= lessons.length - 1) return null;
    return lessons[index + 1];
  }

  /// Resume [lastStudiedLessonId] when it is still incomplete and eligible;
  /// otherwise the first incomplete eligible lesson in [orderedIds].
  String? resumeOrFirstIncomplete(
    Iterable<String> orderedIds, {
    required bool Function(String lessonId) isEligible,
  }) {
    final lastId = lastStudiedLessonId;
    if (lastId != null &&
        orderedIds.contains(lastId) &&
        isEligible(lastId) &&
        itemFor(lastId)?.status != LessonProgressStatus.completed) {
      return lastId;
    }
    for (final id in orderedIds) {
      if (!isEligible(id)) continue;
      if (itemFor(id)?.status != LessonProgressStatus.completed) return id;
    }
    return null;
  }
}

/// Live start price for one lesson (`GET /lessons/:lessonId`).
class LessonQuote {
  const LessonQuote({
    required this.lessonId,
    required this.bananaCost,
    required this.completed,
  });

  final String lessonId;
  final int bananaCost;
  final bool completed;

  factory LessonQuote.fromJson(Map<String, dynamic> json) {
    return LessonQuote(
      lessonId: json['lessonId'] as String? ?? '',
      bananaCost: json['bananaCost'] as int? ?? 1,
      completed: json['completed'] as bool? ?? false,
    );
  }
}

/// Result of POST /lessons/ratings (optional banana bonus for a comment).
class LessonRatingSubmitResult {
  const LessonRatingSubmitResult({
    this.bananasGranted = 0,
    this.bananaBalance,
  });

  final int bananasGranted;
  final int? bananaBalance;

  factory LessonRatingSubmitResult.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const LessonRatingSubmitResult();
    return LessonRatingSubmitResult(
      bananasGranted: json['bananasGranted'] as int? ?? 0,
      bananaBalance: json['bananaBalance'] as int?,
    );
  }
}

/// Social proof on lesson intro — recent unique starters.
class LessonRecentLearners {
  const LessonRecentLearners({
    required this.total,
    required this.avatarIds,
  });

  final int total;
  final List<String> avatarIds;

  factory LessonRecentLearners.fromJson(Map<String, dynamic> json) {
    final raw = json['avatarIds'];
    final ids = <String>[];
    if (raw is List) {
      for (final item in raw) {
        if (item is String && item.trim().isNotEmpty) {
          ids.add(item.trim());
        }
      }
    }
    final total = json['total'] as int? ?? ids.length;
    return LessonRecentLearners(
      total: total < 0 ? 0 : total,
      avatarIds: ids,
    );
  }
}

class EndSessionResult {
  const EndSessionResult({
    this.introReport,
    this.lessonRewards,
    this.scenarioRewards,
    this.newAchievements = const [],
    this.placementResult,
  });

  /// The level test's result, when this session was one.
  final Map<String, dynamic>? placementResult;

  final IntroReport? introReport;
  final SessionRewardSummary? lessonRewards;
  final SessionRewardSummary? scenarioRewards;

  /// Badges this session unlocked (lesson end returns them).
  final List<Achievement> newAchievements;
}

class HintOption {
  const HintOption({
    required this.id,
    required this.label,
    required this.sentenceEn,
    this.pronunciation,
  });

  final String id;
  final String label;
  final String sentenceEn;

  /// Thai phonetic reading (คำอ่าน) of [sentenceEn], if provided by backend.
  final String? pronunciation;
}

class VocabItem {
  const VocabItem({
    required this.word,
    required this.meaningTh,
    required this.exampleEn,
    this.isSaved = false,
  });

  final String word;
  final String meaningTh;
  final String exampleEn;
  final bool isSaved;

  VocabItem copyWith({bool? isSaved}) {
    return VocabItem(
      word: word,
      meaningTh: meaningTh,
      exampleEn: exampleEn,
      isSaved: isSaved ?? this.isSaved,
    );
  }
}

class SpeakingSkills {
  const SpeakingSkills({
    required this.pronunciation,
    required this.fluency,
    required this.confidence,
    required this.vocabulary,
    required this.grammar,
  });

  final double pronunciation;
  final double fluency;
  final double confidence;
  final double vocabulary;
  final double grammar;
}

class PronunciationIssue {
  const PronunciationIssue({
    required this.word,
    required this.scorePercent,
  });

  final String word;
  final int scorePercent;
}

class MissionResult {
  const MissionResult({
    required this.sessionId,
    required this.feedbackEn,
    required this.feedbackTh,
    required this.grammarTip,
    required this.vocab,
    required this.duration,
    this.topicId = 'coffee',
    this.missionTitleTh = 'สั่งกาแฟแก้วแรกที่นิวยอร์ก',
    this.overallScore = 92,
    this.scoreLabel = 'Excellent',
    this.starRating = 5,
    this.goldBananasEarned = 1,
    this.bestSentenceEn = '',
    this.bestSentenceNoteTh = '',
    this.grammarTipTh = '',
    this.pronunciationIssues = const [],
    this.rewards,
    this.simulationId,
    this.seriesId,
    this.seriesTitleEn,
    this.seriesTitleTh,
    this.completedAt,
    this.turns = const [],
    this.newAchievements = const [],
    this.speakingSkills,
    this.turnFeedback = const [],
  });

  final String sessionId;
  final String feedbackEn;
  final String feedbackTh;
  final String grammarTip;
  final String grammarTipTh;
  final List<VocabItem> vocab;
  final Duration duration;
  final String topicId;
  final String missionTitleTh;
  final int overallScore;
  final String scoreLabel;
  final int starRating;
  final int goldBananasEarned;
  final String bestSentenceEn;
  final String bestSentenceNoteTh;
  final List<PronunciationIssue> pronunciationIssues;
  final SessionRewardSummary? rewards;
  final String? simulationId;
  final String? seriesId;
  final String? seriesTitleEn;
  final String? seriesTitleTh;
  final DateTime? completedAt;

  /// Text-only conversation turns (no audio).
  final List<ChatTurn> turns;

  /// Badges this session unlocked. Only the first load of a report carries
  /// these — the server hands the unlock transition out once.
  final List<Achievement> newAchievements;

  /// Post-mission speaking skill radar scores (1–5 each).
  final SpeakingSkills? speakingSkills;

  /// Per-learner-turn coaching from the report (fallback when not merged onto [turns]).
  final List<TurnFeedback> turnFeedback;
}

class ActivityItem {
  const ActivityItem({
    required this.sessionId,
    required this.simulationId,
    required this.seriesId,
    required this.seriesTitleEn,
    required this.seriesTitleTh,
    required this.titleEn,
    required this.titleTh,
    required this.coverImage,
    required this.completedAt,
    required this.overallScore,
    required this.scoreLabel,
    required this.starRating,
    required this.xpEarned,
    required this.seedsEarned,
    this.hasDetails = true,
  });

  final String sessionId;
  final String simulationId;
  final String seriesId;
  final String seriesTitleEn;
  final String seriesTitleTh;
  final String titleEn;
  final String titleTh;
  final String coverImage;
  final DateTime completedAt;
  final int overallScore;
  final String scoreLabel;
  final int starRating;
  final int xpEarned;
  final int seedsEarned;
  final bool hasDetails;
}

class ActivityListPage {
  const ActivityListPage({
    required this.items,
    this.nextCursor,
  });

  final List<ActivityItem> items;
  final String? nextCursor;
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.sentAt,
    this.readAt,
    this.route,
    this.data,
  });

  final String id;
  final String type;
  final String title;
  final String body;
  final DateTime sentAt;
  final DateTime? readAt;
  final String? route;
  final Map<String, String>? data;

  bool get isUnread => readAt == null;
}

class NotificationListPage {
  const NotificationListPage({
    required this.items,
    required this.unreadCount,
    this.nextCursor,
  });

  final List<AppNotification> items;
  final int unreadCount;
  final String? nextCursor;
}

class SessionRewardSummary {
  const SessionRewardSummary({
    required this.xpEarned,
    required this.seedsEarned,
    required this.ratingLabel,
    required this.streakDays,
    required this.previousStreakDays,
    required this.balances,
    required this.isDailyMission,
    this.streakBonus,
    this.streakIncreased,
  });

  final int xpEarned;
  final int seedsEarned;
  final String ratingLabel;
  final int streakDays;
  final int previousStreakDays;
  final RewardBalances balances;
  final bool isDailyMission;
  final StreakBonus? streakBonus;

  /// When set by the API, preferred signal for showing the streak screen.
  final bool? streakIncreased;
}

class StreakBonus {
  const StreakBonus({
    required this.days,
    required this.seedsEarned,
  });

  final int days;
  final int seedsEarned;
}

class RewardBalances {
  const RewardBalances({
    required this.bananas,
    required this.xp,
    required this.seeds,
  });

  final int bananas;
  final int xp;
  final int seeds;
}

class MiniGameRewardResult {
  const MiniGameRewardResult({
    required this.xpEarned,
    required this.seedsEarned,
    required this.alreadyClaimed,
    this.streak,
  });

  final int xpEarned;
  final int seedsEarned;
  final bool alreadyClaimed;

  /// Streak after this game, when the API sent it.
  final StreakActivity? streak;
}

/// Streak state the API returns after a game counts for today.
class StreakActivity {
  const StreakActivity({
    required this.streakDays,
    required this.previousStreakDays,
    required this.streakIncreased,
    this.streakBonus,
  });

  final int streakDays;
  final int previousStreakDays;
  final bool streakIncreased;
  final StreakBonus? streakBonus;

  /// Null when the response has no streak fields.
  static StreakActivity? fromJson(Map<String, dynamic>? json) {
    final days = (json?['streakDays'] as num?)?.toInt();
    if (json == null || days == null) return null;
    final previous = (json['previousStreakDays'] as num?)?.toInt() ?? days;
    final bonus = json['streakBonus'];
    return StreakActivity(
      streakDays: days,
      previousStreakDays: previous,
      streakIncreased: json['streakIncreased'] as bool? ?? days != previous,
      streakBonus: bonus is Map<String, dynamic>
          ? StreakBonus(
              days: (bonus['days'] as num?)?.toInt() ?? days,
              seedsEarned: (bonus['seedsEarned'] as num?)?.toInt() ?? 0,
            )
          : null,
    );
  }

  /// What the streak screen reads.
  SessionRewardSummary toRewardSummary() => SessionRewardSummary(
        xpEarned: 0,
        seedsEarned: streakBonus?.seedsEarned ?? 0,
        ratingLabel: '',
        streakDays: streakDays,
        previousStreakDays: previousStreakDays,
        balances: const RewardBalances(bananas: 0, xp: 0, seeds: 0),
        isDailyMission: false,
        streakBonus: streakBonus,
        streakIncreased: streakIncreased,
      );
}

class EmojiSpeakEndlessLeaderboardEntry {
  const EmojiSpeakEndlessLeaderboardEntry({
    required this.rank,
    required this.name,
    required this.score,
    this.avatarId,
    this.isYou = false,
    this.subscriptionTier = SubscriptionTier.free,
  });

  final int rank;
  final String name;
  final int score;
  final String? avatarId;
  final bool isYou;

  /// Owner's membership → Pro / Pro Max frame on the board.
  final SubscriptionTier subscriptionTier;

  factory EmojiSpeakEndlessLeaderboardEntry.fromJson(
      Map<String, dynamic> json) {
    return EmojiSpeakEndlessLeaderboardEntry(
      rank: (json['rank'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?)?.trim().isNotEmpty == true
          ? (json['name'] as String).trim()
          : 'Player',
      score: (json['score'] as num?)?.toInt() ?? 0,
      avatarId: json['avatarId'] as String?,
      isYou: json['isYou'] as bool? ?? false,
      subscriptionTier:
          SubscriptionStatus.fromJson({'tier': json['subscriptionTier']}).tier,
    );
  }
}

class EmojiSpeakEndlessWeeklyLeaderboard {
  const EmojiSpeakEndlessWeeklyLeaderboard({
    required this.weekKey,
    required this.resetsIn,
    required this.top,
    this.me,
  });

  final String weekKey;
  final String resetsIn;
  final List<EmojiSpeakEndlessLeaderboardEntry> top;
  final EmojiSpeakEndlessLeaderboardEntry? me;

  factory EmojiSpeakEndlessWeeklyLeaderboard.fromJson(
    Map<String, dynamic> json,
  ) {
    final topRaw = json['top'];
    final top = topRaw is List
        ? topRaw
            .whereType<Map>()
            .map(
              (e) => EmojiSpeakEndlessLeaderboardEntry.fromJson(
                Map<String, dynamic>.from(e),
              ),
            )
            .toList()
        : const <EmojiSpeakEndlessLeaderboardEntry>[];
    final meRaw = json['me'];
    return EmojiSpeakEndlessWeeklyLeaderboard(
      weekKey: json['weekKey'] as String? ?? '',
      resetsIn: json['resetsIn'] as String? ?? '',
      top: top,
      me: meRaw is Map
          ? EmojiSpeakEndlessLeaderboardEntry.fromJson(
              Map<String, dynamic>.from(meRaw),
            )
          : null,
    );
  }
}

class DailySpeakRewardResult {
  const DailySpeakRewardResult({
    required this.rewards,
    required this.alreadyClaimed,
  });

  final SessionRewardSummary rewards;
  final bool alreadyClaimed;
}

class DailySpeakSentence {
  const DailySpeakSentence({
    required this.dayNumber,
    required this.id,
    required this.en,
    required this.th,
    this.reading,
    this.category,
    this.useWhen,
    this.tipWord,
    this.tipIpa,
  });

  /// Challenge day number (1–30).
  final int dayNumber;
  final String id;
  final String en;
  final String th;

  /// Thai phonetic reading (คำอ่าน).
  final String? reading;
  final String? category;
  final String? useWhen;
  final String? tipWord;
  final String? tipIpa;

  factory DailySpeakSentence.fromJson(Map<String, dynamic> json) {
    return DailySpeakSentence(
      dayNumber: json['dayNumber'] as int? ?? 1,
      id: json['id'] as String? ?? '',
      en: (json['en'] as String? ?? '').trim(),
      th: (json['th'] as String? ?? '').trim(),
      reading: (json['reading'] as String?)?.trim(),
      category: (json['category'] as String?)?.trim(),
      useWhen: (json['useWhen'] as String?)?.trim(),
      tipWord: (json['tipWord'] as String?)?.trim(),
      tipIpa: (json['tipIpa'] as String?)?.trim(),
    );
  }
}

class DailySpeakCoachAudio {
  const DailySpeakCoachAudio({this.great, this.almost, this.rough});

  final String? great;
  final String? almost;
  final String? rough;

  factory DailySpeakCoachAudio.fromJson(Object? raw) {
    if (raw is! Map) return const DailySpeakCoachAudio();
    String? url(String key) {
      final value = raw[key];
      if (value is! String) return null;
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }

    return DailySpeakCoachAudio(
      great: url('great'),
      almost: url('almost'),
      rough: url('rough'),
    );
  }
}

class DailySpeakToday {
  const DailySpeakToday({
    required this.sentence,
    required this.dayNumber,
    required this.dailySpeakCount,
    this.coachAudio = const DailySpeakCoachAudio(),
  });

  final DailySpeakSentence sentence;
  final int dayNumber;
  final int dailySpeakCount;
  final DailySpeakCoachAudio coachAudio;

  factory DailySpeakToday.fromJson(Map<String, dynamic> json) {
    final rawSentence = json['sentence'];
    final sentenceJson = rawSentence is Map<String, dynamic>
        ? rawSentence
        : const <String, dynamic>{};
    return DailySpeakToday(
      sentence: DailySpeakSentence.fromJson(sentenceJson),
      dayNumber: json['dayNumber'] as int? ?? 1,
      dailySpeakCount: json['dailySpeakCount'] as int? ?? 0,
      coachAudio: DailySpeakCoachAudio.fromJson(json['coachAudio']),
    );
  }
}

class BananaTicketRules {
  const BananaTicketRules({
    required this.dailyDrop,
    required this.maxBalance,
    required this.missionCost,
    this.refillHours = 4,
  });

  /// Defaults match API economy.constants when the field is missing.
  static const defaults = BananaTicketRules(
    dailyDrop: 5,
    maxBalance: 5,
    missionCost: 1,
  );

  final int dailyDrop;
  final int maxBalance;
  final int missionCost;

  /// One free banana every [refillHours] while below [maxBalance].
  final int refillHours;

  factory BananaTicketRules.fromJson(Map<String, dynamic>? json) {
    if (json == null) return defaults;
    return BananaTicketRules(
      dailyDrop: json['dailyDrop'] as int? ?? defaults.dailyDrop,
      maxBalance: json['maxBalance'] as int? ?? defaults.maxBalance,
      missionCost: json['missionCost'] as int? ?? defaults.missionCost,
      refillHours: json['refillHours'] as int? ?? defaults.refillHours,
    );
  }
}

class SubscriptionStatus {
  const SubscriptionStatus({required this.tier, this.expiresAt});

  static const free = SubscriptionStatus(tier: SubscriptionTier.free);

  final SubscriptionTier tier;
  final DateTime? expiresAt;

  bool get isProMax => tier == SubscriptionTier.proMax;

  factory SubscriptionStatus.fromJson(Object? raw) {
    if (raw is! Map) return free;
    final name = raw['tier'];
    final tier = switch (name) {
      'PRO' => SubscriptionTier.pro,
      'PRO_MAX' => SubscriptionTier.proMax,
      _ => SubscriptionTier.free,
    };
    final rawExpiry = raw['expiresAt'];
    return SubscriptionStatus(
      tier: tier,
      expiresAt:
          rawExpiry is String ? DateTime.tryParse(rawExpiry)?.toLocal() : null,
    );
  }
}

enum SubscriptionTier { free, pro, proMax }

/// Pro Max Early Bird reservation (final presale).
class EarlyBirdReservation {
  const EarlyBirdReservation({required this.reserved, this.reservedAt});

  static const none = EarlyBirdReservation(reserved: false);

  final bool reserved;
  final DateTime? reservedAt;

  factory EarlyBirdReservation.fromJson(Object? raw) {
    if (raw is! Map) return none;
    final at = raw['reservedAt'];
    return EarlyBirdReservation(
      reserved: raw['reserved'] == true,
      reservedAt: at is String ? DateTime.tryParse(at)?.toLocal() : null,
    );
  }
}

class UserProfile {
  const UserProfile({
    required this.displayName,
    required this.bananaBalance,
    required this.xpBalance,
    required this.bananaSeedBalance,
    required this.streakDays,
    required this.dailyUsedToday,
    required this.onboardingCompleted,
    this.anonymousId,
    this.freeBananaBalance,
    this.adsBananaArm,
    this.rewardedAdsRemaining = 0,
    this.dailySpeakCount = 0,
    this.unlockedAvatarIds = const ['bogy', 'nana'],
    this.avatarId,
    this.lessonTeachingLanguage = 'thai',
    this.selfReportedEnglishLevel,
    this.acquisitionSource,
    this.acquisitionDetail,
    this.surveyGender,
    this.surveyAgeRange,
    this.reminderSlot,
    this.bananaTicket = BananaTicketRules.defaults,
    this.nextBananaRefillAt,
    this.subscription = SubscriptionStatus.free,
    this.earlyBird = EarlyBirdReservation.none,
    this.email,
    this.isGuest = true,
    this.linkedProviders = const [],
    this.placementRetestAvailable = true,
    this.placementRetestBananaCost = 0,
    this.placementRetestNextDateKey,
    this.placementRetestDaysRemaining = 0,
    this.placementRetestCooldownDays = 30,
    this.placementPublicResult,
    this.authSessionId,
    this.communityAdmin = false,
    this.liveTalkCanCreate = false,
    this.liveTalkHostLevel = 'none',
    this.id,
    this.liveTalkOfficialSpeakTrialUsed = false,
    this.eventAvatars = const [],
    this.streakShieldCount = 0,
    this.streakRevivalCount = 0,
    this.unlockedAppIconIds = const [],
    this.activeAppIconId,
  });

  /// Server anonymous id — used to switch devices onto an existing profile.
  final String? anonymousId;
  final String displayName;
  final int bananaBalance;

  /// Daily free pool remaining. Null means older payloads — derive from total.
  final int? freeBananaBalance;

  /// Rewarded-ad test arm. Null when this learner is not in the test.
  final String? adsBananaArm;

  /// Rewarded-ad banana credits left today.
  final int rewardedAdsRemaining;
  final int xpBalance;

  /// Free bananas still in the daily pool (capped). Spends before saved bananas.
  int get freeBananas => resolveFreeBananaBalance(
        bananaBalance: bananaBalance,
        freeBananaBalance: freeBananaBalance,
        maxBalance: bananaTicket.maxBalance,
      );

  /// IAP + bonus bananas. No expiry. Spent after the free pool.
  int get accumulatedBananas {
    final saved = bananaBalance - freeBananas;
    return saved < 0 ? 0 : saved;
  }

  static int resolveFreeBananaBalance({
    required int bananaBalance,
    int? freeBananaBalance,
    int maxBalance = 5,
  }) {
    final max = maxBalance < 0 ? 0 : maxBalance;
    final total = bananaBalance < 0 ? 0 : bananaBalance;
    if (freeBananaBalance != null) {
      if (freeBananaBalance < 0) return 0;
      if (freeBananaBalance > total) return total;
      if (freeBananaBalance > max) return max;
      return freeBananaBalance;
    }
    return total < max ? total : max;
  }

  final int bananaSeedBalance;
  final int streakDays;

  /// Lifetime Daily Speak completions (once per local day).
  final int dailySpeakCount;
  final bool dailyUsedToday;
  final bool onboardingCompleted;
  final List<String> unlockedAvatarIds;

  /// Server-selected avatar; null when never saved on the server.
  final String? avatarId;

  /// How Teacher B speaks in lessons: `thai` | `english`.
  final String lessonTeachingLanguage;

  /// Onboarding survey: beginner | elementary | intermediate | advanced.
  final String? selfReportedEnglishLevel;

  /// Onboarding acquisition survey source.
  final String? acquisitionSource;

  /// Social follow-up: ad | creator | friend_share | organic | other.
  final String? acquisitionDetail;

  /// Onboarding demographics: female | male | prefer_not_say
  final String? surveyGender;

  /// Onboarding age band: under_18 | 18_24 | 25_34 | 35_44 | 45_plus
  final String? surveyAgeRange;

  /// Daily speaking reminder: morning | noon | evening.
  final String? reminderSlot;
  final BananaTicketRules bananaTicket;

  /// Next timed free banana; null while the free pool is full.
  final DateTime? nextBananaRefillAt;
  final SubscriptionStatus subscription;
  final EarlyBirdReservation earlyBird;
  final String? email;
  final bool isGuest;
  final List<String> linkedProviders;
  final bool placementRetestAvailable;
  final int placementRetestBananaCost;
  final String? placementRetestNextDateKey;
  final int placementRetestDaysRemaining;
  final int placementRetestCooldownDays;

  /// Latest Level Test band: Seed / Seed+ / A1 / A1+ / A2 / A2+ / B1.
  final String? placementPublicResult;

  /// Exclusive login token; rotated when the same email signs in elsewhere.
  final String? authSessionId;

  /// Legacy create flag (older builds); prefer [liveTalkCanCreate].
  final bool communityAdmin;

  /// Host+ / Official may create Live Talk rooms (staging is open).
  final bool liveTalkCanCreate;

  /// none | trainee | host | official
  final String liveTalkHostLevel;

  /// Prisma user id. Null on older profile payloads.
  final String? id;

  /// The one free speak in an Official Host room is already used.
  final bool liveTalkOfficialSpeakTrialUsed;

  /// Event reward faces, rendered from a URL instead of the catalog.
  final List<EventAvatarInfo> eventAvatars;

  /// Gem Shop streak shields owned.
  final int streakShieldCount;

  /// Gem Shop streak revivals owned.
  final int streakRevivalCount;

  /// Unlocked alternate app icon ids (classic is always free).
  final List<String> unlockedAppIconIds;

  /// Active app icon id; null means classic.
  final String? activeAppIconId;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final rawUnlocked = json['unlockedAvatarIds'];
    final unlocked = <String>{'bogy', 'nana'};
    if (rawUnlocked is List) {
      for (final item in rawUnlocked) {
        if (item is String && item.isNotEmpty) unlocked.add(item);
      }
    }
    final rawLang = json['lessonTeachingLanguage'] as String?;
    final rawLevel = json['selfReportedEnglishLevel'] as String?;
    final rawAcquisition = json['acquisitionSource'] as String?;
    final rawGender = json['surveyGender'] as String?;
    final rawAgeRange = json['surveyAgeRange'] as String?;
    final rawReminder = json['reminderSlot'] as String?;
    final rawTicket = json['bananaTicket'];
    final rawProviders = json['linkedProviders'];
    final providers = <String>[];
    if (rawProviders is List) {
      for (final item in rawProviders) {
        if (item is String && item.isNotEmpty) providers.add(item);
      }
    }
    final rawAnonymousId = json['anonymousId'] as String?;
    final bananaBalance = json['bananaBalance'] as int? ?? 0;
    final rawFree = json['freeBananaBalance'];
    int? parsedFree;
    if (rawFree is int) {
      parsedFree = rawFree;
    } else if (rawFree is num) {
      parsedFree = rawFree.toInt();
    }
    return UserProfile(
      anonymousId: rawAnonymousId?.trim().isEmpty == true
          ? null
          : rawAnonymousId?.trim(),
      displayName: json['displayName'] as String? ?? 'เพื่อน',
      bananaBalance: bananaBalance,
      freeBananaBalance: parsedFree,
      adsBananaArm: json['adsBananaArm'] as String?,
      rewardedAdsRemaining: json['rewardedAdsRemaining'] as int? ?? 0,
      xpBalance: json['xpBalance'] as int? ?? 0,
      bananaSeedBalance: json['bananaSeedBalance'] as int? ?? 0,
      streakDays: json['streakDays'] as int? ?? 0,
      dailySpeakCount: json['dailySpeakCount'] as int? ?? 0,
      dailyUsedToday: json['dailyUsedToday'] as bool? ?? false,
      onboardingCompleted: json['onboardingCompleted'] as bool? ?? false,
      unlockedAvatarIds: unlocked.toList(growable: false),
      avatarId: (json['avatarId'] as String?)?.trim().isNotEmpty == true
          ? (json['avatarId'] as String).trim()
          : null,
      lessonTeachingLanguage: rawLang == 'english' ? 'english' : 'thai',
      selfReportedEnglishLevel: _parseSelfReportedEnglishLevel(rawLevel),
      acquisitionSource: _parseAcquisitionSource(rawAcquisition),
      acquisitionDetail: _parseAcquisitionDetail(
        json['acquisitionDetail'] as String?,
      ),
      surveyGender: _parseSurveyGender(rawGender),
      surveyAgeRange: _parseSurveyAgeRange(rawAgeRange),
      reminderSlot: rawReminder == 'morning' ||
              rawReminder == 'noon' ||
              rawReminder == 'evening'
          ? rawReminder
          : null,
      bananaTicket: BananaTicketRules.fromJson(
        rawTicket is Map<String, dynamic> ? rawTicket : null,
      ),
      nextBananaRefillAt: DateTime.tryParse(
        json['nextBananaRefillAt'] as String? ?? '',
      )?.toLocal(),
      subscription: SubscriptionStatus.fromJson(json['subscription']),
      earlyBird: EarlyBirdReservation.fromJson(json['earlyBird']),
      email: json['email'] as String?,
      isGuest: json['isGuest'] as bool? ?? providers.isEmpty,
      linkedProviders: providers,
      placementRetestAvailable: json['placementRetestAvailable'] as bool? ?? true,
      placementRetestBananaCost: json['placementRetestBananaCost'] as int? ?? 0,
      placementRetestNextDateKey:
          json['placementRetestNextDateKey'] as String?,
      placementRetestDaysRemaining:
          json['placementRetestDaysRemaining'] as int? ?? 0,
      placementRetestCooldownDays:
          json['placementRetestCooldownDays'] as int? ?? 30,
      placementPublicResult: _placementPublicResultFromJson(json),
      authSessionId: (json['authSessionId'] as String?)?.trim().isNotEmpty == true
          ? (json['authSessionId'] as String).trim()
          : null,
      communityAdmin: json['communityAdmin'] as bool? ?? false,
      liveTalkCanCreate: json['liveTalkCanCreate'] as bool? ??
          json['communityAdmin'] as bool? ??
          false,
      liveTalkHostLevel: () {
        final raw = json['liveTalkHostLevel'] as String?;
        return switch (raw) {
          'trainee' || 'host' || 'official' => raw!,
          _ => 'none',
        };
      }(),
      id: (json['id'] as String?)?.trim().isNotEmpty == true
          ? (json['id'] as String).trim()
          : null,
      liveTalkOfficialSpeakTrialUsed:
          json['liveTalkOfficialSpeakTrialUsed'] == true,
      eventAvatars: EventAvatarInfo.listFromJson(json['eventAvatars']),
      streakShieldCount: (json['streakShieldCount'] as num?)?.toInt() ?? 0,
      streakRevivalCount: (json['streakRevivalCount'] as num?)?.toInt() ?? 0,
      unlockedAppIconIds: () {
        final raw = json['unlockedAppIconIds'];
        if (raw is! List) return const <String>[];
        return raw
            .whereType<String>()
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList(growable: false);
      }(),
      activeAppIconId: (json['activeAppIconId'] as String?)?.trim().isNotEmpty ==
              true
          ? (json['activeAppIconId'] as String).trim()
          : null,
    );
  }
}

class EventAvatarInfo {
  const EventAvatarInfo({
    required this.id,
    required this.imageUrl,
    required this.nameTh,
    required this.nameEn,
    this.bgColor,
  });

  final String id;
  final String imageUrl;
  final String nameTh;
  final String nameEn;

  /// Circle background (#RRGGBB) set per reward tier in admin.
  final String? bgColor;

  factory EventAvatarInfo.fromJson(Map<String, dynamic> json) {
    return EventAvatarInfo(
      id: json['id'] as String? ?? '',
      imageUrl: json['imageUrl'] as String? ?? '',
      bgColor: json['bgColor'] as String?,
      nameTh: json['nameTh'] as String? ?? '',
      nameEn: json['nameEn'] as String? ?? '',
    );
  }

  static List<EventAvatarInfo> listFromJson(Object? raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((row) => EventAvatarInfo.fromJson(Map<String, dynamic>.from(row)))
        .where((row) => row.id.isNotEmpty && row.imageUrl.isNotEmpty)
        .toList(growable: false);
  }
}

class UserAuthStatus {
  const UserAuthStatus({
    required this.isGuest,
    this.email,
    this.providers = const [],
  });

  final bool isGuest;
  final String? email;
  final List<String> providers;

  factory UserAuthStatus.fromJson(Map<String, dynamic> json) {
    final rawProviders = json['providers'];
    final providers = <String>[];
    if (rawProviders is List) {
      for (final item in rawProviders) {
        if (item is String && item.isNotEmpty) providers.add(item);
      }
    }
    return UserAuthStatus(
      isGuest: json['isGuest'] as bool? ?? providers.isEmpty,
      email: json['email'] as String?,
      providers: providers,
    );
  }
}

String? _placementPublicResultFromJson(Map<String, dynamic> json) {
  final raw = json['placementResult'];
  if (raw is! Map) return null;
  final publicResult = raw['publicResult'];
  if (publicResult is String && publicResult.trim().isNotEmpty) {
    return publicResult.trim();
  }
  return null;
}

String? _parseSelfReportedEnglishLevel(String? raw) {
  switch (raw) {
    case 'beginner':
    case 'elementary':
    case 'intermediate':
    case 'advanced':
      return raw;
    default:
      return null;
  }
}

String? _parseAcquisitionSource(String? raw) {
  switch (raw) {
    case 'tiktok':
    case 'facebook':
    case 'instagram':
    case 'threads':
    case 'friend_line':
    case 'google':
    case 'app_store':
    case 'other':
    case 'skipped':
      return raw;
    default:
      return null;
  }
}

String? _parseAcquisitionDetail(String? raw) {
  switch (raw) {
    case 'ad':
    case 'creator':
    case 'friend_share':
    case 'organic':
    case 'other':
      return raw;
    default:
      return null;
  }
}

String? _parseSurveyGender(String? raw) {
  switch (raw) {
    case 'female':
    case 'male':
    case 'prefer_not_say':
      return raw;
    default:
      return null;
  }
}

String? _parseSurveyAgeRange(String? raw) {
  switch (raw) {
    case 'under_18':
    case '18_24':
    case '25_34':
    case '35_44':
    case '45_plus':
      return raw;
    default:
      return null;
  }
}

class DebugRefillBananasResult {
  const DebugRefillBananasResult({
    required this.displayName,
    required this.bananaBalance,
    required this.credited,
  });

  final String displayName;
  final int bananaBalance;
  final int credited;

  factory DebugRefillBananasResult.fromJson(Map<String, dynamic> json) {
    return DebugRefillBananasResult(
      displayName: json['displayName'] as String? ?? '',
      bananaBalance: json['bananaBalance'] as int? ?? 0,
      credited: json['credited'] as int? ?? 0,
    );
  }
}

class IntroReport {
  const IntroReport({
    required this.sessionId,
    required this.userName,
    required this.levelTitle,
    required this.levelEmoji,
    required this.summaryTh,
    required this.pronunciationScore,
    required this.confidenceScore,
    required this.listeningScore,
  });

  final String sessionId;
  final String userName;
  final String levelTitle;
  final String levelEmoji;
  final String summaryTh;
  final int pronunciationScore;
  final int confidenceScore;
  final int listeningScore;
}

enum AchievementCategory {
  gettingStarted,
  learning,
  speaking,
  consistency,
  skill,
  explorer,
  unknown,
}

enum AchievementRarity {
  common,
  rare,
  epic,
  legendary,
  unknown,
}

class Achievement {
  const Achievement({
    required this.achievementId,
    required this.category,
    required this.rarity,
    required this.titleEn,
    required this.titleTh,
    required this.descriptionEn,
    required this.descriptionTh,
    required this.iconKey,
    required this.target,
    required this.progress,
    required this.isUnlocked,
    this.unlockedAt,
    this.isClaimed = false,
    this.claimedAt,
    this.reward,
  });

  final String achievementId;
  final AchievementCategory category;
  final AchievementRarity rarity;
  final String titleEn;
  final String titleTh;
  final String descriptionEn;
  final String descriptionTh;
  final String iconKey;
  final int target;
  final int progress;
  final bool isUnlocked;
  final DateTime? unlockedAt;
  final bool isClaimed;
  final DateTime? claimedAt;
  final AchievementReward? reward;

  double get progressFraction =>
      target <= 0 ? 0 : (progress / target).clamp(0.0, 1.0);

  bool get isClaimable => isUnlocked && !isClaimed && reward != null;

  Achievement copyWith({bool? isClaimed, DateTime? claimedAt}) {
    return Achievement(
      achievementId: achievementId,
      category: category,
      rarity: rarity,
      titleEn: titleEn,
      titleTh: titleTh,
      descriptionEn: descriptionEn,
      descriptionTh: descriptionTh,
      iconKey: iconKey,
      target: target,
      progress: progress,
      isUnlocked: isUnlocked,
      unlockedAt: unlockedAt,
      isClaimed: isClaimed ?? this.isClaimed,
      claimedAt: claimedAt ?? this.claimedAt,
      reward: reward,
    );
  }
}

class AchievementReward {
  const AchievementReward({
    required this.seeds,
    required this.bananas,
    this.outfitId,
    this.outfitNameEn,
    this.outfitNameTh,
    this.outfitIconKey,
  });

  final int seeds;
  final int bananas;
  final String? outfitId;
  final String? outfitNameEn;
  final String? outfitNameTh;
  final String? outfitIconKey;

  bool get hasOutfit => outfitId != null;
}

class AchievementsSummary {
  const AchievementsSummary({
    required this.unlockedCount,
    required this.totalCount,
    required this.items,
    this.claimableCount = 0,
    this.newlyUnlocked = const [],
  });

  final int unlockedCount;
  final int totalCount;
  final int claimableCount;
  final List<Achievement> items;
  final List<Achievement> newlyUnlocked;
}

enum OutfitSlot { head, body, accessory }

class OutfitItem {
  const OutfitItem({
    required this.outfitId,
    required this.slot,
    required this.rarity,
    required this.nameEn,
    required this.nameTh,
    required this.descriptionEn,
    required this.descriptionTh,
    required this.iconKey,
    required this.isOwned,
    this.sourceAchievementId,
    this.acquiredAt,
  });

  final String outfitId;
  final OutfitSlot slot;
  final AchievementRarity rarity;
  final String nameEn;
  final String nameTh;
  final String descriptionEn;
  final String descriptionTh;
  final String iconKey;
  final bool isOwned;
  final String? sourceAchievementId;
  final DateTime? acquiredAt;
}

class OutfitCollection {
  const OutfitCollection({
    required this.ownedCount,
    required this.totalCount,
    required this.items,
  });

  final int ownedCount;
  final int totalCount;
  final List<OutfitItem> items;
}

class AchievementClaimResult {
  const AchievementClaimResult({
    required this.achievementId,
    required this.reward,
    this.outfit,
    this.balances,
  });

  final String achievementId;
  final AchievementReward reward;
  final OutfitItem? outfit;
  final RewardBalances? balances;
}

class LearningStats {
  const LearningStats({
    required this.lessonsCompleted,
    required this.sentencesSpoken,
    required this.minutesPracticed,
    required this.longestStreakDays,
  });

  final int lessonsCompleted;
  final int sentencesSpoken;
  final int minutesPracticed;
  final int longestStreakDays;
}
