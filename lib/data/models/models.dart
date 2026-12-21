import '../../domain/achievement_rewards.dart';
import '../../domain/entities/entities.dart';
import '../../domain/simulation_display.dart';

SessionType _sessionTypeFromApi(String? raw) {
  switch (raw) {
    case 'interactive_scenario':
      return SessionType.interactiveScenario;
    case 'simulation':
      return SessionType.simulation;
    case 'training':
      return SessionType.training;
    case 'intro':
      return SessionType.intro;
    default:
      return SessionType.legacy;
  }
}

TurnVisualCue? _parseTurnVisual(Object? raw) {
  if (raw is! Map<String, dynamic>) return null;
  final imageAsset = (raw['imageAsset'] as String?)?.trim();
  final sceneId = (raw['sceneId'] as String?)?.trim();
  final layout = turnVisualLayoutFromApi(raw['layout'] as String?);
  final imageUrl = (raw['imageUrl'] as String?)?.trim();
  if ((imageAsset == null || imageAsset.isEmpty) &&
      (sceneId == null || sceneId.isEmpty) &&
      (imageUrl == null || imageUrl.isEmpty) &&
      layout == null) {
    return null;
  }
  return TurnVisualCue(
    imageAsset: imageAsset != null && imageAsset.isNotEmpty ? imageAsset : null,
    sceneId: sceneId != null && sceneId.isNotEmpty ? sceneId : null,
    layout: layout,
    imageUrl: imageUrl != null && imageUrl.isNotEmpty ? imageUrl : null,
  );
}

class TopicModel extends Topic {
  const TopicModel({
    required super.id,
    required super.titleTh,
    required super.titleEn,
    required super.icon,
  });

