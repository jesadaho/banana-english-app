import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/feedback/correct_success_feedback.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/audio_playback_service.dart' show AudioPlaybackPhase;
import '../../../core/services/gemini_tts_voices.dart';
import '../../../core/services/tts_style_prompt.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/entities.dart'
    show MiniGameRewardResult, TtsMode;
import '../../clips/domain/clip_dictation.dart';
import '../../clips/presentation/clip_dictation_view.dart';
import '../../clips/presentation/clips_style.dart';
import '../../listen_answer/presentation/listen_up_stage.dart';
import '../../learn/data/foundation_path_providers.dart';
import '../../learn/domain/foundation_path.dart';
import '../../learn/learn_navigation.dart';
import '../../minigames/presentation/minigame_result_view.dart';
import '../../ui_v2/domain/ui_v2_game_result_copy.dart';
import '../../ui_v2/domain/ui_version.dart';
import '../../ui_v2/presentation/ui_v2_game_celebration.dart';
import '../../ui_v2/presentation/ui_v2_game_flow.dart';
import '../../ui_v2/presentation/ui_v2_game_result.dart';
import '../../ui_v2/presentation/ui_v2_game_share.dart';

/// One sentence of a chapter Listen Up (easy) drill.
class ListenDrillItem {
  const ListenDrillItem({
    required this.id,
    required this.text,
    required this.textTh,
    required this.fromConversation,
    this.speaker,
    this.audioUrl,
    this.voice,
    this.voicePrompt,
    this.review,
  });

  final String id;
  final String text;
  final String textTh;
  final bool fromConversation;
  final String? speaker;

  /// Banked clip: the conversation character's own file for conversation
  /// lines, Teacher B's lesson bank for taught sentences. Null → live TTS
  /// in [voice] / [voicePrompt].
  final String? audioUrl;
  final String? voice;
  final String? voicePrompt;

  /// Review from this earlier chapter number.
  final int? review;

  static ListenDrillItem? fromJson(Map<String, dynamic> json) {
    final text = (json['text'] as String? ?? '').trim();
    if (text.isEmpty) return null;
    return ListenDrillItem(
      id: json['id'] as String? ?? text,
      text: text,
      textTh: (json['textTh'] as String? ?? '').trim(),
      fromConversation: json['source'] == 'conversation',
      speaker: json['speaker'] as String?,
      audioUrl: _nonEmpty(json['audioUrl']),
      voice: _nonEmpty(json['voice']),
      voicePrompt: _nonEmpty(json['voicePrompt']),
      review: (json['review'] as num?)?.toInt(),
    );
  }

  static String? _nonEmpty(Object? raw) {
    final value = raw is String ? raw.trim() : '';
    return value.isEmpty ? null : value;
  }
}

/// One drill: its sentences + whether to show the Thai meaning up front.
class ListenDrillPack {
  const ListenDrillPack({required this.items, required this.showMeaning});

  final List<ListenDrillItem> items;

  /// Beginners (Ch 1–3): Thai shown before answering, not only after.
  final bool showMeaning;
}

/// `GET /mini-games/listen-drill/:poolId/deal` — the chapter's taught
/// sentences + the questions asked in its conversation (+ review lines).
final listenDrillItemsProvider =
    FutureProvider.autoDispose.family<ListenDrillPack, String>(
  (ref, poolId) async {
    final response = await ref
        .read(dioProvider)
        .get<Map<String, dynamic>>('/mini-games/listen-drill/$poolId/deal');
    return ListenDrillPack(
      items: [
        for (final raw in response.data?['items'] as List<dynamic>? ?? const [])
          if (raw is Map<String, dynamic>) ListenDrillItem.fromJson(raw),
      ].whereType<ListenDrillItem>().toList(),
      showMeaning: response.data?['showMeaning'] == true,
    );
  },
);

/// Learning-path node (A1, before the conversation): hear a sentence, tap
/// the words in order — clip Dictation style, TTS audio, no typing.
class ListenDrillScreen extends ConsumerWidget {
  const ListenDrillScreen({super.key, required this.poolId});

