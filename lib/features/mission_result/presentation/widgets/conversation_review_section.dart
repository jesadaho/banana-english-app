import 'package:flutter/material.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../domain/entities/entities.dart';
import '../../domain/practice_words.dart';

/// Show this many turns before requiring "View full conversation".
const kTranscriptPreviewTurns = 6;

/// Shared conversation review used by Mission Result and Mission History.
class ConversationReviewSection extends StatefulWidget {
  const ConversationReviewSection({
    super.key,
    required this.result,
    required this.locale,
    required this.onPracticeWord,
    this.showSectionTitle = true,
    this.showWordsToImprove = true,
  });

  final MissionResult result;
  final ContentLocale locale;
  final ValueChanged<String> onPracticeWord;
  final bool showSectionTitle;
  final bool showWordsToImprove;

  @override
  State<ConversationReviewSection> createState() =>
      _ConversationReviewSectionState();
}

class _ConversationReviewSectionState extends State<ConversationReviewSection> {
  bool _showFullConversation = false;

  @override
  Widget build(BuildContext context) {
    final locale = widget.locale;
    final turns = widget.result.turns;
    final issues = resolvePracticeWords(widget.result);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showSectionTitle) ...[
          Text(
            ContentLocaleResolver.yourConversationLabel(locale),
            style: AppTheme.thai(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.landingBrown,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        ConversationResultSummary(
          score: widget.result.overallScore,
          turns: turns,
          locale: locale,
        ),
        const SizedBox(height: AppSpacing.md),
        ConversationTranscript(
          turns: turns,
          locale: locale,
          expanded: _showFullConversation,
          onExpand: () => setState(() => _showFullConversation = true),
        ),
        if (widget.showWordsToImprove && issues.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(
            ContentLocaleResolver.wordsToImproveLabel(locale),
            style: AppTheme.thai(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.landingBrown,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (var i = 0; i < issues.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm),
            WordImproveTile(
              issue: issues[i],
              locale: locale,
              onPractice: () => widget.onPracticeWord(issues[i].word),
            ),
          ],
        ],
      ],
    );
  }
}

class ConversationResultSummary extends StatelessWidget {
  const ConversationResultSummary({
    super.key,
    required this.score,
    required this.turns,
    required this.locale,
  });

  final int score;
  final List<ChatTurn> turns;
  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    var great = 0;
    var adjust = 0;
    var practice = 0;

