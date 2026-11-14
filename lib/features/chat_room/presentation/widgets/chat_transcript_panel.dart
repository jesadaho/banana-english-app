import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/mixed_language_text.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../../domain/entities/entities.dart';
import '../../domain/intro_script.dart';
import '../../domain/tutor_turn_category.dart';
import 'emoji_choice_scaffold.dart';
import 'emoji_speak_puzzle_card.dart';
import 'guided_speaking_scaffold.dart';
import 'roleplay_intro_scaffold.dart';

/// Chat bubble type scale — 1pt smaller on compact phones (< 390).
double _chatFont(BuildContext context, double base) =>
    AppBreakpoints.isCompact(context) ? base - 1 : base;

class ChatTranscriptPanel extends StatefulWidget {
  const ChatTranscriptPanel({
    super.key,
    required this.turn,
    required this.showTranslation,
    this.timedCaptions,
    this.onReplay,
    this.isThinking = false,
    this.isPreparingTts = false,
    this.isSpeaking = false,
    this.isListening = false,
    this.isProcessingSpeech = false,
    this.userTranscript,
    this.showTutorCategoryDebug = false,
    this.apiTurnNumber,
    this.isLessonComplete = false,
    this.expectsUserSpeech = true,
    this.speakerName,
    this.emojiSpeak,
    this.emojiSpeakRevealed = false,
    this.emojiSpeakNeedsRetry = false,
    this.emojiSpeakFailCount = 0,
    this.onRevealEmojiSpeak,
    this.emojiChoice,
    this.selectedEmojiChoiceIndex,
    this.onSelectEmojiChoice,
    this.guidedSpeaking,
    this.revealedLessonAnswer,
    this.roleplayIntro,
    this.roleplayNpc,
    this.cueText,
  });

  final ChatTurn? turn;
  final bool showTranslation;
  final List<TimedCaption>? timedCaptions;
  final VoidCallback? onReplay;
  final bool isThinking;
  final bool isPreparingTts;
  final bool isSpeaking;
  final bool isListening;
  final bool isProcessingSpeech;
  final String? userTranscript;
  final bool showTutorCategoryDebug;

  /// Session API turn counter for debug chip (e.g. t7).
  final int? apiTurnNumber;

  final bool isLessonComplete;
  final bool expectsUserSpeech;

  /// Name of the speaker for the AI message header. Defaults to Teacher B.
  final String? speakerName;

  /// In-chat Emoji Speak puzzle for the current turn.
  final EmojiSpeakPrompt? emojiSpeak;
  final bool emojiSpeakRevealed;
  final bool emojiSpeakNeedsRetry;
  final int emojiSpeakFailCount;
  final VoidCallback? onRevealEmojiSpeak;

  /// Visual emoji scaffolds (shown with AI bubble; mic still required).
  final EmojiChoicePrompt? emojiChoice;
  final int? selectedEmojiChoiceIndex;
  final ValueChanged<int>? onSelectEmojiChoice;

  /// Guided Speaking card (stem + single emoji).
  final GuidedSpeakingPrompt? guidedSpeaking;

  /// Full English shown after คิดคำไม่ออก on a speak turn.
  final String? revealedLessonAnswer;

  /// Roleplay Intro card (listen-only).
  final RoleplayIntroPrompt? roleplayIntro;

  /// Active roleplay NPC chrome.
  final RoleplayNpcPrompt? roleplayNpc;

  /// Mission goal cue shown above the hold-to-speak bubble.
  final String? cueText;

  @override
  State<ChatTranscriptPanel> createState() => _ChatTranscriptPanelState();
}

class _ChatTranscriptPanelState extends State<ChatTranscriptPanel> {
  final ScrollController _scrollController = ScrollController();
  String? _turnKeyForCaptions;

  /// Tutor turn the learner's transcript answered, so a later turn can tell
  /// that transcript is history and hand the slot back to Hold to Speak.
  String? _turnKeyForTranscript;