  final String poolId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final en = ContentLocaleResolver.isEnglish(ref.watch(contentLocaleProvider));
    final items = ref.watch(listenDrillItemsProvider(poolId));
    return items.when(
      data: (pack) => pack.items.isEmpty
          ? _Message(
              text: en ? 'No sentences yet.' : 'ยังไม่มีประโยคในบทนี้',
              onRetry: null,
            )
          : _ListenDrillPlay(
              poolId: poolId,
              items: pack.items,
              showMeaning: pack.showMeaning,
              en: en,
            ),
      loading: () => const Scaffold(
        backgroundColor: AppColors.creamBackground,
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (_, __) => _Message(
        text: en ? 'Could not load. Try again.' : 'โหลดไม่สำเร็จ ลองอีกครั้งนะ',
        onRetry: () => ref.invalidate(listenDrillItemsProvider(poolId)),
      ),
    );
  }
}

class _ListenDrillPlay extends ConsumerStatefulWidget {
  const _ListenDrillPlay({
    required this.poolId,
    required this.items,
    required this.en,
    this.showMeaning = false,
  });

  final String poolId;
  final List<ListenDrillItem> items;
  final bool en;
  final bool showMeaning;

  @override
  ConsumerState<_ListenDrillPlay> createState() => _ListenDrillPlayState();
}

class _ListenDrillPlayState extends ConsumerState<_ListenDrillPlay> {
  int _idx = 0;
  late DictationExercise _ex;
  late List<int?> _filled;
  List<bool>? _result;
  int _plays = 0;
  bool _speaking = false;

  /// Fetching / synthesising the clip (stage shows a loading pill).
  bool _loading = false;

  /// Sentences where the one hint was used (once per sentence, even on retry).
  final Set<int> _hintUsed = {};
  final math.Random _rng = math.Random();
  bool _hinted = false;
  int _hintsUsed = 0;

  /// Sentence index → right on the first check without a hint.
  final Map<int, bool> _firstTry = {};

  bool _finishing = false;
  bool _done = false;
  MiniGameRewardResult? _rewards;
  final Stopwatch _playClock = Stopwatch();
  UiV2GameResultCopy? _v2Copy;
  bool _leaving = false;
  bool _rewardsSettled = false;

  bool _useV2({bool watch = false}) => uiV2GameIntroApplies(
        version: watch
            ? ref.watch(uiVersionProvider)
            : ref.read(uiVersionProvider),
        itemId: widget.poolId,
        kind: FoundationNodeType.listenDrill,
        path: uiV2OwningPath(
          widget.poolId,
          foundation: (watch
                  ? ref.watch(foundationV2PathProvider)
                  : ref.read(foundationV2PathProvider))
              .valueOrNull,
          adventure: (watch
                  ? ref.watch(adventureA2PathProvider)
                  : ref.read(adventureA2PathProvider))
              .valueOrNull,
        ),
      );
  final AudioPlayer _sfx = AudioPlayer();
  final AudioPlayer _bgm = AudioPlayer();
  Timer? _autoNext;

  ListenDrillItem get _item => widget.items[_idx];

  /// `ref` throws inside [dispose]; keep the container for cleanup.
  late final ProviderContainer _container;