    for (final turn in turns) {
      if (turn.speaker != ChatSpeaker.user) continue;
      final feedback = turn.feedback;
      if (feedback == null) continue;
      switch (feedback.status) {
        case TurnFeedbackStatus.great:
        case TurnFeedbackStatus.good:
          great += 1;
        case TurnFeedbackStatus.needsImprovement:
          adjust += 1;
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ContentLocaleResolver.conversationResultLabel(locale),
                  style: AppTheme.thai(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.mutedGray,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$score%',
                  style: AppTheme.latin(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.missionCompletedGreen,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 7,
            child: Row(
              children: [
                Expanded(
                  child: _SummaryStat(
                    icon: Icons.check_circle_rounded,
                    iconColor: AppColors.accentGreen,
                    label: ContentLocaleResolver.turnSummaryGreatLabel(locale),
                    countLabel: ContentLocaleResolver.sentenceCountLabel(
                      great,
                      locale,
                    ),
                  ),
                ),
                Expanded(
                  child: _SummaryStat(
                    icon: Icons.lightbulb_outline_rounded,
                    iconColor: const Color(0xFFE6A817),
                    label: ContentLocaleResolver.turnSummaryAdjustLabel(locale),
                    countLabel: ContentLocaleResolver.sentenceCountLabel(
                      adjust,
                      locale,
                    ),
                  ),
                ),
                Expanded(
                  child: _SummaryStat(
                    icon: Icons.remove_circle_rounded,
                    iconColor: AppColors.mutedGray,
                    label:
                        ContentLocaleResolver.turnSummaryPracticeLabel(locale),
                    countLabel: ContentLocaleResolver.sentenceCountLabel(
                      practice,
                      locale,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.countLabel,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String countLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 22, color: iconColor),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.thai(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.charcoal,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          countLabel,
          textAlign: TextAlign.center,
          style: AppTheme.thai(
            fontSize: 11,
            color: AppColors.mutedGray,
          ),
        ),
      ],
    );
  }
}

class ConversationTranscript extends StatelessWidget {
  const ConversationTranscript({
    super.key,
    required this.turns,
    required this.locale,
    required this.expanded,
    required this.onExpand,
  });

  final List<ChatTurn> turns;
  final ContentLocale locale;
  final bool expanded;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    if (turns.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Text(
          ContentLocaleResolver.conversationEmpty(locale),
          style: AppTheme.thai(
            fontSize: 14,
            color: AppColors.mutedGray,
          ),
        ),
      );
    }

    final needsCollapse = !expanded && turns.length > kTranscriptPreviewTurns;
    final visible =
        needsCollapse ? turns.take(kTranscriptPreviewTurns).toList() : turns;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          for (var i = 0; i < visible.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm),
            _TranscriptBubble(turn: visible[i], locale: locale),
          ],
          if (needsCollapse) ...[
            const SizedBox(height: AppSpacing.md),
            TextButton(
              onPressed: onExpand,
              child: Text(
                ContentLocaleResolver.viewFullConversationLabel(locale),
                style: AppTheme.thai(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.landingBrown,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TranscriptBubble extends StatelessWidget {
  const _TranscriptBubble({required this.turn, required this.locale});

  final ChatTurn turn;
  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    final isUser = turn.speaker == ChatSpeaker.user;
    final speakerLabel = isUser
        ? ContentLocaleResolver.youSpeakerLabel(locale)
        : ContentLocaleResolver.aiSpeakerLabel(locale);
    final showTh = !ContentLocaleResolver.isEnglish(locale) &&
        turn.textTh != null &&
        turn.textTh!.trim().isNotEmpty;
    final feedback = turn.feedback;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.85,
        ),
        child: Column(
          crossAxisAlignment:
              isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              speakerLabel,
              style: AppTheme.thai(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color:
                    isUser ? const Color(0xFFE6A817) : const Color(0xFF7B6BA8),
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color:
                    isUser ? const Color(0xFFFFF6E0) : const Color(0xFFF0ECF8),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isUser ? 16 : 4),
                  bottomRight: Radius.circular(isUser ? 4 : 16),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isUser ? turn.displayTextEn : turn.textEn,
                    style: AppTheme.latin(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.charcoal,
                      height: 1.35,
                    ),
                  ),
                  if (isUser && turn.wasCorrected) ...[
                    const SizedBox(height: 6),
                    Text(
                      ContentLocaleResolver.adjustedVersionLabel(locale),
                      style: AppTheme.thai(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.mutedGray,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      turn.textEn,
                      style: AppTheme.latin(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.mutedGray,
                        height: 1.3,
                      ),
                    ),
                  ],
                  if (showTh) ...[
                    const SizedBox(height: 4),
                    Text(
                      turn.textTh!,
                      style: AppTheme.thai(
                        fontSize: 12,
                        color: const Color(0xFF9B8FC0),
                        height: 1.3,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (isUser && feedback != null) ...[
              const SizedBox(height: 8),
              _TurnFeedbackCard(feedback: feedback, locale: locale),
            ],
          ],
        ),
      ),
    );
  }
}

class _TurnFeedbackCard extends StatefulWidget {
  const _TurnFeedbackCard({
    required this.feedback,
    required this.locale,
  });

  final TurnFeedback feedback;
  final ContentLocale locale;

  @override
  State<_TurnFeedbackCard> createState() => _TurnFeedbackCardState();
}

class _TurnFeedbackCardState extends State<_TurnFeedbackCard> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.feedback.needsImprovement;
  }

  @override
  Widget build(BuildContext context) {
    final feedback = widget.feedback;
    final locale = widget.locale;
    final isImprove = feedback.needsImprovement;
    final iconColor =
        isImprove ? const Color(0xFFE6A817) : AppColors.accentGreen;
    final detail = feedback.detailTh?.trim() ?? '';
    final hasExpandableContent = detail.isNotEmpty || feedback.hasSuggestion;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: hasExpandableContent
            ? () => setState(() => _expanded = !_expanded)
            : null,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    isImprove
                        ? Icons.lightbulb_outline_rounded
                        : Icons.check_circle_rounded,
                    size: 22,
                    color: iconColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          feedback.headlineTh,
                          style: AppTheme.thai(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.landingBrown,
                          ),
                        ),
                        if (!_expanded && detail.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            detail,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.thai(
                              fontSize: 12,
                              color: AppColors.mutedGray,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (hasExpandableContent)
                    Icon(
                      _expanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: AppColors.mutedGray,
                      size: 22,
                    ),
                ],
              ),
              if (_expanded) ...[
                if (detail.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.only(left: 30),
                    child: Text(
                      detail,
                      style: AppTheme.thai(
                        fontSize: 13,
                        color: AppColors.mutedGray,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
                if (feedback.hasSuggestion) ...[
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.only(left: 30),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ContentLocaleResolver.trySayingLabel(locale),
                          style: AppTheme.thai(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.landingBrown,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF6E0),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            feedback.suggestionEn!,
                            style: AppTheme.latin(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.charcoal,
                            ),
                          ),
                        ),
                        if (feedback.suggestionReasonTh != null &&
                            feedback.suggestionReasonTh!.trim().isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            ContentLocaleResolver.suggestionReasonLabel(locale),
                            style: AppTheme.thai(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.landingBrown,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            feedback.suggestionReasonTh!,
                            style: AppTheme.thai(
                              fontSize: 12,
                              color: AppColors.mutedGray,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class WordImproveTile extends StatelessWidget {
  const WordImproveTile({
    super.key,
    required this.issue,
    required this.locale,
    required this.onPractice,
  });

  final PronunciationIssue issue;
  final ContentLocale locale;
  final VoidCallback onPractice;

  String get _difficultyLabel {
    if (issue.scorePercent < 60) {
      return ContentLocaleResolver.wordDifficultyHard(locale);
    }
    if (issue.scorePercent < 80) {
      return ContentLocaleResolver.wordDifficultyMedium(locale);
    }
    return ContentLocaleResolver.wordDifficultyEasy(locale);
  }

  Color get _difficultyColor {
    if (issue.scorePercent < 60) return const Color(0xFFD64545);
    if (issue.scorePercent < 80) return const Color(0xFFE6A817);
    return AppColors.accentGreen;
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onPractice,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      issue.word,
                      style: AppTheme.latin(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.landingBrown,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      ContentLocaleResolver.practiceAgainHint(locale),
                      style: AppTheme.thai(
                        fontSize: 12,
                        color: AppColors.mutedGray,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${issue.scorePercent}%',
                    style: AppTheme.latin(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.charcoal,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: _difficultyColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      _difficultyLabel,
                      style: AppTheme.thai(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _difficultyColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.mutedGray.withValues(alpha: 0.7),
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