  Timer? _timedCaptionTimer;
  int _timedCaptionIndex = 0;
  DateTime? _speakingStartedAt;
  List<TimedCaption> _timedCaptions = const [];

  @override
  void initState() {
    super.initState();
    final text = widget.userTranscript;
    if (text != null && text.trim().isNotEmpty) {
      _turnKeyForTranscript = _turnKey(widget.turn);
    }
    _syncCaptionsWithTurn();
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant ChatTranscriptPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_turnKey(oldWidget.turn) != _turnKey(widget.turn)) {
      _syncCaptionsWithTurn();
    } else if (oldWidget.timedCaptions != widget.timedCaptions) {
      _resetTimedCaptionPlayback();
    }
    if (oldWidget.isSpeaking != widget.isSpeaking ||
        oldWidget.timedCaptions != widget.timedCaptions) {
      _syncTimer();
    }

    final transcriptChanged = oldWidget.userTranscript != widget.userTranscript;
    if (transcriptChanged) {
      final text = widget.userTranscript;
      _turnKeyForTranscript = (text != null && text.trim().isNotEmpty)
          ? _turnKey(widget.turn)
          : null;
    }

    final userContentChanged = oldWidget.isListening != widget.isListening ||
        oldWidget.isProcessingSpeech != widget.isProcessingSpeech ||
        transcriptChanged;
    if (userContentChanged) {
      _scrollToUserBubble();
    }
  }

  @override
  void dispose() {
    _timedCaptionTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToUserBubble() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  void _syncCaptionsWithTurn() {
    final turn = widget.turn;
    final key = _turnKey(turn);
    if (_turnKeyForCaptions == key) return;

    _turnKeyForCaptions = key;
    _resetTimedCaptionPlayback();
    _syncTimer();
  }

  void _resetTimedCaptionPlayback() {
    _timedCaptionIndex = 0;
    _speakingStartedAt = null;
    _timedCaptions = widget.timedCaptions ?? const [];
    setState(() {});
  }

  void _syncTimer() {
    _timedCaptionTimer?.cancel();
    _timedCaptionTimer = null;

    if (!widget.isSpeaking) return;
    if (_timedCaptions.isNotEmpty) {
      _speakingStartedAt = DateTime.now();
      _timedCaptionIndex = 0;
      setState(() {});
      _scheduleNextTimedCaption();
    }
  }

  void _nextCaptionChunk() {
    if (_timedCaptions.isEmpty) return;
    if (_timedCaptionIndex >= _timedCaptions.length - 1) return;
    setState(() => _timedCaptionIndex += 1);
  }

  void _scheduleNextTimedCaption() {
    _timedCaptionTimer?.cancel();
    _timedCaptionTimer = null;
    if (!mounted) return;
    if (!widget.isSpeaking) return;
    if (_timedCaptions.isEmpty) return;
    if (_timedCaptionIndex >= _timedCaptions.length - 1) return;

    final startedAt = _speakingStartedAt ?? DateTime.now();
    final elapsedMs = DateTime.now().difference(startedAt).inMilliseconds;
    final nextIndex = _timedCaptionIndex + 1;
    final nextStartMs = _timedCaptions[nextIndex].startMs;
    final waitMs = (nextStartMs - elapsedMs).clamp(0, 600000);

    _timedCaptionTimer = Timer(Duration(milliseconds: waitMs), () {
      if (!mounted) return;
      if (!widget.isSpeaking) return;
      setState(() => _timedCaptionIndex = nextIndex);
      _scheduleNextTimedCaption();
    });
  }

  String _turnKey(ChatTurn? turn) {
    if (turn == null) return '';
    return '${turn.speaker}|${turn.textEn}|${turn.textTh ?? ''}|${turn.audioUrl ?? ''}';
  }

  String _formatTimestamp() {
    final now = TimeOfDay.now();
    final hour = now.hour.toString().padLeft(2, '0');
    final minute = now.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  bool get _showUserListening =>
      widget.isListening ||
      (widget.isProcessingSpeech && widget.expectsUserSpeech);

  bool get _showUserTranscript {
    final text = widget.userTranscript;
    return !widget.isListening && text != null && text.trim().isNotEmpty;
  }

  /// The transcript answered an earlier tutor turn, so it no longer describes
  /// what the learner owes this turn.
  bool get _transcriptIsStale =>
      _turnKeyForTranscript != null &&
      _turnKeyForTranscript != _turnKey(widget.turn);

  /// The prompt only makes sense once the tutor has stopped talking and the
  /// turn actually asks the learner to speak.
  bool get _showHoldToSpeak =>
      widget.expectsUserSpeech &&
      !widget.isLessonComplete &&
      !widget.isSpeaking &&
      !widget.isPreparingTts &&
      !widget.isThinking;

  /// In-chat Emoji Speak: puzzle card only — hide coach / learner speech bubbles.
  bool get _showEmojiSpeakPuzzle =>
      widget.emojiSpeak != null && widget.expectsUserSpeech;

  bool get _showGuidedSpeaking =>
      !_showEmojiSpeakPuzzle &&
      widget.guidedSpeaking != null &&
      widget.expectsUserSpeech &&
      !widget.isLessonComplete &&
      !widget.isThinking &&
      !widget.isPreparingTts &&
      !widget.isSpeaking;

  bool get _showEmojiChoice =>
      !_showEmojiSpeakPuzzle &&
      !_showGuidedSpeaking &&
      widget.emojiChoice != null &&
      widget.expectsUserSpeech &&
      !widget.isLessonComplete &&
      !widget.isThinking &&
      !widget.isPreparingTts &&
      !widget.isSpeaking;

  bool get _showRoleplayIntro =>
      !_showEmojiSpeakPuzzle &&
      widget.roleplayIntro != null &&
      !widget.expectsUserSpeech &&
      !widget.isLessonComplete &&
      !widget.isThinking;

  bool get _showRoleplayChrome =>
      widget.roleplayNpc != null &&
      !_showRoleplayIntro &&
      !widget.isLessonComplete;

  /// Show feedback while the tutor is generating the next turn, preparing
  /// TTS, or (for spoken replies) thinking after the learner spoke.
  bool get _showAiLoadingDots =>
      widget.isPreparingTts || (widget.isThinking && !widget.isListening);

  @override
  Widget build(BuildContext context) {
    final turn = widget.turn;
    final currentCaption = _timedCaptions.isNotEmpty
        ? _timedCaptions[_timedCaptionIndex.clamp(0, _timedCaptions.length - 1)]
            .text
        : (turn?.textEn ?? '');

    return Container(
      decoration: BoxDecoration(
        color: AppColors.creamBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, -3),
          ),
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: SingleChildScrollView(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_showEmojiSpeakPuzzle) ...[
              EmojiSpeakPuzzleCard(
                prompt: widget.emojiSpeak!,
                revealed: widget.emojiSpeakRevealed,
                needsRetry: widget.emojiSpeakNeedsRetry,
                failCount: widget.emojiSpeakFailCount,
                onReveal: widget.emojiSpeakRevealed
                    ? null
                    : widget.onRevealEmojiSpeak,
              ),
            ] else if (_showRoleplayIntro) ...[
              if ((turn?.textEn.trim().isNotEmpty ?? false)) ...[
                _ChatBubble(
                  backgroundColor: AppColors.white,
                  child: MixedLanguageText(
                    text: turn!.textEn,
                    style: AppTheme.thai(
                      fontSize: _chatFont(context, 15),
                      fontWeight: FontWeight.w500,
                      color: AppColors.charcoal,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
              // Intro: teacher speech + "เริ่ม Roleplay" only — no card / no stale mic bubble.
            ] else ...[
              _ChatBubble(
                backgroundColor: AppColors.white,
                child: _AiMessageSection(
                  turn: turn,
                  currentCaption: currentCaption,
                  showTranslation: widget.showTranslation,
                  showLoadingDots: _showAiLoadingDots,
                  onCaptionTap:
                      _timedCaptions.isNotEmpty ? _nextCaptionChunk : null,
                  onReplay: widget.onReplay,
                  isPreparingTts: widget.isPreparingTts,
                  isSpeaking: widget.isSpeaking,
                  isThinking: widget.isThinking,
                  showTutorCategoryDebug: widget.showTutorCategoryDebug,
                  apiTurnNumber: widget.apiTurnNumber,
                  isLessonComplete: widget.isLessonComplete,
                  expectsUserSpeech: widget.expectsUserSpeech,
                  speakerName: _showRoleplayChrome
                      ? widget.roleplayNpc!.name
                      : widget.speakerName,
                  hasEmojiChoice: widget.emojiChoice != null,
                  hasGuidedSpeaking: widget.guidedSpeaking != null,
                  roleplayNpc: _showRoleplayChrome ? widget.roleplayNpc : null,
                ),
              ),
              if (_showGuidedSpeaking) ...[
                const SizedBox(height: AppSpacing.sm),
                GuidedSpeakingScaffold(
                  prompt: widget.guidedSpeaking!,
                  selectedIndex: widget.selectedEmojiChoiceIndex,
                  onSelect: widget.onSelectEmojiChoice,
                  revealedAnswer: widget.revealedLessonAnswer,
                ),
              ],
              if (_showEmojiChoice) ...[
                const SizedBox(height: AppSpacing.sm),
                EmojiChoiceScaffold(
                  prompt: widget.emojiChoice!,
                  selectedIndex: widget.selectedEmojiChoiceIndex,
                  onSelect: widget.onSelectEmojiChoice,
                ),
              ],
              if (widget.revealedLessonAnswer != null &&
                  widget.revealedLessonAnswer!.trim().isNotEmpty &&
                  !_showGuidedSpeaking) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'เฉลย: ${widget.revealedLessonAnswer!.trim()}',
                  textAlign: TextAlign.center,
                  style: AppTheme.latin(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.accentGreen,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              if (_showUserListening)
                _UserMessageBubble.listening(
                  isTranscribing: widget.isProcessingSpeech,
                )
              else if (_showUserTranscript &&
                  !(_transcriptIsStale && _showHoldToSpeak))
                _UserMessageBubble.transcript(
                  text: widget.userTranscript!,
                  timestamp: _formatTimestamp(),
                )
              else if (_showHoldToSpeak) ...[
                if (widget.cueText != null) ...[
                  _GoalCueBubble(text: widget.cueText!),
                  const SizedBox(height: AppSpacing.sm),
                ],
                _UserMessageBubble.holdToSpeak(),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _AiMessageSection extends StatelessWidget {
  const _AiMessageSection({
    required this.turn,
    required this.currentCaption,
    required this.showTranslation,
    required this.showLoadingDots,
    required this.isPreparingTts,
    this.onCaptionTap,
    this.onReplay,
    this.isSpeaking = false,
    this.isThinking = false,
    this.showTutorCategoryDebug = false,
    this.apiTurnNumber,
    this.isLessonComplete = false,
    this.expectsUserSpeech = true,
    this.speakerName,
    this.hasEmojiChoice = false,
    this.hasGuidedSpeaking = false,
    this.roleplayNpc,
  });

  final ChatTurn? turn;
  final String currentCaption;
  final bool showTranslation;
  final bool showLoadingDots;
  final bool isPreparingTts;
  final VoidCallback? onCaptionTap;
  final VoidCallback? onReplay;
  final bool isSpeaking;
  final bool isThinking;
  final bool showTutorCategoryDebug;
  final int? apiTurnNumber;
  final bool isLessonComplete;
  final bool expectsUserSpeech;
  final String? speakerName;
  final bool hasEmojiChoice;
  final bool hasGuidedSpeaking;
  final RoleplayNpcPrompt? roleplayNpc;

  @override
  Widget build(BuildContext context) {
    final npc = roleplayNpc;
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _TeacherHeader(
          name: turn?.scene != null && turn!.scene!.lines.isNotEmpty
              ? _decorateSceneTitle(turn!.scene!.title)
              : speakerName,
          leadingEmoji: turn?.scene != null && turn!.scene!.lines.isNotEmpty
              ? _emojiForSceneTitle(turn!.scene!.title)
              : null,
          emphasize: npc != null,
        ),
        const SizedBox(height: AppSpacing.sm),
        _buildContent(context),
        if (showTutorCategoryDebug && turn != null) ...[
          const SizedBox(height: AppSpacing.sm),
          _TutorCategoryDebugChip(
            apiTurnNumber: apiTurnNumber,
            expectsUserSpeech: expectsUserSpeech,
            category: TutorTurnClassifier.classify(
              turn!.textEn,
              textTh: turn!.textTh,
              isLessonComplete: isLessonComplete,
              expectsUserSpeech: expectsUserSpeech,
              hasEmojiChoice: hasEmojiChoice,
              hasGuidedSpeaking: hasGuidedSpeaking,
            ),
          ),
        ],
        if (isThinking) ...[
          const SizedBox(height: AppSpacing.sm),
          const Center(
            child: _LoadingDots(color: AppColors.thinkingBlue),
          ),
        ] else if (npc == null &&
            turn != null &&
            (isSpeaking || isPreparingTts)) ...[
          // Teacher B transcript cue (NPC roleplay uses hero avatar instead).
          const SizedBox(height: AppSpacing.sm),
          _AiAudioStatusRow(
            label: isPreparingTts ? 'กำลังเตรียมเสียง...' : 'กำลังพูด...',
            icon: isPreparingTts
                ? Icons.hourglass_top_rounded
                : Icons.volume_up_rounded,
          ),
        ] else if (onReplay != null && turn != null) ...[
          const SizedBox(height: AppSpacing.sm),
          GestureDetector(
            onTap: onReplay,
            behavior: HitTestBehavior.opaque,
            child: const _AiAudioStatusRow(label: 'ฟังอีกครั้ง'),
          ),
        ],
        if (showLoadingDots && !isThinking) ...[
          const SizedBox(height: AppSpacing.sm),
          const Center(child: _LoadingDots()),
        ],
      ],
    );

    if (npc == null) return column;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RoleplayNpcAvatar(
          emoji: npc.emoji,
          name: npc.name,
          size: 40,
        ),
        const SizedBox(width: 10),
        Expanded(child: column),
      ],
    );
  }

  Widget _buildContent(BuildContext context) {
    if (turn == null) {
      return const LoadingShimmer(height: 40);
    }

    final scene = turn!.scene;
    if (scene != null && scene.lines.isNotEmpty) {
      return _SceneDialogueContent(
        scene: scene,
        showTranslation: showTranslation,
      );
    }

    final captionStyle = AppTheme.content(
      text: currentCaption,
      fontSize: _chatFont(context, 17),
      fontWeight: FontWeight.w500,
      color: AppColors.charcoal,
      height: 1.45,
    );
    final hideEnglish = turn!.hideNpcTranscript;
    final thai = turn!.textTh?.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hideEnglish)
          _MaskedSpeechText(text: currentCaption, style: captionStyle)
        else
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onCaptionTap,
            child: MixedLanguageText(
              text: currentCaption,
              style: captionStyle,
            ),
          ),
        if (showTranslation && thai != null && thai.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            thai,
            style: AppTheme.thai(
              fontSize: _chatFont(context, 14),
              color: AppColors.mutedGray,
              height: 1.4,
            ),
          ),
        ],
      ],
    );
  }
}

/// Word-shaped bars so A2 audio items keep a transcript block without leaking English.
class _MaskedSpeechText extends StatelessWidget {
  const _MaskedSpeechText({
    required this.text,
    required this.style,
  });

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final words = text
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    final pills = words.isEmpty ? const ['........', '....', '......'] : words;
    final fontSize = style.fontSize ?? 17;
    return Wrap(
      spacing: 5,
      runSpacing: 8,
      children: [
        for (final word in pills)
          Container(
            height: fontSize * 0.78,
            width: (fontSize * 0.52 * word.length + 10).clamp(22.0, 148.0),
            decoration: BoxDecoration(
              color: const Color(0xFFE6E6E6),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
      ],
    );
  }
}

class _SceneDialogueContent extends StatelessWidget {
  const _SceneDialogueContent({
    required this.scene,
    required this.showTranslation,
  });

  final LessonScene scene;
  final bool showTranslation;

  @override
  Widget build(BuildContext context) {
    // Title is already shown in [_TeacherHeader] — do not repeat here.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < scene.lines.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          _SceneLineBubble(
            line: scene.lines[i],
            showTranslation: showTranslation,
          ),
        ],
      ],
    );
  }
}

