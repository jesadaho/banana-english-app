import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lottie/lottie.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../data/foundation_path_providers.dart';
import '../../data/skip_quiz_repository.dart';
import '../../learn_navigation.dart';

class SkipQuizResultScreen extends ConsumerStatefulWidget {
  const SkipQuizResultScreen({
    super.key,
    required this.chapterId,
    required this.args,
  });

  final String chapterId;
  final SkipQuizResultArgs? args;

  @override
  ConsumerState<SkipQuizResultScreen> createState() =>
      _SkipQuizResultScreenState();
}

class _SkipQuizResultScreenState extends ConsumerState<SkipQuizResultScreen> {
  static const _navy = Color(0xFF1E3A5F);

  final AudioPlayer _bgmPlayer = AudioPlayer();
  bool _bgmStarted = false;
  bool _submitting = true;
  SkipQuizCompleteResult? _complete;
  String? _error;

  SkipQuizResultArgs get _args =>
      widget.args ??
      SkipQuizResultArgs(
        chapterId: widget.chapterId,
        attemptId: '',
        correctCount: 0,
        totalCount: 0,
      );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_playBgmOnce());
      unawaited(_submit());
    });
  }

  Future<void> _submit() async {
    final args = _args;
    if (args.attemptId.isEmpty) {
      setState(() {
        _submitting = false;
        _error = 'Missing attempt';
      });
      return;
    }
    try {
      final result = await ref.read(skipQuizRepositoryProvider).complete(
            chapterId: args.chapterId,
            attemptId: args.attemptId,
            correctCount: args.correctCount,
          );
      await refreshLearnPaths(ref);
      ref.invalidate(userProfileProvider);
      if (!mounted) return;
      setState(() {
        _complete = result;
        _submitting = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = 'failed';
      });
    }
  }

  @override
  void dispose() {
    unawaited(_bgmPlayer.dispose());
    super.dispose();
  }

  Future<void> _playBgmOnce() async {
    if (_bgmStarted) return;
    _bgmStarted = true;
    try {
      await _bgmPlayer.setReleaseMode(ReleaseMode.release);
      await _bgmPlayer.play(
        AssetSource('audio/intro_result_bgm.mp3'),
        volume: 0.85,
      );
    } catch (e) {
      debugPrint('Skip quiz result BGM failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final passed = _complete?.passed ?? false;
    final correct = _complete?.correctCount ?? _args.correctCount;
    final total = _complete?.totalCount ?? _args.totalCount;
    final ratio = total == 0 ? 0.0 : correct / total;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) goLearnBasics(context);
      },
      child: Scaffold(
        backgroundColor: AppColors.creamBackground,
        body: Stack(
          fit: StackFit.expand,
          children: [
            if (passed)
              IgnorePointer(
                child: Lottie.asset(
                  'assets/lottie/intro_result_confetti.lottie',
                  fit: BoxFit.cover,
                  repeat: false,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: _submitting
                    ? const Center(child: CircularProgressIndicator())
                    : Column(
                        children: [
                          const Spacer(),
                          Text(
                            _error != null
                                ? '⚠️'
                                : passed
                                    ? '🎉'
                                    : '😅',
                            style: const TextStyle(fontSize: 64),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            _error != null
                                ? (en
                                    ? 'Could not save result'
                                    : 'บันทึกผลไม่ได้')
                                : passed
                                    ? (en
                                        ? 'Chapter unlocked!'
                                        : 'ปลดล็อกบทแล้ว!')
                                    : (en
                                        ? 'Not quite — try again'
                                        : 'ยังไม่ผ่าน — ลองใหม่ได้'),
                            textAlign: TextAlign.center,
                            style: textStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: _navy,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            en
                                ? 'Score $correct / $total (${(ratio * 100).round()}%) · need over 75%'
                                : 'ได้ $correct / $total (${(ratio * 100).round()}%) · ต้องเกิน 75%',
                            textAlign: TextAlign.center,
                            style: textStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: AppColors.mutedGray,
                            ),
                          ),
                          const Spacer(),
                          PrimaryButton(
                            label: en ? 'Back to path' : 'กลับไปแผนที่',
                            onPressed: () => goLearnBasics(context),
                          ),
                          if (!passed && _error == null) ...[
                            const SizedBox(height: AppSpacing.sm),
                            TextButton(
                              onPressed: () => goLearnBasics(context),
                              child: Text(
                                en
                                    ? 'Try again from the map'
                                    : 'ลองใหม่จากแผนที่',
                                style: textStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: _navy,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
