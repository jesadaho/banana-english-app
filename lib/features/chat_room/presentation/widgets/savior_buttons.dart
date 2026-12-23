import 'package:flutter/material.dart';

import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/hold_to_speak_pointer.dart';
import '../../domain/chat_character_state.dart';

class MicButton extends StatefulWidget {
  const MicButton({
    super.key,
    required this.state,
    required this.onLongPressStart,
    required this.onLongPressEnd,
    this.size = 88,
    this.color,
    this.inkBorder = false,
    this.iconColor,
  });

  final ChatCharacterState state;
  final VoidCallback onLongPressStart;
  final VoidCallback onLongPressEnd;
  final double size;

  /// Idle mic fill color. Defaults to banana yellow.
  final Color? color;

  /// UI v2: dark outline and a short ink shadow, matching the studio mic.
  final bool inkBorder;

  /// Idle icon color; white while recording. Defaults to white.
  final Color? iconColor;

  @override
  State<MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends State<MicButton>
    with SingleTickerProviderStateMixin {
  static const _rippleDuration = Duration(milliseconds: 1400);
  static const _rippleCount = 3;
  static const _rippleSpread = 28.0;

  late final AnimationController _rippleController;
  final HoldToSpeakPointerTracker _pointer = HoldToSpeakPointerTracker();

  @override
  void initState() {
    super.initState();
    _rippleController = AnimationController(
      vsync: this,
      duration: _rippleDuration,
    );
    _syncRipple();
  }

  @override
  void didUpdateWidget(MicButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state) {
      _syncRipple();
    }
  }

  void _syncRipple() {
    final isListening = widget.state == ChatCharacterState.listening;
    if (isListening) {
      if (!_rippleController.isAnimating) {
        _rippleController.repeat();
      }
    } else {
      _rippleController
        ..stop()
        ..reset();
    }
  }