  factory TopicModel.fromJson(Map<String, dynamic> json) {
    return TopicModel(
      id: json['id'] as String,
      titleTh: json['titleTh'] as String,
      titleEn: json['titleEn'] as String,
      icon: json['icon'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'titleTh': titleTh,
        'titleEn': titleEn,
        'icon': icon,
      };
}

class ConversationSessionModel extends ConversationSession {
  const ConversationSessionModel({
    required super.id,
    required super.sessionType,
    super.topicId,
    super.simulationId,
    required super.startedAt,
    super.durationLimit,
    super.currentTurn,
    super.maxTurns,
    super.progressTurn,
    super.progressMax,
    super.checkpointStates,
    super.isComplete,
  });

  factory ConversationSessionModel.fromJson(Map<String, dynamic> json) {
    final sessionType = _sessionTypeFromApi(json['sessionType'] as String?);
    final progressTurnRaw = json['progressTurn'];
    final progressMaxRaw = json['progressMax'];
    return ConversationSessionModel(
      id: json['id'] as String,
      sessionType: sessionType,
      topicId: json['topicId'] as String?,
      simulationId: json['simulationId'] as String?,
      startedAt: DateTime.parse(json['startedAt'] as String),
      durationLimit: json['durationLimitSeconds'] != null
          ? Duration(seconds: json['durationLimitSeconds'] as int)
          : null,
      currentTurn: json['currentTurn'] as int? ?? 0,
      maxTurns: json['maxTurns'] as int? ?? 0,
      progressTurn: progressTurnRaw is int
          ? progressTurnRaw
          : (progressTurnRaw is num ? progressTurnRaw.toInt() : null),
      progressMax: progressMaxRaw is int
          ? progressMaxRaw
          : (progressMaxRaw is num ? progressMaxRaw.toInt() : null),
      checkpointStates: (json['checkpointStates'] as Map<String, dynamic>?)
              ?.map((key, value) => MapEntry(key, value as bool)) ??
          const {},
      isComplete: json['isComplete'] as bool? ?? false,
    );
  }
}

class SimulationConfigModel extends SimulationConfig {
  const SimulationConfigModel({
    required super.simulationId,
    required super.title,
    super.missionNumber = 1,
    super.missionTitleTh = '',
    super.scenarioTh = '',
    super.goalsTh = const [],
    super.goalsEn = const [],
    super.introGoalsTh = const [],
    super.introGoalsEn = const [],
    super.introGoalIndexes = const [],
    super.goalHints = const [],
    super.goalExamples = const [],
    required super.difficulty,
    required super.estimatedMinutes,
    required super.bananaCost,
    required super.systemInstruction,
    required super.successCriteria,
    required super.maxTurns,
    super.vocabDrill = const [],
  });

  factory SimulationConfigModel.fromJson(Map<String, dynamic> json) {
    final vocabDrillRaw = json['vocabDrill'] as List<dynamic>?;
    final enriched = SimulationBriefings.enrich(
      SimulationConfigModel(
        simulationId: json['simulationId'] as String,
        title: json['title'] as String,
        missionNumber: json['missionNumber'] as int? ?? 1,
        missionTitleTh: json['missionTitleTh'] as String? ?? '',
        scenarioTh: json['scenarioTh'] as String? ?? '',
        goalsTh: (json['goalsTh'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            const [],
        goalsEn: (json['goalsEn'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            const [],
        introGoalsTh: (json['introGoalsTh'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            const [],
        introGoalsEn: (json['introGoalsEn'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            const [],
        introGoalIndexes: (json['introGoalIndexes'] as List<dynamic>?)
                ?.map((e) => (e as num).toInt())
                .toList() ??
            const [],
        goalHints: (json['goalHints'] as List<dynamic>?)?.map((e) {
              if (e == null) return null;
              if (e is Map<String, dynamic>) {
                return SimulationGoalHint.fromJson(e);
              }
              return null;
            }).toList() ??
            const [],
        goalExamples: (json['goalExamples'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            const [],
        difficulty: json['difficulty'] as String,
        estimatedMinutes: json['estimatedMinutes'] as int,
        bananaCost: json['bananaCost'] as int,
        systemInstruction: json['systemInstruction'] as String,
        successCriteria: (json['successCriteria'] as List<dynamic>)
            .map((e) => e as String)
            .toList(),
        maxTurns: json['maxTurns'] as int,
        vocabDrill: vocabDrillRaw
                ?.map((e) =>
                    VocabDrillWordModel.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
      ),
    );

    return SimulationConfigModel(
      simulationId: enriched.simulationId,
      title: enriched.title,
      missionNumber: enriched.missionNumber,
      missionTitleTh: enriched.missionTitleTh,
      scenarioTh: enriched.scenarioTh,
      goalsTh: enriched.goalsTh,
      goalsEn: enriched.goalsEn,
      introGoalsTh: enriched.introGoalsTh,
      introGoalsEn: enriched.introGoalsEn,
      introGoalIndexes: enriched.introGoalIndexes,
      goalHints: enriched.goalHints,
      goalExamples: enriched.goalExamples,
      difficulty: enriched.difficulty,
      estimatedMinutes: enriched.estimatedMinutes,
      bananaCost: enriched.bananaCost,
      systemInstruction: enriched.systemInstruction,
      successCriteria: enriched.successCriteria,
      maxTurns: enriched.maxTurns,
      vocabDrill: enriched.vocabDrill,
    );
  }
}

class VocabDrillWordModel extends VocabDrillWord {
  const VocabDrillWordModel({
    required super.word,
    required super.pronunciation,
    required super.meaningTh,
    super.expectedSentences = const [],
  });

  factory VocabDrillWordModel.fromJson(Map<String, dynamic> json) {
    final rawExpected = json['expectedSentences'] as List<dynamic>? ?? const [];
    return VocabDrillWordModel(
      word: json['word'] as String,
      pronunciation: json['pronunciation'] as String,
      meaningTh: json['meaningTh'] as String,
      expectedSentences: rawExpected
          .map((e) => '$e'.trim())
          .where((e) => e.isNotEmpty)
          .toList(growable: false),
    );
  }
}

class TurnExchangeResponseModel extends TurnExchangeResponse {
  const TurnExchangeResponseModel({
    required super.aiResponse,
    super.ttsText,
    super.ttsInstruction,
    required super.textTh,
    super.audioUrl,
    super.praiseAudioUrl,
    super.audioBase64,
    super.contentType,
    required super.isTaskComplete,
    required super.updatedCheckpoints,
    required super.feedbackHints,
    required super.currentTurn,
    super.progressTurn,
    super.progressMax,
    super.progressScores,
    super.expectsUserSpeech,
    super.expectedSpeech,
    super.scene,
    super.emojiSpeak,
    super.emojiSpeakSet,
    super.emojiChoice,
    super.guidedSpeaking,
    super.roleplayIntro,
    super.roleplayNpc,
    super.assessmentTier,
    super.aiDebug,
    super.visual,
    super.canSkip,
    super.hideNpcTranscript,
    super.placementResultLabel,
    super.placementResult,
    super.placementDebug,
  });

  factory TurnExchangeResponseModel.fromJson(Map<String, dynamic> json) {
    final hints = json['feedbackHints'] as Map<String, dynamic>? ?? {};
    final checkpoints =
        (json['updatedCheckpoints'] as Map<String, dynamic>?) ?? const {};
    final expectedRaw = (json['expectedSpeech'] as String?)?.trim();
    final progressTurnRaw = json['progressTurn'];
    final progressMaxRaw = json['progressMax'];
    return TurnExchangeResponseModel(
      aiResponse: json['aiResponse'] as String,
      ttsText: _optionalNonEmptyString(json['ttsText']),
      ttsInstruction: _optionalNonEmptyString(json['ttsInstruction']),
      textTh: json['textTh'] as String? ?? '',
      audioUrl: _optionalNonEmptyString(json['audioUrl']),
      praiseAudioUrl: _optionalNonEmptyString(json['praiseAudioUrl']),
      audioBase64: json['audioBase64'] as String?,
      contentType: json['contentType'] as String?,
      isTaskComplete: json['isTaskComplete'] as bool? ?? false,
      updatedCheckpoints: checkpoints.map(
        (key, value) => MapEntry(key, value as bool),
      ),
      feedbackHints: FeedbackHints(
        grammarTip: hints['grammarTip'] as String?,
        mispronouncedWords: (hints['mispronouncedWords'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            const [],
      ),
      currentTurn: json['currentTurn'] as int? ?? 0,
      progressTurn: progressTurnRaw is int
          ? progressTurnRaw
          : (progressTurnRaw is num ? progressTurnRaw.toInt() : null),
      progressMax: progressMaxRaw is int
          ? progressMaxRaw
          : (progressMaxRaw is num ? progressMaxRaw.toInt() : null),
      progressScores: _parseProgressScores(json['progressScores']),
      expectsUserSpeech: json['expectsUserSpeech'] as bool? ?? true,
      expectedSpeech:
          expectedRaw != null && expectedRaw.isNotEmpty ? expectedRaw : null,
      scene: _parseLessonScene(json['scene']),
      emojiSpeak: _parseEmojiSpeak(json['emojiSpeak']),
      emojiSpeakSet: _parseEmojiSpeakSet(json['emojiSpeakSet']),
      emojiChoice: _parseEmojiChoice(json['emojiChoice']),
      guidedSpeaking: _parseGuidedSpeaking(json['guidedSpeaking']),
      roleplayIntro: _parseRoleplayIntro(json['roleplayIntro']),
      roleplayNpc: _parseRoleplayNpc(json['roleplayNpc']),
      assessmentTier: json['assessmentTier'] as String?,
      aiDebug: AiDebugModel.fromJson(json['aiDebug']),
      visual: _parseTurnVisual(json['visual']),
      canSkip: json['canSkip'] == true,
      hideNpcTranscript: json['hideNpcTranscript'] == true,
      placementResultLabel:
          (json['placementResult'] as Map<String, dynamic>?)?['resultLabel']
              as String?,
      placementResult: json['placementResult'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(
              json['placementResult'] as Map<String, dynamic>,
            )
          : null,
      placementDebug: json['placementDebug'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(
              json['placementDebug'] as Map<String, dynamic>,
            )
          : null,
    );
  }
}

class InteractiveScenarioConfigModel extends InteractiveScenarioConfig {
  const InteractiveScenarioConfigModel({
    required super.id,
    required super.mode,
    required super.teacher,
    required super.titleEn,
    required super.titleTh,
    required super.goalsTh,
    required super.goalsEn,
    required super.goalHints,
    required super.successCriteria,
    super.imageUrls,
    super.hasIntroBeat,
  });

  factory InteractiveScenarioConfigModel.fromJson(Map<String, dynamic> json) {
    final teacher = json['teacher'] as String? ?? 'john';
    final goalsThRaw = json['goalsTh'] as List<dynamic>? ?? const [];
    final goalsEnRaw = json['goalsEn'] as List<dynamic>? ?? const [];
    final hintsRaw = json['goalHints'] as List<dynamic>? ?? const [];
    final goalHints = <SimulationGoalHint>[];
    for (final item in hintsRaw) {
      if (item is Map<String, dynamic>) {
        goalHints.add(SimulationGoalHint.fromJson(item));
      }
    }
    final goalsTh = goalsThRaw.map((e) => e.toString()).toList(growable: false);
    final goalsEn = goalsEnRaw.map((e) => e.toString()).toList(growable: false);
    return InteractiveScenarioConfigModel(
      id: json['id'] as String,
      mode: json['mode'] as String? ?? 'practice',
      teacher: teacher,
      titleEn: json['titleEn'] as String? ?? '',
      titleTh: json['titleTh'] as String? ?? '',
      goalsTh: goalsTh,
      goalsEn: goalsEn.isNotEmpty ? goalsEn : goalsTh,
      goalHints: goalHints,
      successCriteria: const [],
      imageUrls: (json['imageUrls'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .where((e) => e.isNotEmpty)
          .toList(growable: false),
      // Older APIs omit the flag; only John's interviews open ungraded.
      hasIntroBeat: json['hasIntroBeat'] as bool? ?? teacher == 'john',
    );
  }
}

class StartInteractiveScenarioResultModel
    extends StartInteractiveScenarioResult {
  const StartInteractiveScenarioResultModel({
    required super.session,
    required super.scenario,
    required super.opening,
  });

  factory StartInteractiveScenarioResultModel.fromJson(
    Map<String, dynamic> json,
  ) {
    final opening = TurnExchangeResponseModel.fromJson(
      json['opening'] as Map<String, dynamic>,
    );
    final scenarioRaw = InteractiveScenarioConfigModel.fromJson(
      json['scenario'] as Map<String, dynamic>,
    );
    final checkpointKeys =
        opening.updatedCheckpoints.keys.toList(growable: false);
    final scenario = InteractiveScenarioConfigModel(
      id: scenarioRaw.id,
      mode: scenarioRaw.mode,
      teacher: scenarioRaw.teacher,
      titleEn: scenarioRaw.titleEn,
      titleTh: scenarioRaw.titleTh,
      goalsTh: scenarioRaw.goalsTh,
      goalsEn: scenarioRaw.goalsEn,
      goalHints: scenarioRaw.goalHints,
      successCriteria: checkpointKeys.isNotEmpty
          ? checkpointKeys
          : scenarioRaw.successCriteria,
      imageUrls: scenarioRaw.imageUrls,
      hasIntroBeat: scenarioRaw.hasIntroBeat,
    );
    return StartInteractiveScenarioResultModel(
      session: ConversationSessionModel.fromJson(
        json['session'] as Map<String, dynamic>,
      ),
      scenario: scenario,
      opening: opening,
    );
  }
}

class AiDebugModel extends AiDebug {
  const AiDebugModel({
    required super.source,
    required super.geminiMs,
    required super.geminiAttempts,
    super.model,
    super.thoughtTokens,
    super.handlerMs,
  });

  static AiDebug? fromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final thoughtRaw = raw['thoughtTokens'];
    final handlerRaw = raw['handlerMs'];
    return AiDebugModel(
      source: raw['source'] as String? ?? 'gemini',
      geminiMs: (raw['geminiMs'] as num?)?.toInt() ?? 0,
      geminiAttempts: (raw['geminiAttempts'] as num?)?.toInt() ?? 0,
      model: raw['model'] as String?,
      thoughtTokens: thoughtRaw is num ? thoughtRaw.toInt() : null,
      handlerMs: handlerRaw is num ? handlerRaw.toInt() : null,
    );
  }
}

List<EmojiSpeakPrompt>? _parseEmojiSpeakSet(Object? raw) {
  if (raw is! List || raw.isEmpty) return null;
  final items = <EmojiSpeakPrompt>[];
  for (final item in raw) {
    final parsed = _parseEmojiSpeak(item);
    if (parsed != null) items.add(parsed);
  }
  return items.isEmpty ? null : items;
}

EmojiSpeakPrompt? _parseEmojiSpeak(Object? raw) {
  if (raw is! Map<String, dynamic>) return null;
  final emoji = (raw['emoji'] as String?)?.trim() ?? '';
  final answer = (raw['answer'] as String?)?.trim() ?? '';
  if (emoji.isEmpty || answer.isEmpty) return null;
  final hint = (raw['hint'] as String?)?.trim();
  final indexRaw = raw['index'];
  final totalRaw = raw['total'];
  final index = indexRaw is int
      ? indexRaw
      : (indexRaw is num ? indexRaw.toInt() : int.tryParse('$indexRaw'));
  final total = totalRaw is int
      ? totalRaw
      : (totalRaw is num ? totalRaw.toInt() : int.tryParse('$totalRaw'));
  return EmojiSpeakPrompt(
    emoji: emoji,
    answer: answer,
    hint: hint != null && hint.isNotEmpty ? hint : null,
    index: index != null && index > 0 ? index : null,
    total: total != null && total > 0 ? total : null,
  );
}

EmojiChoicePrompt? _parseEmojiChoice(Object? raw) {
  if (raw is! Map<String, dynamic>) return null;
  final optionsRaw = raw['options'];
  if (optionsRaw is! List || optionsRaw.isEmpty) return null;
  final options = <EmojiChoiceOption>[];
  for (final item in optionsRaw) {
    if (item is! Map<String, dynamic>) continue;
    final emoji = (item['emoji'] as String?)?.trim() ?? '';
    final speak = (item['speak'] as String?)?.trim() ?? '';
    if (emoji.isEmpty || speak.isEmpty) continue;
    final label = (item['label'] as String?)?.trim();
    options.add(
      EmojiChoiceOption(
        emoji: emoji,
        speak: speak,
        label: label != null && label.isNotEmpty ? label : null,
      ),
    );
  }
  if (options.isEmpty) return null;
  return EmojiChoicePrompt(options: options);
}

GuidedSpeakingPrompt? _parseGuidedSpeaking(Object? raw) {
  if (raw is! Map<String, dynamic>) return null;
  final stem = (raw['stem'] as String?)?.trim() ?? '';

  final parsedOptions = <EmojiChoiceOption>[];
  final rawOptions = raw['options'];
  if (rawOptions is List) {
    for (final item in rawOptions) {
      if (item is! Map) continue;
      final map = Map<String, dynamic>.from(item);
      final emoji = (map['emoji'] as String?)?.trim() ?? '';
      final speak = (map['speak'] as String?)?.trim() ?? '';
      if (emoji.isEmpty || speak.isEmpty) continue;
      final label = (map['label'] as String?)?.trim();
      parsedOptions.add(
        EmojiChoiceOption(
          emoji: emoji,
          speak: speak,
          label: label != null && label.isNotEmpty ? label : null,
        ),
      );
    }
  }

  if (parsedOptions.length >= 2) {
    // Multi-card boards still require a stem scaffold.
    if (stem.isEmpty) return null;
    final first = parsedOptions.first;
    return GuidedSpeakingPrompt(
      stem: stem,
      emoji: first.emoji,
      speak: first.speak,
      label: first.label,
      options: parsedOptions,
    );
  }

  final emoji = (raw['emoji'] as String?)?.trim() ?? '';
  final speak = (raw['speak'] as String?)?.trim() ?? '';
  if (emoji.isEmpty || speak.isEmpty) return null;
  final label = (raw['label'] as String?)?.trim();
  // Single hint may omit stem (e.g. Home Mini Quiz).
  return GuidedSpeakingPrompt(
    stem: stem,
    emoji: emoji,
    speak: speak,
    label: label != null && label.isNotEmpty ? label : null,
  );
}

RoleplayIntroPrompt? _parseRoleplayIntro(Object? raw) {
  if (raw is! Map<String, dynamic>) return null;
  final subtitle = (raw['subtitle'] as String?)?.trim() ?? '';
  final npcEmoji = (raw['npcEmoji'] as String?)?.trim() ?? '';
  final npcLabel = (raw['npcLabel'] as String?)?.trim() ?? '';
  if (subtitle.isEmpty || npcEmoji.isEmpty || npcLabel.isEmpty) return null;
  final npcName = (raw['npcName'] as String?)?.trim();
  final userLabel = (raw['userLabel'] as String?)?.trim();
  return RoleplayIntroPrompt(
    subtitle: subtitle,
    npcEmoji: npcEmoji,
    npcLabel: npcLabel,
    npcName: npcName != null && npcName.isNotEmpty ? npcName : null,
    userLabel: userLabel != null && userLabel.isNotEmpty ? userLabel : null,
  );
}

String? _optionalNonEmptyString(Object? raw) {
  if (raw is! String) return null;
  final trimmed = raw.trim();
  return trimmed.isEmpty ? null : trimmed;
}

List<int?>? _parseProgressScores(Object? raw) {
  if (raw is! List) return null;
  return [
    for (final item in raw)
      item == null
          ? null
          : item is int
              ? item
              : item is num
                  ? item.toInt()
                  : int.tryParse('$item'),
  ];
}

RoleplayNpcPrompt? _parseRoleplayNpc(Object? raw) {
  if (raw is! Map<String, dynamic>) return null;
  final emoji = (raw['emoji'] as String?)?.trim() ?? '';
  final name = (raw['name'] as String?)?.trim() ?? '';
  if (emoji.isEmpty || name.isEmpty) return null;
  final objective = (raw['objective'] as String?)?.trim();
  return RoleplayNpcPrompt(
    emoji: emoji,
    name: name,
    objective: objective != null && objective.isNotEmpty ? objective : null,
  );
}

LessonScene? _parseLessonScene(Object? raw) {
  if (raw is! Map<String, dynamic>) return null;
  final linesRaw = raw['lines'];
  if (linesRaw is! List || linesRaw.isEmpty) return null;
  final lines = <LessonSceneLine>[];
  for (final item in linesRaw) {
    if (item is! Map<String, dynamic>) continue;
    final textEn = (item['textEn'] as String?)?.trim() ?? '';
    if (textEn.isEmpty) continue;
    lines.add(
      LessonSceneLine(
        speaker: (item['speaker'] as String?)?.trim().isNotEmpty == true
            ? (item['speaker'] as String).trim()
            : 'Speaker',
        role: (item['role'] as String?) == 'teacher' ? 'teacher' : 'npc',
        textEn: textEn,
        textTh: (item['textTh'] as String?)?.trim(),
        voice: (item['voice'] as String?)?.trim(),
      ),
    );
  }
  if (lines.isEmpty) return null;
  final title = (raw['title'] as String?)?.trim();
  return LessonScene(
    title: title?.isNotEmpty == true ? title : null,
    lines: lines,
  );
}

class StartSimulationResultModel extends StartSimulationResult {
  const StartSimulationResultModel({
    required super.session,
    required super.simulation,
    required super.opening,
  });

  factory StartSimulationResultModel.fromJson(Map<String, dynamic> json) {
    return StartSimulationResultModel(
      session: ConversationSessionModel.fromJson(
        json['session'] as Map<String, dynamic>,
      ),
      simulation: SimulationConfigModel.fromJson(
        json['simulation'] as Map<String, dynamic>,
      ),
      opening: TurnExchangeResponseModel.fromJson(
        json['opening'] as Map<String, dynamic>,
      ),
    );
  }
}

class StartTrainingResultModel extends StartTrainingResult {
  const StartTrainingResultModel({
    required super.session,
    required super.opening,
  });

  factory StartTrainingResultModel.fromJson(Map<String, dynamic> json) {
    return StartTrainingResultModel(
      session: ConversationSessionModel.fromJson(
        json['session'] as Map<String, dynamic>,
      ),
      opening: TurnExchangeResponseModel.fromJson(
        json['opening'] as Map<String, dynamic>,
      ),
    );
  }
}

class ChatTurnModel extends ChatTurn {
  const ChatTurnModel({
    required super.speaker,
    required super.textEn,
    super.ttsText,
    super.ttsInstruction,
    super.textTh,
    super.audioUrl,
    super.praiseAudioUrl,
    super.originalTextEn,
    super.feedback,
    super.suggestionDebug,
    super.aiDebug,
    super.hideNpcTranscript,
  });

  factory ChatTurnModel.fromJson(Map<String, dynamic> json) {
    final feedbackJson = json['feedback'] as Map<String, dynamic>?;
    final debugJson = json['suggestionDebug'] as Map<String, dynamic>?;
    return ChatTurnModel(
      speaker: ChatSpeaker.values.byName(json['speaker'] as String),
      textEn: json['textEn'] as String,
      ttsText: _optionalNonEmptyString(json['ttsText']),
      ttsInstruction: _optionalNonEmptyString(json['ttsInstruction']),
      textTh: json['textTh'] as String?,
      audioUrl: json['audioUrl'] as String?,
      praiseAudioUrl: _optionalNonEmptyString(json['praiseAudioUrl']),
      originalTextEn: json['originalTextEn'] as String?,
      feedback: feedbackJson == null
          ? null
          : TurnFeedbackModel.fromJson(feedbackJson),
      suggestionDebug: debugJson == null
          ? null
          : FreeTalkSuggestionDebugModel.fromJson(debugJson),
      aiDebug: AiDebugModel.fromJson(json['aiDebug']),
      hideNpcTranscript: json['hideNpcTranscript'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'speaker': speaker.name,
        'textEn': textEn,
        'textTh': textTh,
        'audioUrl': audioUrl,
        'praiseAudioUrl': praiseAudioUrl,
        if (originalTextEn != null) 'originalTextEn': originalTextEn,
        if (feedback != null)
          'feedback': {
            'status': switch (feedback!.status) {
              TurnFeedbackStatus.great => 'great',
              TurnFeedbackStatus.good => 'good',
              TurnFeedbackStatus.needsImprovement => 'needs_improvement',
            },
            'headlineTh': feedback!.headlineTh,
            'detailTh': feedback!.detailTh,
            'suggestionEn': feedback!.suggestionEn,
            'suggestionReasonTh': feedback!.suggestionReasonTh,
          },
      };
}

class FreeTalkSuggestionDebugModel extends FreeTalkSuggestionDebug {
  const FreeTalkSuggestionDebugModel({
    required super.languageLevel,
    required super.grammarDamage,
    required super.naturalnessDamage,
    required super.issueNote,
    required super.hasSoftRecast,
    required super.grammar,
    required super.naturalness,
    required super.applied,
    required super.appliedKind,
  });

  factory FreeTalkSuggestionDebugModel.fromJson(Map<String, dynamic> json) {
    return FreeTalkSuggestionDebugModel(
      languageLevel: json['languageLevel'] as String? ?? 'balanced',
      grammarDamage: json['grammarDamage'] as String? ?? 'none',
      naturalnessDamage: json['naturalnessDamage'] as String? ?? 'none',
      issueNote: json['issueNote'] as String? ?? '',
      hasSoftRecast: json['hasSoftRecast'] as bool? ?? false,
      grammar: FreeTalkSuggestionChannelDebugModel.fromJson(
        json['grammar'] as Map<String, dynamic>? ?? const {},
      ),
      naturalness: FreeTalkSuggestionChannelDebugModel.fromJson(
        json['naturalness'] as Map<String, dynamic>? ?? const {},
      ),
      applied: json['applied'] as bool? ?? false,
      appliedKind: json['appliedKind'] as String?,
    );
  }
}

class FreeTalkSuggestionChannelDebugModel
    extends FreeTalkSuggestionChannelDebug {
  const FreeTalkSuggestionChannelDebugModel({
    required super.damage,
    required super.eligible,
    required super.chance,
    required super.roll,
    required super.rollPassed,
    required super.passed,
    required super.used,
    required super.max,
    required super.skipReason,
  });

  factory FreeTalkSuggestionChannelDebugModel.fromJson(
    Map<String, dynamic> json,
  ) {
    double? asDouble(Object? value) {
      if (value is num) return value.toDouble();
      return null;
    }

    return FreeTalkSuggestionChannelDebugModel(
      damage: json['damage'] as String? ?? 'none',
      eligible: json['eligible'] as bool? ?? false,
      chance: asDouble(json['chance']),
      roll: asDouble(json['roll']),
      rollPassed: json['rollPassed'] as bool? ?? false,
      passed: json['passed'] as bool? ?? false,
      used: (json['used'] as num?)?.toInt() ?? 0,
      max: (json['max'] as num?)?.toInt() ?? 0,
      skipReason: json['skipReason'] as String?,
    );
  }
}

class TurnFeedbackModel extends TurnFeedback {
  const TurnFeedbackModel({
    required super.status,
    required super.headlineTh,
    super.detailTh,
    super.suggestionEn,
    super.suggestionReasonTh,
  });

  factory TurnFeedbackModel.fromJson(Map<String, dynamic> json) {
    return TurnFeedbackModel(
      status: _parseTurnFeedbackStatus(json['status'] as String?),
      headlineTh: json['headlineTh'] as String? ?? '',
      detailTh: json['detailTh'] as String?,
      suggestionEn: json['suggestionEn'] as String?,
      suggestionReasonTh: json['suggestionReasonTh'] as String?,
    );
  }
}

TurnFeedbackStatus _parseTurnFeedbackStatus(String? raw) {
  switch (raw) {
    case 'great':
      return TurnFeedbackStatus.great;
    case 'needs_improvement':
      return TurnFeedbackStatus.needsImprovement;
    case 'good':
    default:
      return TurnFeedbackStatus.good;
  }
}

class HintOptionModel extends HintOption {
  const HintOptionModel({
    required super.id,
    required super.label,
    required super.sentenceEn,
    super.pronunciation,
  });

  factory HintOptionModel.fromJson(Map<String, dynamic> json) {
    return HintOptionModel(
      id: json['id'] as String,
      label: json['label'] as String,
      sentenceEn: json['sentenceEn'] as String,
      pronunciation: json['pronunciation'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'sentenceEn': sentenceEn,
        'pronunciation': pronunciation,
      };
}

class VocabItemModel extends VocabItem {
  const VocabItemModel({
    required super.word,
    required super.meaningTh,
    required super.exampleEn,
    super.isSaved,
  });

  factory VocabItemModel.fromJson(Map<String, dynamic> json) {
    return VocabItemModel(
      word: json['word'] as String,
      meaningTh: json['meaningTh'] as String,
      exampleEn: json['exampleEn'] as String,
      isSaved: json['isSaved'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'word': word,
        'meaningTh': meaningTh,
        'exampleEn': exampleEn,
        'isSaved': isSaved,
      };
}

class MissionResultModel extends MissionResult {
  const MissionResultModel({
    required super.sessionId,
    required super.feedbackEn,
    required super.feedbackTh,
    required super.grammarTip,
    required super.vocab,
    required super.duration,
    super.topicId,
    super.missionTitleTh,
    super.overallScore,
    super.scoreLabel,
    super.starRating,
    super.goldBananasEarned,
    super.bestSentenceEn,
    super.bestSentenceNoteTh,
    super.grammarTipTh,
    super.pronunciationIssues,
    super.rewards,
    super.simulationId,
    super.seriesId,
    super.seriesTitleEn,
    super.seriesTitleTh,
    super.completedAt,
    super.turns,
    super.newAchievements,
    super.speakingSkills,
    super.turnFeedback,
  });

  factory MissionResultModel.fromJson(Map<String, dynamic> json) {
    final rewardsJson = json['rewards'] as Map<String, dynamic>?;
    final completedAtRaw = json['completedAt'] as String?;
    final score = json['overallScore'] as int? ?? 92;
    return MissionResultModel(
      sessionId: json['sessionId'] as String,
      feedbackEn: json['feedbackEn'] as String,
      feedbackTh: json['feedbackTh'] as String,
      grammarTip: json['grammarTip'] as String,
      grammarTipTh: json['grammarTipTh'] as String? ?? '',
      vocab: (json['vocab'] as List<dynamic>)
          .map((e) => VocabItemModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      duration: Duration(seconds: json['durationSeconds'] as int),
      topicId: json['topicId'] as String? ?? 'coffee',
      missionTitleTh:
          json['missionTitleTh'] as String? ?? 'สั่งกาแฟแก้วแรกที่นิวยอร์ก',
      overallScore: score,
      scoreLabel: json['scoreLabel'] as String? ?? 'Excellent',
      starRating: json['starRating'] as int? ?? _starsFromScore(score),
      goldBananasEarned: json['goldBananasEarned'] as int? ?? 1,
      bestSentenceEn: json['bestSentenceEn'] as String? ?? '',
      bestSentenceNoteTh: json['bestSentenceNoteTh'] as String? ?? '',
      pronunciationIssues: (json['pronunciationIssues'] as List<dynamic>?)
              ?.map(
                (e) => PronunciationIssue(
                  word: e['word'] as String,
                  scorePercent: e['scorePercent'] as int,
                ),
              )
              .toList() ??
          const [],
      rewards: rewardsJson == null
          ? null
          : SessionRewardSummaryModel.fromJson(rewardsJson),
      simulationId:
          json['simulationId'] as String? ?? json['topicId'] as String?,
      seriesId: json['seriesId'] as String?,
      seriesTitleEn: json['seriesTitleEn'] as String?,
      seriesTitleTh: json['seriesTitleTh'] as String?,
      completedAt:
          completedAtRaw != null ? DateTime.tryParse(completedAtRaw) : null,
      turns: (json['turns'] as List<dynamic>?)
              ?.map(
                (e) => ChatTurnModel.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          const [],
      newAchievements: _newAchievementsFromJson(
        json['newAchievements'] as List<dynamic>?,
      ),
      speakingSkills: _speakingSkillsFromJson(
        json['speakingSkills'] as Map<String, dynamic>?,
      ),
      turnFeedback: (json['turnFeedback'] as List<dynamic>?)
              ?.map(
                (e) => TurnFeedbackModel.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          const [],
    );
  }
}

SpeakingSkills? _speakingSkillsFromJson(Map<String, dynamic>? json) {
  if (json == null) return null;
  double score(String key) => (json[key] as num?)?.toDouble() ?? 0;
  return SpeakingSkills(
    pronunciation: score('pronunciation'),
    fluency: score('fluency'),
    confidence: score('confidence'),
    vocabulary: score('vocabulary'),
    grammar: score('grammar'),
  );
}

/// Badges a finished session reported as unlocked. The documented payload for
/// these carries only the identity fields, so the unlocked flag is asserted
/// here instead of being read from JSON that may not include it.
List<Achievement> newAchievementsFromJson(List<dynamic>? raw) =>
    _newAchievementsFromJson(raw);

List<Achievement> _newAchievementsFromJson(List<dynamic>? raw) {
  return (raw ?? const [])
      .whereType<Map<String, dynamic>>()
      .map((e) => AchievementModel.fromJson({...e, 'isUnlocked': true}))
      .toList();
}

int _starsFromScore(int score) {
  if (score >= 90) return 5;
  if (score >= 70) return 4;
  if (score >= 50) return 3;
  return 2;
}

class ActivityItemModel extends ActivityItem {
  const ActivityItemModel({
    required super.sessionId,
    required super.simulationId,
    required super.seriesId,
    required super.seriesTitleEn,
    required super.seriesTitleTh,
    required super.titleEn,
    required super.titleTh,
    required super.coverImage,
    required super.completedAt,
    required super.overallScore,
    required super.scoreLabel,
    required super.starRating,
    required super.xpEarned,
    required super.seedsEarned,
    super.hasDetails,
  });

  factory ActivityItemModel.fromJson(Map<String, dynamic> json) {
    final scoreLabel = json['scoreLabel'] as String? ?? '';
    final hasDetails = json['hasDetails'] as bool? ?? scoreLabel.isNotEmpty;
    final score = hasDetails ? (json['overallScore'] as int? ?? 0) : 0;
    return ActivityItemModel(
      sessionId: json['sessionId'] as String,
      simulationId: json['simulationId'] as String,
      seriesId: json['seriesId'] as String,
      seriesTitleEn: json['seriesTitleEn'] as String? ?? '',
      seriesTitleTh: json['seriesTitleTh'] as String? ?? '',
      titleEn: json['titleEn'] as String? ?? '',
      titleTh: json['titleTh'] as String? ?? '',
      coverImage: json['coverImage'] as String? ?? '',
      completedAt: DateTime.parse(json['completedAt'] as String),
      overallScore: score,
      scoreLabel: hasDetails ? scoreLabel : '',
      starRating: hasDetails
          ? (json['starRating'] as int? ?? _starsFromScore(score))
          : 0,
      xpEarned: hasDetails ? (json['xpEarned'] as int? ?? 0) : 0,
      seedsEarned: hasDetails ? (json['seedsEarned'] as int? ?? 0) : 0,
      hasDetails: hasDetails,
    );
  }
}

class ActivityListPageModel extends ActivityListPage {
  const ActivityListPageModel({
    required super.items,
    super.nextCursor,
  });

  factory ActivityListPageModel.fromJson(Map<String, dynamic> json) {
    return ActivityListPageModel(
      items: (json['items'] as List<dynamic>? ?? [])
          .map((e) => ActivityItemModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      nextCursor: json['nextCursor'] as String?,
    );
  }
}

class AppNotificationModel extends AppNotification {
  const AppNotificationModel({
    required super.id,
    required super.type,
    required super.title,
    required super.body,
    required super.sentAt,
    super.readAt,
    super.route,
    super.data,
  });

  factory AppNotificationModel.fromJson(Map<String, dynamic> json) {
    final raw = json['data'];
    final data = <String, String>{};
    if (raw is Map) {
      raw.forEach((key, value) {
        if (value != null) data['$key'] = '$value';
      });
    }
    return AppNotificationModel(
      id: json['id'] as String,
      type: json['type'] as String? ?? '',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      sentAt: DateTime.parse(json['sentAt'] as String).toLocal(),
      readAt: json['readAt'] == null
          ? null
          : DateTime.parse(json['readAt'] as String).toLocal(),
      route: data['route'],
      data: data.isEmpty ? null : data,
    );
  }
}

class NotificationListPageModel extends NotificationListPage {
  const NotificationListPageModel({
    required super.items,
    required super.unreadCount,
    super.nextCursor,
  });

  factory NotificationListPageModel.fromJson(Map<String, dynamic> json) {
    return NotificationListPageModel(
      items: (json['items'] as List<dynamic>? ?? [])
          .map((e) => AppNotificationModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      unreadCount: json['unreadCount'] as int? ?? 0,
      nextCursor: json['nextCursor'] as String?,
    );
  }
}

class SessionRewardSummaryModel extends SessionRewardSummary {
  const SessionRewardSummaryModel({
    required super.xpEarned,
    required super.seedsEarned,
    required super.ratingLabel,
    required super.streakDays,
    required super.previousStreakDays,
    required super.balances,
    required super.isDailyMission,
    super.streakBonus,
    super.streakIncreased,
  });

  factory SessionRewardSummaryModel.fromJson(Map<String, dynamic> json) {
    final balances = json['balances'] as Map<String, dynamic>? ?? {};
    final streakBonusJson = json['streakBonus'] as Map<String, dynamic>?;
    return SessionRewardSummaryModel(
      xpEarned: json['xpEarned'] as int? ?? 0,
      seedsEarned: json['seedsEarned'] as int? ?? 0,
      ratingLabel: json['ratingLabel'] as String? ?? '',
      streakDays: json['streakDays'] as int? ?? 0,
      previousStreakDays: json['previousStreakDays'] as int? ?? 0,
      isDailyMission: json['isDailyMission'] as bool? ?? false,
      streakIncreased: json['streakIncreased'] as bool?,
      balances: RewardBalances(
        bananas: balances['bananas'] as int? ?? 0,
        xp: balances['xp'] as int? ?? 0,
        seeds: balances['seeds'] as int? ?? 0,
      ),
      streakBonus: streakBonusJson == null
          ? null
          : StreakBonus(
              days: streakBonusJson['days'] as int? ?? 0,
              seedsEarned: streakBonusJson['seedsEarned'] as int? ?? 0,
            ),
    );
  }
}

class SeriesMissionProgressModel extends SeriesMissionProgress {
  const SeriesMissionProgressModel({
    required super.simulationId,
    required super.order,
    required super.isCompleted,
  });

  factory SeriesMissionProgressModel.fromJson(Map<String, dynamic> json) {
    return SeriesMissionProgressModel(
      simulationId: json['simulationId'] as String,
      order: json['order'] as int,
      isCompleted: json['isCompleted'] as bool? ?? false,
    );
  }
}

class SeriesModel extends Series {
  const SeriesModel({
    required super.seriesId,
    required super.titleEn,
    required super.titleTh,
    required super.subtitleTh,
    required super.order,
    required super.coverImage,
    required super.isUnlocked,
    required super.isCompleted,
    required super.completedMissions,
    required super.totalMissions,
    required super.currentSimulationId,
    required super.missions,
  });

  factory SeriesModel.fromJson(Map<String, dynamic> json) {
    return SeriesModel(
      seriesId: json['seriesId'] as String,
      titleEn: json['titleEn'] as String,
      titleTh: json['titleTh'] as String,
      subtitleTh: json['subtitleTh'] as String,
      order: json['order'] as int,
      coverImage: json['coverImage'] as String,
      isUnlocked: json['isUnlocked'] as bool? ?? false,
      isCompleted: json['isCompleted'] as bool? ?? false,
      completedMissions: json['completedMissions'] as int? ?? 0,
      totalMissions: json['totalMissions'] as int? ?? 0,
      currentSimulationId: json['currentSimulationId'] as String?,
      missions: (json['missions'] as List<dynamic>?)
              ?.map((e) => SeriesMissionProgressModel.fromJson(
                    e as Map<String, dynamic>,
                  ))
              .toList() ??
          const [],
    );
  }
}

class IntroReportModel extends IntroReport {
  const IntroReportModel({
    required super.sessionId,
    required super.userName,
    required super.levelTitle,
    required super.levelEmoji,
    required super.summaryTh,
    required super.pronunciationScore,
    required super.confidenceScore,
    required super.listeningScore,
  });

  factory IntroReportModel.fromJson(Map<String, dynamic> json) {
    return IntroReportModel(
      sessionId: json['sessionId'] as String,
      userName: json['userName'] as String,
      levelTitle: json['levelTitle'] as String,
      levelEmoji: json['levelEmoji'] as String,
      summaryTh: json['summaryTh'] as String,
      pronunciationScore: json['pronunciationScore'] as int,
      confidenceScore: json['confidenceScore'] as int,
      listeningScore: json['listeningScore'] as int,
    );
  }
}

LessonProgressStatus _lessonProgressStatusFromJson(String? raw) {
  switch (raw) {
    case 'completed':
      return LessonProgressStatus.completed;
    case 'in_progress':
      return LessonProgressStatus.inProgress;
    case 'locked':
      return LessonProgressStatus.locked;
    case 'available':
    default:
      return LessonProgressStatus.available;
  }
}

class LessonProgressItemModel extends LessonProgressItem {
  const LessonProgressItemModel({
    required super.lessonId,
    required super.order,
    required super.titleEn,
    required super.titleTh,
    required super.estimatedMinutesMin,
    required super.estimatedMinutesMax,
    required super.status,
    required super.isPlayable,
    super.bananaCost,
  });

  factory LessonProgressItemModel.fromJson(Map<String, dynamic> json) {
    return LessonProgressItemModel(
      lessonId: json['lessonId'] as String,
      order: json['order'] as int? ?? 0,
      titleEn: json['titleEn'] as String? ?? '',
      titleTh: json['titleTh'] as String? ?? '',
      estimatedMinutesMin: json['estimatedMinutesMin'] as int? ?? 5,
      estimatedMinutesMax: json['estimatedMinutesMax'] as int? ?? 5,
      status: _lessonProgressStatusFromJson(json['status'] as String?),
      isPlayable: json['isPlayable'] as bool? ?? true,
      bananaCost: json['bananaCost'] as int?,
    );
  }
}

class LessonProgressModel extends LessonProgress {
  const LessonProgressModel({
    required super.bananaCost,
    required super.lessonReward,
    super.reviewReward,
    required super.completedCount,
    required super.totalPlayable,
    required super.currentLessonId,
    super.lastStudiedLessonId,
    required super.lessons,
  });

  factory LessonProgressModel.fromJson(Map<String, dynamic> json) {
    final rewardJson = json['lessonReward'] as Map<String, dynamic>? ?? {};
    final reviewJson = json['reviewReward'] as Map<String, dynamic>? ?? {};
    final lessonsJson = json['lessons'] as List<dynamic>? ?? [];
    return LessonProgressModel(
      bananaCost: json['bananaCost'] as int? ?? 1,
      lessonReward: LessonRewardInfo(
        xp: rewardJson['xp'] as int? ?? 20,
        seeds: rewardJson['seeds'] as int? ?? 10,
      ),
      reviewReward: LessonRewardInfo(
        xp: reviewJson['xp'] as int? ?? 5,
        seeds: reviewJson['seeds'] as int? ?? 2,
      ),
      completedCount: json['completedCount'] as int? ?? 0,
      totalPlayable: json['totalPlayable'] as int? ?? 0,
      currentLessonId: json['currentLessonId'] as String?,
      lastStudiedLessonId: json['lastStudiedLessonId'] as String?,
      lessons: lessonsJson
          .map(
            (item) => LessonProgressItemModel.fromJson(
              item as Map<String, dynamic>,
            ),
          )
          .toList(),
    );
  }
}

AchievementCategory _achievementCategoryFromJson(String? value) {
  switch (value) {
    case 'getting_started':
      return AchievementCategory.gettingStarted;
    case 'learning':
      return AchievementCategory.learning;
    case 'speaking':
      return AchievementCategory.speaking;
    case 'consistency':
      return AchievementCategory.consistency;
    case 'skill':
      return AchievementCategory.skill;
    case 'explorer':
      return AchievementCategory.explorer;
    default:
      return AchievementCategory.unknown;
  }
}

AchievementRarity _achievementRarityFromJson(String? value) {
  switch (value) {
    case 'common':
      return AchievementRarity.common;
    case 'rare':
      return AchievementRarity.rare;
    case 'epic':
      return AchievementRarity.epic;
    case 'legendary':
      return AchievementRarity.legendary;
    default:
      return AchievementRarity.unknown;
  }
}

class AchievementModel extends Achievement {
  const AchievementModel({
    required super.achievementId,
    required super.category,
    required super.rarity,
    required super.titleEn,
    required super.titleTh,
    required super.descriptionEn,
    required super.descriptionTh,
    required super.iconKey,
    required super.target,
    required super.progress,
    required super.isUnlocked,
    super.unlockedAt,
    super.isClaimed,
    super.claimedAt,
    super.reward,
  });

  factory AchievementModel.fromJson(Map<String, dynamic> json) {
    final unlockedRaw = json['unlockedAt'] as String?;
    final claimedRaw = json['claimedAt'] as String?;
    final rewardJson = json['reward'] as Map<String, dynamic>?;
    final achievementId = json['achievementId'] as String? ?? '';
    return AchievementModel(
      achievementId: achievementId,
      category: _achievementCategoryFromJson(json['category'] as String?),
      rarity: _achievementRarityFromJson(json['rarity'] as String?),
      titleEn: json['titleEn'] as String? ?? '',
      titleTh: json['titleTh'] as String? ?? '',
      descriptionEn: json['descriptionEn'] as String? ?? '',
      descriptionTh: json['descriptionTh'] as String? ?? '',
      iconKey: json['iconKey'] as String? ?? 'trophy',
      target: json['target'] as int? ?? 1,
      progress: json['progress'] as int? ?? 0,
      isUnlocked: json['isUnlocked'] as bool? ?? false,
      unlockedAt: unlockedRaw != null ? DateTime.tryParse(unlockedRaw) : null,
      isClaimed: json['isClaimed'] as bool? ?? false,
      claimedAt: claimedRaw != null ? DateTime.tryParse(claimedRaw) : null,
      reward: rewardJson != null
          ? AchievementRewardModel.fromJson(rewardJson)
          : rewardForAchievement(achievementId),
    );
  }
}

class AchievementRewardModel extends AchievementReward {
  const AchievementRewardModel({
    required super.seeds,
    required super.bananas,
    super.outfitId,
    super.outfitNameEn,
    super.outfitNameTh,
    super.outfitIconKey,
  });

  factory AchievementRewardModel.fromJson(Map<String, dynamic> json) {
    return AchievementRewardModel(
      seeds: json['seeds'] as int? ?? 0,
      bananas: json['bananas'] as int? ?? 0,
      outfitId: json['outfitId'] as String?,
      outfitNameEn: json['outfitNameEn'] as String?,
      outfitNameTh: json['outfitNameTh'] as String?,
      outfitIconKey: json['outfitIconKey'] as String?,
    );
  }
}

class AchievementsSummaryModel extends AchievementsSummary {
  const AchievementsSummaryModel({
    required super.unlockedCount,
    required super.totalCount,
    required super.items,
    super.claimableCount,
    super.newlyUnlocked,
  });

  factory AchievementsSummaryModel.fromJson(Map<String, dynamic> json) {
    final itemsJson = json['items'] as List<dynamic>? ?? [];
    final newlyJson = json['newlyUnlocked'] as List<dynamic>? ?? [];
    final items = itemsJson
        .map((e) => AchievementModel.fromJson(e as Map<String, dynamic>))
        .toList();
    return AchievementsSummaryModel(
      unlockedCount: json['unlockedCount'] as int? ?? 0,
      totalCount: json['totalCount'] as int? ?? items.length,
      claimableCount: json['claimableCount'] as int? ??
          items.where((item) => item.isClaimable).length,
      items: items,
      newlyUnlocked: newlyJson
          .map((e) => AchievementModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class LearningStatsModel extends LearningStats {
  const LearningStatsModel({
    required super.lessonsCompleted,
    required super.sentencesSpoken,
    required super.minutesPracticed,
    required super.longestStreakDays,
  });

  factory LearningStatsModel.fromJson(Map<String, dynamic> json) {
    return LearningStatsModel(
      lessonsCompleted: json['lessonsCompleted'] as int? ?? 0,
      sentencesSpoken: json['sentencesSpoken'] as int? ?? 0,
      minutesPracticed: json['minutesPracticed'] as int? ?? 0,
      longestStreakDays: json['longestStreakDays'] as int? ?? 0,
    );
  }
}

OutfitSlot _outfitSlotFromJson(String? raw) {
  switch (raw) {
    case 'head':
      return OutfitSlot.head;
    case 'body':
      return OutfitSlot.body;
    default:
      return OutfitSlot.accessory;
  }
}

class OutfitItemModel extends OutfitItem {
  const OutfitItemModel({
    required super.outfitId,
    required super.slot,
    required super.rarity,
    required super.nameEn,
    required super.nameTh,
    required super.descriptionEn,
    required super.descriptionTh,
    required super.iconKey,
    required super.isOwned,
    super.sourceAchievementId,
    super.acquiredAt,
  });

  factory OutfitItemModel.fromJson(Map<String, dynamic> json) {
    final acquiredRaw = json['acquiredAt'] as String?;
    return OutfitItemModel(
      outfitId: json['outfitId'] as String? ?? '',
      slot: _outfitSlotFromJson(json['slot'] as String?),
      rarity: _achievementRarityFromJson(json['rarity'] as String?),
      nameEn: json['nameEn'] as String? ?? '',
      nameTh: json['nameTh'] as String? ?? '',
      descriptionEn: json['descriptionEn'] as String? ?? '',
      descriptionTh: json['descriptionTh'] as String? ?? '',
      iconKey: json['iconKey'] as String? ?? 'shirt',
      isOwned: json['isOwned'] as bool? ?? false,
      sourceAchievementId: json['sourceAchievementId'] as String?,
      acquiredAt: acquiredRaw != null ? DateTime.tryParse(acquiredRaw) : null,
    );
  }
}

class OutfitCollectionModel extends OutfitCollection {
  const OutfitCollectionModel({
    required super.ownedCount,
    required super.totalCount,
    required super.items,
  });

  factory OutfitCollectionModel.fromJson(Map<String, dynamic> json) {
    final itemsJson = json['items'] as List<dynamic>? ?? [];
    final items = itemsJson
        .map((e) => OutfitItemModel.fromJson(e as Map<String, dynamic>))
        .toList();
    return OutfitCollectionModel(
      ownedCount: json['ownedCount'] as int? ??
          items.where((item) => item.isOwned).length,
      totalCount: json['totalCount'] as int? ?? items.length,
      items: items,
    );
  }
}

class AchievementClaimResultModel extends AchievementClaimResult {
  const AchievementClaimResultModel({
    required super.achievementId,
    required super.reward,
    super.outfit,
    super.balances,
  });

  factory AchievementClaimResultModel.fromJson(Map<String, dynamic> json) {
    final rewardJson = json['reward'] as Map<String, dynamic>? ?? const {};
    final outfitJson = json['outfit'] as Map<String, dynamic>?;
    final balancesJson = json['balances'] as Map<String, dynamic>?;
    return AchievementClaimResultModel(
      achievementId: json['achievementId'] as String? ?? '',
      reward: AchievementRewardModel.fromJson(rewardJson),
      outfit: outfitJson != null ? OutfitItemModel.fromJson(outfitJson) : null,
      balances: balancesJson == null
          ? null
          : RewardBalances(
              bananas: balancesJson['bananas'] as int? ?? 0,
              xp: balancesJson['xp'] as int? ?? 0,
              seeds: balancesJson['seeds'] as int? ?? 0,
            ),
    );
  }
}