  @override
  void initState() {
    super.initState();
    _container = ProviderScope.containerOf(context, listen: false);
    _playClock.start();
    _ex = _build(0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_play());
    });
  }

  @override
  void dispose() {
    _autoNext?.cancel();
    unawaited(_container.read(audioPlaybackServiceProvider).stop());
    unawaited(_sfx.dispose());
    unawaited(_bgm.dispose());
    super.dispose();
  }

  DictationExercise _build(int i) {
    final text = widget.items[i].text;
    final ex = DictationExercise.fromText(
      text,
      seed: i * 7919 + text.length,
      level: 'A1',
      avoidOriginalOrder: true,
    );
    _filled = List<int?>.filled(ex.blankIndexes.length, null);
    _result = null;
    _plays = 0;
    _hinted = false;
    return ex;
  }

  /// Live fallback when the server sent no voice (older API).
  static String _voiceFor(ListenDrillItem item) =>
      item.voice ??
      (item.fromConversation
          ? GeminiTtsVoices.forNamedSpeaker(item.speaker) ??
              GeminiTtsVoices.maleNpc
          : GeminiTtsVoices.teacherDefault);

  static String? _promptFor(ListenDrillItem item) =>
      item.voicePrompt ?? (item.speaker == 'Max' ? TtsStylePrompt.max : null);

  Future<void> _play() async {
    final playback = ref.read(audioPlaybackServiceProvider);
    await playback.stop();
    if (!mounted) return;
    setState(() {
      _plays++;
      _loading = true;
      _speaking = false;
    });
    final done = Completer<void>();
    void finish() {
      if (!done.isCompleted) done.complete();
    }

    try {
      await playback.playTurn(
        textEn: _item.text,
        audioUrl: _item.audioUrl,
        // Not banked yet → device TTS (free) instead of live Gemini.
        ttsModeOverride:
            _item.audioUrl == null ? TtsMode.device : TtsMode.cloudGrpc,
        ttsVoiceOverride: _voiceFor(_item),
        ttsPromptOverride: _promptFor(_item),
        onComplete: finish,
        onTtsError: (_) => finish(),
        onPhaseChanged: (phase) {
          if (!mounted) return;
          setState(() {
            _loading = phase == AudioPlaybackPhase.loadingTts;
            _speaking = phase == AudioPlaybackPhase.speaking;
          });
        },
      );
      await done.future.timeout(const Duration(seconds: 20), onTimeout: () {});
    } catch (e) {
      debugPrint('Listen drill TTS failed: $e');
    }
    if (mounted) {
      setState(() {
        _speaking = false;
        _loading = false;
      });
    }
  }

  void _tapBank(int bankIdx) {
    if (_result != null || _plays == 0) return;
    final slot = _filled.indexOf(null);
    if (slot < 0 || _filled.contains(bankIdx)) return;
    HapticFeedback.selectionClick();
    setState(() => _filled[slot] = bankIdx);
  }

  void _tapBlank(int blank) {
    if (_result != null || _filled[blank] == null) return;
    setState(() => _filled[blank] = null);
  }

  bool get _canHint =>
      _result == null &&
      _plays > 0 &&
      !_hintUsed.contains(_idx) &&
      _filled.contains(null);

  /// One hint per sentence: the right word goes into a random empty blank.
  void _hint() {
    if (!_canHint) return;
    final empty = [
      for (var i = 0; i < _filled.length; i++)
        if (_filled[i] == null) i,
    ]..shuffle(_rng);
    for (final blank in empty) {
      final word = _ex.slots[_ex.blankIndexes[blank]].word;
      for (var b = 0; b < _ex.bank.length; b++) {
        if (!_filled.contains(b) &&
            dictationCore(_ex.bank[b]) == dictationCore(word)) {
          HapticFeedback.selectionClick();
          setState(() {
            _filled[blank] = b;
            _hintUsed.add(_idx);
            _hintsUsed++;
            _hinted = true;
          });
          return;
        }
      }
    }
  }

  void _check() {
    final answers = [for (final b in _filled) b == null ? null : _ex.bank[b]];
    final result = _ex.check(answers);
    final ok = result.every((r) => r);
    setState(() => _result = result);
    _firstTry.putIfAbsent(_idx, () => ok && !_hinted);
    if (ok) {
      unawaited(playCorrectSuccessSfx(_sfx));
      final at = _idx;
      _autoNext?.cancel();
      _autoNext = Timer(const Duration(milliseconds: 1400), () {
        if (mounted && _idx == at && _result != null) unawaited(_next());
      });
    } else {
      playWrongWarningHaptic();
    }
  }

  void _retry() {
    setState(() => _ex = _build(_idx));
    unawaited(_play());
  }

  Future<void> _next() async {
    _autoNext?.cancel();
    _firstTry.putIfAbsent(_idx, () => false);
    if (_idx < widget.items.length - 1) {
      setState(() {
        _idx++;
        _ex = _build(_idx);
      });
      await _play();
      return;
    }
    await _finish();
  }

  int get _correct => _firstTry.values.where((v) => v).length;

  Future<void> _finish() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    unawaited(ref.read(audioPlaybackServiceProvider).stop());
    try {
      final rewards = await ref.read(miniGameRepositoryProvider).complete(
            widget.poolId,
            correctCount: _correct,
            totalCount: widget.items.length,
            hintsUsed: _hintsUsed,
          );
      if (mounted) setState(() => _rewards = rewards);
      await rememberUiV2GameBadges(ref);
      await refreshLearnPaths(ref);
      ref.invalidate(userProfileProvider);
    } catch (e) {
      debugPrint('Listen drill complete failed: $e');
    }
    if (!mounted) return;
    setState(() {
      _finishing = false;
      _done = true;
      _rewardsSettled = true;
    });
    if (!_useV2()) {
      try {
        await _bgm.play(AssetSource('audio/intro_result_bgm.mp3'), volume: 0.85);
      } catch (_) {}
    }
  }

  Future<void> _playV2DingOnce() async {
    try {
      await _bgm.play(AssetSource('audio/lesson_result_ding.wav'));
    } catch (_) {}
  }

  Future<void> _continueV2() async {
    if (_leaving) return;
    setState(() => _leaving = true);
    if (!mounted) return;
    continueAfterUiV2Game(
      context,
      ref,
      contentId: widget.poolId,
      streak: _rewards?.streak,
      nextRoute: learnPathRouteAfter(widget.poolId) ?? '/train',
    );
  }

  Widget _buildV2(bool en) {
    final locale = ref.watch(contentLocaleProvider);
    final total = widget.items.length;
    final unit = en ? 'sentences' : 'ประโยค';
    final copy = _v2Copy ??= takeUiV2GameResultCopy(
      prefs: ref.read(sharedPreferencesProvider),
      tier: uiV2GameTierFor(correct: _correct, total: total),
      locale: locale,
      unit: unit,
    );
    const gameName = 'Listen Up';
    return UiV2GameCelebrationGate(
      celebrate: true,
      locale: locale,
      correct: _correct,
      total: total,
      rewards: uiV2GameCelebrationRewards(_rewards),
      rewardsSettled: _rewardsSettled,
      onResultShown: () => unawaited(_playV2DingOnce()),
      result: Scaffold(
      backgroundColor: const Color(0xFFFFFCF8),
      body: UiV2GameResultBody(
        locale: locale,
        gameName: gameName,
        unit: unit,
        correct: _correct,
        total: total,
        elapsedSec: _playClock.elapsed.inSeconds,
        copy: copy,
        misses: [
          for (var i = 0; i < total; i++)
            if (!(_firstTry[i] ?? false))
              UiV2GameMiss(
                text: widget.items[i].text,
                translation: widget.items[i].textTh,
              ),
        ],
        leaving: _leaving,
        onContinue: _continueV2,
        onReplay: () => context.go('/learn/listen-drill/${widget.poolId}/intro'),
        onSpeak: (text) => unawaited(ref.read(ttsServiceProvider).speak(text)),
        onShare: (origin) => unawaited(
          shareUiV2GameResult(
            context: context,
            locale: locale,
            sharePositionOrigin: origin,
            data: UiV2GameShareData(
              copy: copy,
              gameName: gameName,
              correct: _correct,
              total: total,
              english: en,
            ),
          ),
        ),
      ),
    ),
    );
  }

  void _continueAfterResult() {
    final next = learnPathRouteAfter(widget.poolId);
    if (next != null) {
      goLearnPathRoute(context, next);
      return;
    }
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final en = widget.en;
    if (_done) return _buildResult(en);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final checked = _result != null;
    final ok = checked && _result!.every((r) => r);
    final allFilled = !_filled.contains(null);
    final total = widget.items.length;
    final context2 = _item.review != null
        ? (en ? 'Review · Chapter ${_item.review}' : 'ทบทวนจากบท ${_item.review}')
        : null;
    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      body: SafeArea(
        child: Column(
          children: [
            // Same top bar as Listen Up: back, step / total, segments.
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: _DrillHeader(
                step: _idx + 1,
                total: total,
                done: _idx + (checked ? 1 : 0),
                onBack: () => context.pop(),
              ),
            ),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: [
                _Chip(
                  label: _nodeTitle(en),
                  icon: Icons.headphones_rounded,
                  textStyle: textStyle,
                ),
                if (context2 != null)
                  _Chip(label: context2, textStyle: textStyle, quiet: true),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Column(
                  children: [
                    Flexible(
                      flex: 5,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.charcoal.withValues(alpha: 0.12),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: ListenUpStage(
                            speaker: _item.speaker,
                            speaking: _speaking,
                            loading: _loading,
                            english: en,
                            onReplay: _speaking || _loading ? null : _play,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Flexible(
                      flex: 5,
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                en ? 'Listen and tap the words' : 'ฟัง แล้วแตะคำเรียงให้ถูก',
                                textAlign: TextAlign.center,
                                style: textStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: _DrillHeader.navy,
                                ),
                              ),
                              if (widget.showMeaning && !checked && _item.textTh.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                // Ch 1–3: know the meaning first, then match the sounds.
                                Text(
                                  _item.textTh,
                                  textAlign: TextAlign.center,
                                  style: AppTheme.thai(fontSize: 14, color: ClipColors.muted),
                                ),
                              ],
                              const SizedBox(height: AppSpacing.md),
                              DictationSlots(
                                ex: _ex,
                                filled: _filled,
                                result: _result,
                                onTapBlank: _tapBlank,
                                alignment: WrapAlignment.center,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              if (checked)
                                _Answer(item: _item, ok: ok)
                              else ...[
                                const Divider(height: 1, color: Color(0xFFF0EAE0)),
                                const SizedBox(height: AppSpacing.md),
                                AnimatedOpacity(
                                  opacity: _plays == 0 ? 0.35 : 1,
                                  duration: const Duration(milliseconds: 200),
                                  child: Wrap(
                                    alignment: WrapAlignment.center,
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      for (var b = 0; b < _ex.bank.length; b++)
                                        DictationWordChip(
                                          word: _ex.bank[b],
                                          used: _filled.contains(b),
                                          onTap: () => _tapBank(b),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: Row(
                children: [
                  if (!checked) ...[
                    _PillButton(
                      label: en ? 'Hint' : 'ใบ้',
                      icon: Icons.lightbulb_outline_rounded,
                      textStyle: textStyle,
                      onTap: _canHint ? _hint : null,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                  ] else if (!ok) ...[
                    _PillButton(
                      label: en ? 'Try again' : 'ลองอีกครั้ง',
                      icon: Icons.replay_rounded,
                      textStyle: textStyle,
                      onTap: _retry,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.bananaYellow,
                        foregroundColor: _DrillHeader.navy,
                        disabledBackgroundColor: const Color(0xFFEDE7DD),
                        disabledForegroundColor: const Color(0xFFB5ADA0),
                        minimumSize: const Size.fromHeight(56),
                        shape: const StadiumBorder(),
                        elevation: 0,
                      ),
                      onPressed: _finishing
                          ? null
                          : !checked
                              ? (allFilled ? _check : null)
                              : _next,
                      child: Text(
                        !checked
                            ? (en ? 'Check' : 'ตรวจคำตอบ')
                            : _idx == total - 1
                                ? (en ? 'Finish' : 'เสร็จแล้ว')
                                : (en ? 'Next' : 'ถัดไป'),
                        style: textStyle(fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The path node's name (e.g. "Listen Up" / "ฝึกฟัง").
  String _nodeTitle(bool en) {
    final path = activeLearnPathFor(widget.poolId);
    if (path != null) {
      for (final node in path.flatNodes) {
        if (node.poolId == widget.poolId || node.id == widget.poolId) {
          return en ? node.titleEn : node.titleTh;
        }
      }
    }
    return en ? 'Listen Up' : 'ฝึกฟัง';
  }

  Widget _buildResult(bool en) {
    if (_useV2(watch: true)) return _buildV2(en);
    final total = widget.items.length;
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    return MinigameResultView(
      theme: MinigameResultTheme.listenUp,
      correct: _correct,
      total: total,
      perfect: _correct == total,
      textStyle: textStyle,
      subtitle: _correct == total
          ? (en ? 'Every sentence right!' : 'ฟังถูกทุกประโยคเลย!')
          : (en
              ? 'You got $_correct out of $total first try'
              : 'ถูกตั้งแต่ครั้งแรก $_correct จาก $total ประโยค'),
      xpEarned: _rewards?.xpEarned ?? 0,
      seedsEarned: _rewards?.seedsEarned ?? 0,
      detailsTitle: en ? 'Sentences' : 'ประโยคในบทนี้',
      details: Column(
        children: [
          for (var i = 0; i < total; i++)
            MinigameResultRow(
              success: _firstTry[i] ?? false,
              text: widget.items[i].text,
              subtext: widget.items[i].textTh,
            ),
        ],
      ),
      playAgainLabel: en ? 'Play Again' : 'เล่นอีกครั้ง',
      onPlayAgain: () => context.go('/learn/listen-drill/${widget.poolId}'),
      primaryLabel: en ? 'Continue Learning' : 'เรียนต่อ',
      onPrimary: _continueAfterResult,
    );
  }
}

class _Answer extends StatelessWidget {
  const _Answer({required this.item, required this.ok});

  final ListenDrillItem item;
  final bool ok;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ok ? ClipColors.greenSoft : ClipColors.redSoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.text,
            style: AppTheme.latin(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: ok ? ClipColors.green : ClipColors.ink,
            ),
          ),
          if (item.textTh.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              item.textTh,
              style: AppTheme.thai(fontSize: 14, color: ClipColors.muted),
            ),
          ],
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, required this.onRetry});

  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      appBar: AppBar(backgroundColor: AppColors.creamBackground),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, style: AppTheme.thai(fontSize: 16)),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              FilledButton(onPressed: onRetry, child: const Text('ลองใหม่')),
            ],
          ],
        ),
      ),
    );
  }
}

/// Listen Up's top bar: back, "step / total", segmented progress.
class _DrillHeader extends StatelessWidget {
  const _DrillHeader({
    required this.step,
    required this.total,
    required this.done,
    required this.onBack,
  });

  final int step;
  final int total;
  final int done;
  final VoidCallback onBack;

  static const navy = Color(0xFF1E3A5F);

  @override
  Widget build(BuildContext context) {
    const side = 72.0;
    return Row(
      children: [
        SizedBox(
          width: side,
          child: Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: onBack,
              tooltip: 'Back',
              style: IconButton.styleFrom(foregroundColor: navy),
              icon: const Icon(Icons.arrow_back_rounded, size: 26),
            ),
          ),
        ),
        Expanded(
          child: Column(
            children: [
              Text(
                '$step / $total',
                style: AppTheme.latin(fontSize: 16, fontWeight: FontWeight.w800, color: navy),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: 148,
                child: Row(
                  children: [
                    for (var i = 0; i < total; i++) ...[
                      if (i > 0) const SizedBox(width: 3),
                      Expanded(
                        child: Container(
                          height: 6,
                          decoration: BoxDecoration(
                            color: i < done ? AppColors.bananaYellow : const Color(0xFFE8E0D4),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: side),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.textStyle, this.icon, this.quiet = false});

  final String label;
  final IconData? icon;
  final bool quiet;
  final TextStyle Function({double? fontSize, FontWeight? fontWeight, Color? color}) textStyle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: quiet ? AppColors.white : const Color(0xFFFFF3C4),
        border: quiet ? Border.all(color: AppColors.cardBorder) : null,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: _DrillHeader.navy),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: textStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _DrillHeader.navy),
          ),
        ],
      ),
    );
  }
}

/// White pill like Listen Up's hint button (dimmed when unavailable).
class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.label,
    required this.icon,
    required this.textStyle,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final TextStyle Function({double? fontSize, FontWeight? fontWeight, Color? color}) textStyle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Material(
      color: AppColors.white,
      shape: const StadiumBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Opacity(
          opacity: enabled ? 1 : 0.45,
          child: Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: ShapeDecoration(
              shape: StadiumBorder(side: BorderSide(color: AppColors.cardBorder)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 20, color: _DrillHeader.navy),
                const SizedBox(width: 6),
                Text(label, style: textStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _DrillHeader.navy)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