  Widget _rippleRing(double phase) {
    final t = Curves.easeOut.transform(phase.clamp(0.0, 1.0));
    final diameter = widget.size + t * _rippleSpread * 2;
    final opacity = (0.38 * (1 - t)).clamp(0.0, 0.38);

    return Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.listeningRed.withValues(alpha: opacity),
          width: 2.5,
        ),
      ),
    );
  }

  bool get _sessionActive =>
      widget.state == ChatCharacterState.preparingMic ||
      widget.state == ChatCharacterState.listening;

  void _onPointerDown(PointerDownEvent event) {
    if (_pointer.hasActivePointer) return;
    // preparingSpeech = waiting on live TTS. Minnie (and any unbanked
    // line) sits here for seconds; blocking the mic makes the button
    // look dead. Barge-in stops playback and starts listening.
    final isDisabled = widget.state == ChatCharacterState.thinking;
    if (isDisabled) return;
    AppHaptics.light();
    _pointer.handleDown(
      event,
      onPressStart: widget.onLongPressStart,
      onPressRelease: _handleRelease,
    );
    setState(() {});
  }

  void _handleRelease() {
    widget.onLongPressEnd();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    final shouldEnd = _pointer.finish(
      endSession: true,
      sessionActive: _sessionActive,
    );
    if (shouldEnd) {
      widget.onLongPressEnd();
    }
    _rippleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isListening = widget.state == ChatCharacterState.listening;
    final isPreparing = widget.state == ChatCharacterState.preparingMic ||
        (_pointer.fingerDown && !isListening);
    final isDisabled = widget.state == ChatCharacterState.thinking;
    final canPress = !isDisabled;
    final fillColor = isListening
        ? AppColors.listeningRed
        : isPreparing
            ? AppColors.micPreparingOrange
            : (widget.color ?? AppColors.bananaYellow);
    final outerSize = widget.size + _rippleSpread * 2;

    return Semantics(
      label: 'กดค้างเพื่อพูด',
      button: true,
      child: SizedBox(
        // Only the button itself takes layout space — rings paint outside it
        // so the bar doesn't reserve height for an animation that is usually
        // not running.
        width: widget.size,
        height: widget.size,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            if (isListening)
              OverflowBox(
                maxWidth: outerSize,
                maxHeight: outerSize,
                child: AnimatedBuilder(
                  animation: _rippleController,
                  builder: (context, _) {
                    return Stack(
                      alignment: Alignment.center,
                      clipBehavior: Clip.none,
                      children: [
                        for (var i = 0; i < _rippleCount; i++)
                          _rippleRing(
                            (_rippleController.value + i / _rippleCount) % 1.0,
                          ),
                      ],
                    );
                  },
                ),
              ),
            Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: canPress ? _onPointerDown : null,
              child: AnimatedContainer(
                duration: Duration(milliseconds: _pointer.fingerDown ? 0 : 120),
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  color: fillColor,
                  shape: BoxShape.circle,
                  boxShadow: [
                    // v2: solid darker edge of the fill, no dark outline.
                    if (widget.inkBorder)
                      BoxShadow(
                        color: Color.lerp(fillColor, Colors.black, 0.22)!,
                        offset: const Offset(0, 4),
                      )
                    else
                      BoxShadow(
                        color: fillColor.withValues(alpha: 0.45),
                        blurRadius: isListening
                            ? 22
                            : isPreparing
                                ? 14
                                : 10,
                        spreadRadius: isListening
                            ? 4
                            : isPreparing
                                ? 2
                                : 1,
                        offset: const Offset(0, 4),
                      ),
                  ],
                ),
                child: Icon(
                  isListening || isPreparing ? Icons.mic : Icons.mic_none,
                  size: widget.size * 0.44,
                  color: isListening
                      ? AppColors.white
                      : widget.iconColor ?? AppColors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ContinueTurnButton extends StatelessWidget {
  const ContinueTurnButton({
    super.key,
    required this.onTap,
    required this.label,
    this.enabled = true,
    this.color,
    this.leadingIcon,
  });

  final VoidCallback onTap;
  final String label;
  final bool enabled;
  final Color? color;
  final IconData? leadingIcon;

  @override
  Widget build(BuildContext context) {
    final base = color ?? AppColors.bananaYellow;
    return Semantics(
      label: label,
      button: true,
      child: Material(
        color: enabled ? base : base.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            height: 72,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (leadingIcon != null) ...[
                  Icon(
                    leadingIcon,
                    color: AppColors.white,
                    size: 22,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Flexible(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.white,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                const Icon(
                  Icons.arrow_forward_rounded,
                  color: AppColors.white,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SaviorButtonsRow extends StatelessWidget {
  const SaviorButtonsRow({
    super.key,
    required this.onHintsTap,
    required this.showTranslation,
    required this.onSubtitleToggle,
    required this.micState,
    required this.onMicStart,
    required this.onMicEnd,
    this.selectedHintLabel,
    this.showHintsButton = true,
    this.showRevealAnswerButton = false,
    this.onRevealAnswer,
    this.revealedAnswerLabel,
    this.subtitleToggleEnabled = true,
    this.expectsUserSpeech = true,
    this.onContinue,
    this.continueLabel,
    this.continueColor,
    this.continueHelperText,
    this.isClosingTurn = false,
    this.onEndLesson,
    this.closingLabel,
    this.closingHelperText,
    this.micNotice,
    this.onSkip,
    this.onTapMode,
    this.v2 = false,
  });

  /// "ไม่สะดวกพูด" (Tap Mode). Takes the left slot (over "คิดคำไม่ออก")
  /// whenever the turn can be tapped — the chips are the help there.
  final VoidCallback? onTapMode;

  final VoidCallback onHintsTap;
  final bool showTranslation;
  final VoidCallback onSubtitleToggle;
  final ChatCharacterState micState;
  final VoidCallback onMicStart;
  final VoidCallback onMicEnd;
  final String? selectedHintLabel;

  /// Missions / free talk, plus lesson Roleplay speak turns.
  final bool showHintsButton;

  /// Lesson Emoji Speak turns — reveal the English answer then advance.
  final bool showRevealAnswerButton;
  final VoidCallback? onRevealAnswer;
  final String? revealedAnswerLabel;

  /// False in Thai-teaching lessons (tutor text is already Thai) — the toggle is hidden.
  final bool subtitleToggleEnabled;

  /// When false the tutor asked the learner to listen, so the mic is replaced
  /// by a tap-to-continue button.
  final bool expectsUserSpeech;
  final VoidCallback? onContinue;

  /// Override for listen-only continue (e.g. Roleplay Intro → "เริ่ม Roleplay").
  final String? continueLabel;

  /// Accent for the continue button (defaults to banana yellow).
  final Color? continueColor;
  final String? continueHelperText;

  /// The tutor is speaking the closing line — offer a skip to the summary.
  final bool isClosingTurn;
  final VoidCallback? onEndLesson;

  /// Pronunciation lessons skip to a drill instead of the summary.
  final String? closingLabel;
  final String? closingHelperText;

  /// Soft mic feedback (e.g. no speech heard); small gray text under the mic.
  final String? micNotice;

  /// Repeat-after-me lesson turn — Skip replaces the subtitle toggle.
  final VoidCallback? onSkip;

  /// UI v2 lesson room: ink mic and quieter side controls.
  final bool v2;

  bool get _closingMode => isClosingTurn && onEndLesson != null;

  bool get _continueMode =>
      _closingMode || (!expectsUserSpeech && onContinue != null);

  bool get _showLeftSideButton =>
      showHintsButton || (showRevealAnswerButton && onRevealAnswer != null);

  @override
  Widget build(BuildContext context) {
    final String? helperText = _closingMode
        ? (closingHelperText ?? 'จบบทแล้ว — แตะเพื่อข้ามไปดูผลสรุป')
        : _continueMode
            ? continueHelperText
            : micNotice ??
                (showRevealAnswerButton && revealedAnswerLabel != null
                    ? 'พูดตามเฉลยได้เลย'
                    : null);
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        helperText == null ? AppSpacing.lg : AppSpacing.sm,
      ),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selectedHintLabel != null &&
                !_continueMode &&
                showHintsButton) ...[
              Text(
                'เลือกแล้ว: $selectedHintLabel',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.accentGreen,
                    ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            if (revealedAnswerLabel != null &&
                !_continueMode &&
                showRevealAnswerButton) ...[
              Text(
                'เฉลย: $revealedAnswerLabel',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.accentGreen,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (_continueMode) ...[
                  Expanded(
                    child: ContinueTurnButton(
                      onTap: _closingMode ? onEndLesson! : onContinue!,
                      label: _closingMode
                          ? (closingLabel ?? 'ดูผลสรุป')
                          : (continueLabel ?? 'แตะเพื่อไปต่อ'),
                      color:
                          _closingMode ? AppColors.accentGreen : continueColor,
                      leadingIcon: _closingMode && closingLabel == null
                          ? Icons.ssid_chart
                          : null,
                      enabled: _closingMode ||
                          micState != ChatCharacterState.thinking,
                    ),
                  ),
                  if (subtitleToggleEnabled) ...[
                    const SizedBox(width: AppSpacing.md),
                    SizedBox(
                      width: 96,
                      child: SideControlButton(
                        emoji: '👁️',
                        icon: showTranslation
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        label: showTranslation ? 'ปิดซับไทย' : 'เปิดซับไทย',
                        onTap: onSubtitleToggle,
                        active: showTranslation,
                      ),
                    ),
                  ],
                ] else ...[
                  Expanded(
                    child: onTapMode != null
                        ? SideControlButton(
                            emoji: '⌨️',
                            icon: Icons.keyboard_alt_outlined,
                            label: 'ไม่สะดวกพูด',
                            onTap: onTapMode,
                            enabled: micState == ChatCharacterState.idle ||
                                micState == ChatCharacterState.speaking ||
                                micState == ChatCharacterState.preparingSpeech,
                          )
                        : _showLeftSideButton
                            ? SideControlButton(
                                emoji: '💡',
                                icon: Icons.lightbulb_outline_rounded,
                                label: 'คิดคำไม่ออก',
                                onTap: showRevealAnswerButton
                                    ? (revealedAnswerLabel != null
                                        ? null
                                        : onRevealAnswer)
                                    : onHintsTap,
                                enabled: showRevealAnswerButton
                                    ? revealedAnswerLabel == null &&
                                        micState != ChatCharacterState.thinking
                                    : true,
                              )
                            : const SizedBox.shrink(),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  MicButton(
                    state: micState,
                    onLongPressStart: onMicStart,
                    onLongPressEnd: onMicEnd,
                    size: v2 ? 76 : 88,
                    inkBorder: v2,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: onSkip != null
                        ? SideControlButton(
                            emoji: '⏭️',
                            icon: Icons.skip_next_outlined,
                            label: 'ข้าม',
                            onTap: onSkip,
                            enabled: micState == ChatCharacterState.idle ||
                                micState == ChatCharacterState.speaking ||
                                micState == ChatCharacterState.preparingSpeech,
                          )
                        : subtitleToggleEnabled
                            ? SideControlButton(
                                emoji: '👁️',
                                icon: showTranslation
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                label: showTranslation
                                    ? 'ปิดซับไทย'
                                    : 'เปิดซับไทย',
                                onTap: onSubtitleToggle,
                                active: showTranslation,
                              )
                            : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
            if (helperText != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                helperText,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.mutedGray,
                    ),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Square side control next to a mic (lesson bar, New Words).
class SideControlButton extends StatelessWidget {
  const SideControlButton({
    super.key,
    required this.emoji,
    required this.label,
    required this.onTap,
    this.icon,
    this.active = false,
    this.enabled = true,
  });

  final String emoji;

  /// Monochrome outline icon shown instead of [emoji] when set.
  final IconData? icon;
  final String label;
  final VoidCallback? onTap;
  final bool active;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final effectiveActive = enabled && active;
    return Material(
      color: !enabled
          ? AppColors.creamBackground.withValues(alpha: 0.6)
          : effectiveActive
              ? AppColors.bananaYellow.withValues(alpha: 0.18)
              : AppColors.creamBackground,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 72,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: !enabled
                  ? AppColors.cardBorder.withValues(alpha: 0.6)
                  : effectiveActive
                      ? AppColors.bananaYellow
                      : AppColors.cardBorder,
              width: effectiveActive ? 1.5 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null)
                Icon(
                  icon,
                  size: 24,
                  color: enabled ? AppColors.charcoal : AppColors.mutedGray,
                )
              else
                Opacity(
                  opacity: enabled ? 1 : 0.45,
                  child: Text(emoji, style: AppTheme.emoji(22)),
                ),
              const SizedBox(height: 4),
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: enabled ? AppColors.charcoal : AppColors.mutedGray,
                      height: 1.2,
                    ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