String _emojiForSceneSpeaker(LessonSceneLine line) {
  if (line.isTeacher) return '🍌';
  // Everyday Life scenes use a person emoji for every NPC role.
  return '🧑';
}

String? _emojiForSceneTitle(String? title) {
  final t = (title ?? '').trim().toLowerCase();
  if (t.isEmpty) return '🎬';
  if (t.contains('coffee')) return '☕';
  if (t.contains('restaurant')) return '🍽️';
  if (t.contains('shopping') ||
      t.contains('clothing') ||
      t.contains('clothes')) {
    return '🛍️';
  }
  if (t.contains('explore') || t.contains('city')) return '🏙️';
  if (t.contains('convenience')) return '🏪';
  if (t.contains('transport') || t.contains('bus') || t.contains('station')) {
    return '🚌';
  }
  if (t.contains('direction') || t.contains('street')) return '🗺️';
  if (t.contains('hotel')) return '🏨';
  if (t.contains('airport')) return '✈️';
  if (t.contains('pharmacy') ||
      t.contains('hospital') ||
      t.contains('clinic')) {
    return '💊';
  }
  return '📍';
}

/// Strip a leading emoji (if any) so we can re-attach a place emoji cleanly.
String _decorateSceneTitle(String? title) {
  var raw = (title ?? 'Scene').trim();
  if (raw.isEmpty) return 'Scene';
  // Drop leading symbols/emojis so the header can re-attach one cleanly.
  raw = raw.replaceFirst(RegExp(r'^[^A-Za-z0-9]+'), '').trimLeft();
  return raw.isEmpty ? 'Scene' : raw;
}

