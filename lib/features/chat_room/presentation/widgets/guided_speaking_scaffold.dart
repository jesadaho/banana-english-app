import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../domain/entities/entities.dart';
import 'emoji_option_grid.dart';

/// Guided Speaking — sentence stem + emoji cue(s) under the AI bubble.
///
/// Single cue (Explore City): stem + one large emoji.
/// Multi cards (e.g. Transport Hook / Work): stem + 2–4 tappable cards (STT bias only).
/// Includes a listen button for sentence stems like `I work at...`.
class GuidedSpeakingScaffold extends ConsumerStatefulWidget {
  const GuidedSpeakingScaffold({
    super.key,
    required this.prompt,
    this.selectedIndex,
    this.onSelect,
    this.revealedAnswer,
  });

  final GuidedSpeakingPrompt prompt;
  final int? selectedIndex;
  final ValueChanged<int>? onSelect;
  final String? revealedAnswer;

  @override
  ConsumerState<GuidedSpeakingScaffold> createState() =>
      _GuidedSpeakingScaffoldState();
}

class _GuidedSpeakingScaffoldState
    extends ConsumerState<GuidedSpeakingScaffold> {
  bool _isSpeaking = false;
  int _speakGeneration = 0;

  /// `ref` throws inside [dispose]; keep the container for cleanup.
  late final ProviderContainer _container;

  @override
  void initState() {
    super.initState();
    _container = ProviderScope.containerOf(context, listen: false);
  }

  @override
  void dispose() {
    _speakGeneration++;
    unawaited(_container.read(ttsServiceProvider).stop());
    super.dispose();
  }

  String? _listenText() {
    final revealed = widget.revealedAnswer?.trim();
    if (revealed != null && revealed.isNotEmpty) return revealed;

    final prompt = widget.prompt;
    final selected = widget.selectedIndex;

    if (prompt.hasMultipleOptions) {
      if (selected != null &&
          selected >= 0 &&
          selected < prompt.options.length) {
        final speak = prompt.options[selected].speak.trim();
        if (speak.isNotEmpty) return speak;
      }
      for (final option in prompt.options) {
        final speak = option.speak.trim();
        if (speak.isNotEmpty) return speak;
      }
    }

    final speak = prompt.speak.trim();
    if (speak.isNotEmpty) return speak;

    final stem = _cleanStemForTts(prompt.stem);
    return stem.isEmpty ? null : stem;
  }

  static String _cleanStemForTts(String stem) {
    return stem
        .replaceAll(RegExp(r'[._…]{2,}'), ' ')
        .replaceAll('_', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  Future<void> _toggleReadAloud() async {
    final text = _listenText();
    if (text == null || text.isEmpty) return;

    if (_isSpeaking) {
      _speakGeneration++;
      await ref.read(ttsServiceProvider).stop();
      if (mounted) setState(() => _isSpeaking = false);
      return;
    }

    _speakGeneration++;
    await ref.read(ttsServiceProvider).stop();
    await ref.read(audioPlaybackServiceProvider).stop();

    final generation = _speakGeneration;
    if (!mounted) return;
    setState(() => _isSpeaking = true);

    try {
      final ttsMode = ref.read(ttsModeProvider);
      await ref.read(ttsServiceProvider).speakHybrid(
        text,
        switchLanguages: ttsMode == TtsMode.deviceAuto,
        onComplete: () {
          if (generation != _speakGeneration || !mounted) return;
          setState(() => _isSpeaking = false);
        },
      );
    } catch (e) {
      debugPrint('Guided speaking read-aloud failed: $e');
      if (mounted && generation == _speakGeneration) {
        setState(() => _isSpeaking = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final prompt = widget.prompt;
    final canListen = _listenText() != null;

    if (prompt.hasMultipleOptions) {
      return _GuidedCardShell(
        canListen: canListen,
        isSpeaking: _isSpeaking,
        onReadAloud: _toggleReadAloud,
        child: _MultiGuidedSpeakingBody(
          prompt: prompt,
          selectedIndex: widget.selectedIndex,
          onSelect: widget.onSelect,
          revealedAnswer: widget.revealedAnswer,
        ),
      );
    }

    return _GuidedCardShell(
      canListen: canListen,
      isSpeaking: _isSpeaking,
      onReadAloud: _toggleReadAloud,
      child: _SingleGuidedSpeakingBody(
        prompt: prompt,
        revealedAnswer: widget.revealedAnswer,
      ),
    );
  }
}

class _GuidedCardShell extends StatelessWidget {
  const _GuidedCardShell({
    required this.child,
    required this.canListen,
    required this.isSpeaking,
    required this.onReadAloud,
  });

  final Widget child;
  final bool canListen;
  final bool isSpeaking;
  final VoidCallback onReadAloud;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: child),
          if (canListen) ...[
            const SizedBox(width: 2),
            _ReadAloudButton(
              isSpeaking: isSpeaking,
              onPressed: onReadAloud,
            ),
          ],
        ],
      ),
    );
  }
}

