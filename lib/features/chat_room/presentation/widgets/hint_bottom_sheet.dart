import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/mixed_language_text.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../../domain/entities/entities.dart';
import '../../providers/chat_room_provider.dart';

class HintBottomSheet extends ConsumerStatefulWidget {
  const HintBottomSheet({
    super.key,
    required this.topicId,
    required this.onSelect,
    this.selectedHint,
  });

  final String topicId;
  final ValueChanged<HintOption> onSelect;
  final HintOption? selectedHint;

  @override
  ConsumerState<HintBottomSheet> createState() => _HintBottomSheetState();
}

class _HintBottomSheetState extends ConsumerState<HintBottomSheet> {
  List<HintOption> _hints = const [];
  bool _loading = true;
  String? _error;

  /// Hint id currently being read aloud via device TTS.
  String? _activeHintId;
  int _speakGeneration = 0;

  /// `ref` throws inside [dispose]; keep the container for cleanup.
  late final ProviderContainer _container;

  @override
  void initState() {
    super.initState();
    _container = ProviderScope.containerOf(context, listen: false);
    final cached = ref.read(chatRoomProvider(widget.topicId)).hints;
    if (cached.isNotEmpty) {
      _hints = cached;
      _loading = false;
    } else {
      _loadHints();
    }
  }

  @override
  void dispose() {
    _speakGeneration++;
    unawaited(_container.read(ttsServiceProvider).stop());
    super.dispose();
  }

  Future<void> _loadHints() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final notifier = ref.read(chatRoomProvider(widget.topicId).notifier);
    final result = await notifier.loadHints();

    if (!mounted) return;
    setState(() {
      _hints = result.hints;
      _loading = false;
      _error = result.hasHints
          ? null
          : (result.error ?? 'ยังไม่มีคำใบ้ในตอนนี้ ลองอีกครั้งนะ');
    });
  }

  Future<void> _toggleReadAloud(HintOption hint) async {
    if (_activeHintId == hint.id) {
      _speakGeneration++;
      await ref.read(ttsServiceProvider).stop();
      if (mounted) setState(() => _activeHintId = null);
      return;
    }

    _speakGeneration++;
    await ref.read(ttsServiceProvider).stop();
    // Avoid overlapping with the main chat character's voice.
    await ref.read(audioPlaybackServiceProvider).stop();

    final generation = _speakGeneration;
    if (!mounted) return;
    setState(() => _activeHintId = hint.id);

    try {
      final ttsMode = ref.read(ttsModeProvider);
      await ref.read(ttsServiceProvider).speakHybrid(
        hint.sentenceEn,
        switchLanguages: ttsMode == TtsMode.deviceAuto,
        onComplete: () {
          if (generation != _speakGeneration || !mounted) return;
          setState(() => _activeHintId = null);
        },
      );
    } catch (e) {
      debugPrint('Hint read-aloud failed: $e');
      if (mounted && generation == _speakGeneration) {
        setState(() => _activeHintId = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.cardBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'คิดคำไม่ออก? ลองประโยคนี้',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.md),
            Flexible(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const _HintSkeletonList();
    }

    if (_error != null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: AppTheme.thai(
              fontSize: 14,
              color: AppColors.mutedGray,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextButton.icon(
            onPressed: _loadHints,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('ลองอีกครั้ง'),
          ),
        ],
      );
    }

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final hint in _hints)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _HintCard(
                hint: hint,
                isSelected: widget.selectedHint?.id == hint.id,
                isSpeaking: _activeHintId == hint.id,
                onSelect: () => widget.onSelect(hint),
                onReadAloud: () => _toggleReadAloud(hint),
              ),
            ),
        ],
      ),
    );
  }
}

class _HintCard extends StatelessWidget {
  const _HintCard({
    required this.hint,
    required this.isSelected,
    required this.isSpeaking,
    required this.onSelect,
    required this.onReadAloud,
  });

  final HintOption hint;
  final bool isSelected;
  final bool isSpeaking;
  final VoidCallback onSelect;
  final VoidCallback onReadAloud;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected
          ? AppColors.bananaYellow.withValues(alpha: 0.3)
          : AppColors.creamBackground,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onSelect,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? AppColors.bananaYellow : AppColors.cardBorder,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hint.label,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: AppColors.mutedGray,
                          ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    MixedLanguageText(
                      text: hint.sentenceEn,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    if (hint.pronunciation != null &&
                        hint.pronunciation!.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        hint.pronunciation!,
                        style: AppTheme.thai(
                          fontSize: 13,
                          color: AppColors.accentGreen,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              _ReadAloudButton(
                isSpeaking: isSpeaking,
                onPressed: onReadAloud,
              ),
            ],
          ),
        ),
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
            width: 44,
            height: 44,
            child: Icon(
              isSpeaking ? Icons.stop_rounded : Icons.volume_up_rounded,
              color: AppColors.charcoal,
              size: 24,
            ),
          ),
        ),
      ),
    );
  }
}

class _HintSkeletonList extends StatelessWidget {
  const _HintSkeletonList();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.creamBackground,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LoadingShimmer(height: 12, width: 80),
                        SizedBox(height: AppSpacing.sm),
                        LoadingShimmer(height: 18),
                        SizedBox(height: 6),
                        LoadingShimmer(height: 12, width: 140),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.bananaYellow.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