class _SceneLineBubble extends StatelessWidget {
  const _SceneLineBubble({
    required this.line,
    required this.showTranslation,
  });

  final LessonSceneLine line;
  final bool showTranslation;

  @override
  Widget build(BuildContext context) {
    final isTeacher = line.isTeacher;
    final emoji = _emojiForSceneSpeaker(line);
    final th = line.textTh?.trim();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: isTeacher
            ? AppColors.accentGreen.withValues(alpha: 0.08)
            : AppColors.creamBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isTeacher
              ? AppColors.accentGreen.withValues(alpha: 0.25)
              : AppColors.cardBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$emoji ',
                  style: AppTheme.emoji(13),
                ),
                TextSpan(
                  text: line.speaker,
                  style: AppTheme.latin(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color:
                        isTeacher ? AppColors.accentGreen : AppColors.mutedGray,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          MixedLanguageText(
            text: line.textEn,
            style: AppTheme.content(
              text: line.textEn,
              fontSize: _chatFont(context, 16),
              fontWeight: FontWeight.w500,
              color: AppColors.charcoal,
              height: 1.4,
            ),
          ),
          if (showTranslation && th != null && th.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              th,
              style: AppTheme.thai(
                fontSize: _chatFont(context, 14),
                color: AppColors.mutedGray,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TeacherHeader extends StatelessWidget {
  const _TeacherHeader({
    this.name,
    this.leadingEmoji,
    this.emphasize = false,
  });

  final String? name;
  final String? leadingEmoji;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final displayName =
        (name == null || name!.trim().isEmpty) ? 'ครูพี่บี' : name!;
    final useLatin = emphasize || _looksLatin(displayName);
    final nameStyle = useLatin
        ? AppTheme.latin(
            fontSize: _chatFont(context, emphasize ? 14 : 13),
            fontWeight: emphasize ? FontWeight.w800 : FontWeight.w600,
            color: emphasize ? AppColors.charcoal : AppColors.mutedGray,
          )
        : AppTheme.thai(
            fontSize: _chatFont(context, 13),
            fontWeight: FontWeight.w600,
            color: AppColors.mutedGray,
          );
    if (leadingEmoji == null || leadingEmoji!.isEmpty) {
      return Text(displayName, style: nameStyle);
    }
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$leadingEmoji ',
            style: AppTheme.emoji(14),
          ),
          TextSpan(
            text: displayName,
            style: nameStyle,
          ),
        ],
      ),
    );
  }