class _ReadAloudButton extends StatelessWidget {
  const _ReadAloudButton({
    required this.isSpeaking,
    required this.onPressed,
  });

  final bool isSpeaking;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'อ่านให้ฟัง',
      button: true,
      child: Material(
        color: isSpeaking
            ? AppColors.bananaYellow
            : AppColors.bananaYellow.withValues(alpha: 0.18),
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 28,
            height: 28,
            child: Icon(
              isSpeaking ? Icons.stop_rounded : Icons.volume_up_rounded,
              color: AppColors.charcoal,
              size: 16,
            ),
          ),
        ),
      ),
    );
  }
}

class _SingleGuidedSpeakingBody extends StatelessWidget {
  const _SingleGuidedSpeakingBody({
    required this.prompt,
    this.revealedAnswer,
  });

  final GuidedSpeakingPrompt prompt;
  final String? revealedAnswer;

  @override
  Widget build(BuildContext context) {
    final label = prompt.label?.trim();
    final answer = revealedAnswer?.trim();
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 2, 0, 2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (answer != null && answer.isNotEmpty) ...[
            Text(
              answer,
              textAlign: TextAlign.center,
              style: AppTheme.latin(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.accentGreen,
              ),
            ),
            const SizedBox(height: 12),
          ] else if (prompt.stem.trim().isNotEmpty) ...[
            Text(
              prompt.stem,
              textAlign: TextAlign.center,
              style: AppTheme.latin(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.charcoal,
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(prompt.emoji, style: const TextStyle(fontSize: 48)),
          if (label != null && label.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: AppTheme.latin(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.homeCtaBrown,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MultiGuidedSpeakingBody extends StatelessWidget {
  const _MultiGuidedSpeakingBody({
    required this.prompt,
    this.selectedIndex,
    this.onSelect,
    this.revealedAnswer,
  });

  final GuidedSpeakingPrompt prompt;
  final int? selectedIndex;
  final ValueChanged<int>? onSelect;
  final String? revealedAnswer;

  @override
  Widget build(BuildContext context) {
    final options = prompt.options;
    final answer = revealedAnswer?.trim();
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 2, 0, 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (answer != null && answer.isNotEmpty) ...[
            Text(
              answer,
              textAlign: TextAlign.center,
              style: AppTheme.latin(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.accentGreen,
              ),
            ),
            const SizedBox(height: 12),
          ] else if (prompt.stem.trim().isNotEmpty) ...[
            Text(
              prompt.stem,
              textAlign: TextAlign.center,
              style: AppTheme.latin(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.charcoal,
              ),
            ),
            const SizedBox(height: 12),
          ],
          emojiOptionsPreferGrid(options)
              ? EmojiOptionGrid(
                  options: options,
                  selectedIndex: selectedIndex,
                  onSelect: onSelect,
                )
              : Row(
                  children: [
                    for (var i = 0; i < options.length; i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      Expanded(
                        child: _GuidedOptionChip(
                          option: options[i],
                          selected: selectedIndex == i,
                          onTap: onSelect == null ? null : () => onSelect!(i),
                        ),
                      ),
                    ],
                  ],
                ),
        ],
      ),
    );
  }
}

class _GuidedOptionChip extends StatelessWidget {
  const _GuidedOptionChip({
    required this.option,
    required this.selected,
    this.onTap,
  });

  final EmojiChoiceOption option;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final label = option.label?.trim();
    return Material(
      color:
          selected ? AppColors.journeyProfileCard : AppColors.creamBackground,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppColors.homeCtaBrown : AppColors.cardBorder,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(option.emoji, style: const TextStyle(fontSize: 28)),
              if (label != null && label.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.latin(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.charcoal,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