  static bool _looksLatin(String value) {
    for (final unit in value.runes) {
      if (unit >= 0x0E00 && unit <= 0x0E7F) return false;
    }
    return RegExp(r'[A-Za-z]').hasMatch(value);
  }
}

class _TutorCategoryDebugChip extends StatelessWidget {
  const _TutorCategoryDebugChip({
    required this.category,
    this.apiTurnNumber,
    this.expectsUserSpeech = true,
  });

  final TutorTurnCategory category;
  final int? apiTurnNumber;
  final bool expectsUserSpeech;

  @override
  Widget build(BuildContext context) {
    final isStall = category == TutorTurnCategory.explainOnly;
    final bg = isStall
        ? AppColors.listeningRed.withValues(alpha: 0.15)
        : AppColors.thinkingBlue.withValues(alpha: 0.15);
    final fg = isStall ? AppColors.listeningRed : AppColors.thinkingBlue;
    final turnPart =
        apiTurnNumber != null && apiTurnNumber! > 0 ? 't$apiTurnNumber · ' : '';
    final actionPart = expectsUserSpeech ? 'speak' : 'continue';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: fg.withValues(alpha: 0.45)),
      ),
      child: Text(
        'debug: $turnPart${category.debugLabel} · $actionPart',
        style: AppTheme.latin(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

class _AiAudioStatusRow extends StatelessWidget {
  const _AiAudioStatusRow({
    required this.label,
    this.icon = Icons.volume_up_rounded,
  });

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 18,
          color: AppColors.bananaYellow,
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          label,
          style: AppTheme.thai(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.landingBrown,
          ),
        ),
      ],
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({
    required this.backgroundColor,
    required this.child,
    this.borderColor,
  });

  final Color backgroundColor;
  final Widget child;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor ?? AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _UserMessageBubble extends StatelessWidget {
  const _UserMessageBubble._({
    required this.child,
    this.backgroundColor = AppColors.chatUserBubble,
    this.borderColor,
  });

  factory _UserMessageBubble.listening({bool isTranscribing = false}) {
    return _UserMessageBubble._(
      child: _UserListeningContent(isTranscribing: isTranscribing),
    );
  }

  factory _UserMessageBubble.transcript({
    required String text,
    required String timestamp,
  }) {
    return _UserMessageBubble._(
      child: _UserTranscriptContent(
        text: text,
        timestamp: timestamp,
      ),
    );
  }

  /// Placeholder that keeps the learner's slot occupied until they speak.
  factory _UserMessageBubble.holdToSpeak() {
    return _UserMessageBubble._(
      backgroundColor: AppColors.chatHoldToSpeakBubble,
      borderColor: AppColors.accentGreen.withValues(alpha: 0.30),
      child: const _HoldToSpeakContent(),
    );
  }

  final Widget child;
  final Color backgroundColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return _ChatBubble(
      backgroundColor: backgroundColor,
      borderColor: borderColor,
      child: child,
    );
  }
}

class _UserListeningContent extends StatelessWidget {
  const _UserListeningContent({this.isTranscribing = false});

  /// True while Groq STT runs after the learner releases the mic.
  final bool isTranscribing;

  @override
  Widget build(BuildContext context) {
    final dotColor =
        isTranscribing ? AppColors.bananaYellow : AppColors.accentGreen;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isTranscribing ? 'กำลังแปลงเสียง...' : 'กำลังฟังคุณพูด...',
          style: AppTheme.thai(
            fontSize: _chatFont(context, 17),
            fontWeight: FontWeight.w500,
            color: AppColors.mutedGray.withValues(alpha: 0.65),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        _LoadingDots(color: dotColor),
      ],
    );
  }
}

/// Mission goal cue, same footprint as the hold-to-speak bubble below it.
class _GoalCueBubble extends StatelessWidget {
  const _GoalCueBubble({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return _ChatBubble(
      backgroundColor: RoleplayColors.purpleSoft,
      borderColor: RoleplayColors.arrow.withValues(alpha: 0.35),
      child: Text(
        '💬 $text',
        textAlign: TextAlign.center,
        style: AppTheme.thai(
          fontSize: _chatFont(context, 16),
          fontWeight: FontWeight.w700,
          color: RoleplayColors.purple,
        ),
      ),
    );
  }
}

class _HoldToSpeakContent extends StatelessWidget {
  const _HoldToSpeakContent();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Icon(
          Icons.mic_none_rounded,
          size: 22,
          color: AppColors.accentGreen,
        ),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(
            'แตะปุ่มไมค์ค้างไว้เพื่อพูด',
            textAlign: TextAlign.center,
            style: AppTheme.thai(
              fontSize: _chatFont(context, 16),
              fontWeight: FontWeight.w700,
              color: AppColors.charcoal,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Icon(
          Icons.graphic_eq,
          size: 22,
          color: AppColors.accentGreen.withValues(alpha: 0.55),
        ),
      ],
    );
  }
}

class _UserTranscriptContent extends StatelessWidget {
  const _UserTranscriptContent({
    required this.text,
    required this.timestamp,
  });

  final String text;
  final String timestamp;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MixedLanguageText(
          text: text,
          style: AppTheme.content(
            text: text,
            fontSize: _chatFont(context, 17),
            fontWeight: FontWeight.w500,
            color: AppColors.charcoal,
            height: 1.45,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            timestamp,
            style: AppTheme.latin(
              fontSize: _chatFont(context, 11),
              color: AppColors.mutedGray,
            ),
          ),
        ),
      ],
    );
  }
}

class _LoadingDots extends StatefulWidget {
  const _LoadingDots({this.color = AppColors.bananaYellow});

  final Color color;

  @override
  State<_LoadingDots> createState() => _LoadingDotsState();
}

class _LoadingDotsState extends State<_LoadingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (index) {
            final phase = (_controller.value + index * 0.2) % 1.0;
            final opacity = 0.35 + (phase < 0.5 ? phase : 1 - phase) * 1.3;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: widget.color.withValues(
                  alpha: opacity.clamp(0.35, 1.0),
                ),
                shape: BoxShape.circle,
              ),
            );
          }),
        );
      },
    );
  }
}
