import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/groq_stt_service.dart';
import '../../../core/services/mic_session_flow.dart';
import '../../../core/services/mini_game_mic.dart';
import '../../../core/spoken_count.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/mic_side_button.dart';
import '../../../core/widgets/hold_to_speak_mic_button.dart';
import '../../../domain/entities/entities.dart';
import '../../home/presentation/widgets/out_of_bananas_sheet.dart';
import '../../learn/data/foundation_path_providers.dart';
import '../../learn/learn_navigation.dart';
import '../../ui_v2/presentation/ui_v2_chrome.dart';
import '../../ui_v2/presentation/ui_v2_game_flow.dart';
import '../data/story_talk_access.dart';
import '../domain/story_talk.dart';
import 'story_talk_story.dart';

/// [ending] is a scene after the last answer, without the panel.
enum _Phase { title, film, chat, ending, done }

enum _Mic { idle, preparing, listening, checking }

/// Story Talk: a short animated scene, then three spoken answers to a friend.
///
/// The answer is never shown first; "Hint" gives the opening words, then the
/// whole sentence. After two misses (or without a microphone) the learner
/// can move on. Every start costs a banana, replays included;
/// trying a sentence again does not.
class StoryTalkScreen extends ConsumerStatefulWidget {
  const StoryTalkScreen({super.key, required this.storyId});

  final String storyId;

  @override
  ConsumerState<StoryTalkScreen> createState() => _StoryTalkScreenState();
}

class _StoryTalkScreenState extends ConsumerState<StoryTalkScreen>
    with SingleTickerProviderStateMixin
    implements StoryStage {
  static const _maxMisses = 2;

  late final _scene = StoryTalkStory.of(widget.storyId);
  final _voice = AudioPlayer();

  /// Two, so a sound does not cut the one before it.
  final _sfx = [AudioPlayer(), AudioPlayer()];
  int _nextSfx = 0;
  final _clock = ValueNotifier<double>(0);
  final _sceneKey = GlobalKey();
  late final Ticker _ticker;
  MicSessionFlow? _micFlow;

  _Phase _phase = _Phase.title;
  _Mic _mic = _Mic.idle;
  int? _bananaCost;
  bool _loadingAccess = true;
  bool _starting = false;
  String? _accessError;

  /// Clock time the film started; null while the title card is up.
  double? _filmStart;
  int _cue = 0;

  /// Bumped on replay and dispose so a stale reply cannot continue.
  int _run = 0;

  StoryLine? _line;
  double _lineStart = -9;
  StoryText? _caption;

  bool _replying = false;
  bool _passed = false;
  int _hint = 0;
  int _misses = 0;
  StoryText? _nudge;

  int _spoken = 0;
  int _hintsUsed = 0;
  bool _reported = false;
  bool _isReplay = false;
  bool _settled = false;
  bool _leaving = false;
  MiniGameRewardResult? _rewards;

  bool get _en =>
      ContentLocaleResolver.isEnglish(ref.read(contentLocaleProvider));
  double get _film => _filmStart == null ? 0 : _clock.value - _filmStart!;
  String _t(StoryText text) => _en ? text.en : text.th;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
    unawaited(_loadAccess());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) warmUpMiniGameMic(ref);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scene.still = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void dispose() {
    _run++;
    _ticker.dispose();
    _clock.dispose();
    unawaited(_voice.dispose());
    for (final player in _sfx) {
      unawaited(player.dispose());
    }
    super.dispose();
  }

  // ─── Film ─────────────────────────────────────────────────────────────

  void _tick(Duration elapsed) {
    final now = elapsed.inMicroseconds / 1e6;
    _scene.mouth = _line?.mouthAt(now - _lineStart) ?? 0;
    _clock.value = now;
    if (_phase != _Phase.film) return;
    final cues = _scene.cues;
    while (_cue < cues.length && _film >= cues[_cue].at) {
      final cue = cues[_cue++];
      if (cue.effect case final name?) effect(name);
      if (cue.caption != null || cue.clear) {
        setState(() => _caption = cue.caption);
      }
      if (cue.line case final line?) say(line);
    }
    if (_film >= _scene.chatAt) _openChat();
  }

  Future<void> _loadAccess() async {
    try {
      final cost =
          await ref.read(storyTalkAccessProvider).bananaCost(widget.storyId);
      if (!mounted) return;
      setState(() {
        _bananaCost = cost;
        _loadingAccess = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingAccess = false;
        _accessError = _en
            ? 'Could not check the story price.'
            : 'ตรวจจำนวนกล้วยไม่สำเร็จ';
      });
    }
  }

  void _retryAccess() {
    setState(() {
      _bananaCost = null;
      _accessError = null;
      _loadingAccess = true;
    });
    unawaited(_loadAccess());
  }

  Future<void> _begin() async {
    final cost = _bananaCost;
    if (_starting || cost == null) return;
    setState(() {
      _starting = true;
      _accessError = null;
    });
    try {
      final paid = await ref.read(storyTalkAccessProvider).start(
            widget.storyId,
            maxBananaCost: cost,
          );
      if (!mounted) return;
      if (paid > 0) ref.invalidate(userProfileProvider);
      _start();
    } on DioException catch (error) {
      if (!mounted) return;
      final status = error.response?.statusCode;
      if (status == 400 && cost > 0) {
        ref.invalidate(userProfileProvider);
        unawaited(showOutOfBananasSheet(context, cost: cost));
      } else if (status == 409) {
        _retryAccess();
      } else {
        _showStartError();
      }
    } catch (_) {
      if (mounted) _showStartError();
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  void _showStartError() {
    setState(() {
      _accessError = _en
          ? 'Could not start. Please try again.'
          : 'เริ่มเรื่องไม่ได้ ลองอีกครั้งนะ';
    });
  }

  void _start() {
    _run++;
    unawaited(_voice.stop());
    _scene.begin();
    setState(() {
      _phase = _Phase.film;
      _filmStart = _clock.value;
      _cue = 0;
      _line = null;
      _caption = null;
      _replying = false;
      _spoken = 0;
      _hintsUsed = 0;
      _isReplay = _reported;
      if (!_reported) _settled = false;
      _resetQuestion();
    });
    _log('story_talk_started');
    if (_scene.still) _skipFilm();
  }

  void _skipFilm() {
    if (_phase != _Phase.film) return;
    final asked = _film >= _scene.askAt;
    _stopEffects();
    _caption = null;
    _filmStart = _clock.value - _scene.chatAt;
    if (!asked) say(_scene.opening);
    _openChat();
  }

  void _openChat() {
    _scene.openChat(_clock.value);
    setState(() => _phase = _Phase.chat);
  }

  // ─── Sound ────────────────────────────────────────────────────────────

  Future<void> _play(AudioPlayer player, String asset) async {
    try {
      await player.stop();
      await player.play(AssetSource(asset));
    } catch (e) {
      debugPrint('Story Talk sound failed: $e');
    }
  }

  void _stopEffects() {
    for (final player in _sfx) {
      unawaited(player.stop());
    }
  }

  // ─── Stage ────────────────────────────────────────────────────────────

  @override
  double get clock => _clock.value;

  @override
  Size? get size => _sceneKey.currentContext?.size;

  @override
  void effect(String name) => unawaited(
      _play(_sfx[_nextSfx++ % _sfx.length], 'audio/story_talk/$name.mp3'));

  @override
  void say(StoryLine line) {
    setState(() {
      _line = line;
      _lineStart = _clock.value;
    });
    unawaited(_play(_voice, line.asset));
  }

  @override
  void caption(StoryText? text) => setState(() {
        _line = null;
        _caption = text;
      });

  @override
  void hidePanel() => setState(() => _phase = _Phase.ending);

  @override
  Future<bool> wait(double seconds) =>
      _wait(Duration(milliseconds: (seconds * 1000).round()), _run);

  // ─── Speaking ─────────────────────────────────────────────────────────

  bool get _canSpeak =>
      _phase == _Phase.chat && !_replying && _mic != _Mic.checking;

  Future<void> _micDown() async {
    if (!_canSpeak || _mic != _Mic.idle) return;
    logMicPressed(ref, 'story_talk');
    // The friend must not be recorded as the learner.
    unawaited(_voice.stop());
    _lineStart = -9;
    setState(() {
      _mic = _Mic.preparing;
      _nudge = null;
    });
    final flow = _micFlow ??= miniGameMicFlow(ref);
    final run = _run;
    try {
      final ok = await flow.begin(onPhaseChanged: (phase) {
        if (!mounted || run != _run) return;
        setState(() => _mic = switch (phase) {
              MicSessionPhase.listening => _Mic.listening,
              MicSessionPhase.preparing => _Mic.preparing,
              MicSessionPhase.idle => _Mic.idle,
            });
        _scene.listening = phase == MicSessionPhase.listening;
      });
      if (!mounted || run != _run) return;
      if (!ok) {
        _missed((
          en: 'Allow the microphone to talk to ${_scene.friend}',
          th: 'เปิดสิทธิ์ไมโครโฟนก่อนนะ จะได้คุยกับ ${_scene.friend}',
        ));
        return;
      }
      if (flow.consumeReleasePending()) await _micUp();
    } catch (_) {
      if (!mounted || run != _run) return;
      _missed((
        en: 'The microphone did not start',
        th: 'ไมค์ยังไม่พร้อม ลองอีกครั้ง',
      ));
    }
  }

  Future<void> _micUp() async {
    if (_mic == _Mic.preparing) {
      _micFlow?.noteReleaseWhilePreparing();
      return;
    }
    if (_mic != _Mic.listening) return;
    _scene.listening = false;
    setState(() => _mic = _Mic.checking);
    final run = _run;
    final step = _scene.step;
    try {
      final heard = await ref.read(groqSttServiceProvider).stopAndTranscribe(
            expectedWords: _scene.expectedWords,
            likelyPhrase: _scene.likelyPhrase,
          );
      if (!mounted || run != _run) return;
      recordMinigameSpoken(ref, heard);
      final nudge = _scene.judge(heard);
      _log('story_talk_answered', {
        'step': step + 1,
        'correct': nudge == null,
        'hint': _hint,
      });
      if (nudge != null) {
        _missed(nudge);
        return;
      }
      _spoken++;
      unawaited(_accept());
    } on SttException catch (e) {
      if (mounted && run == _run) _missed((en: e.message, th: e.message));
    } catch (_) {
      if (mounted && run == _run) {
        _missed((
          en: 'I could not hear you',
          th: 'ไม่ได้ยินเสียง ลองพูดอีกครั้ง',
        ));
      }
    }
  }

  void _missed(StoryText nudge) {
    _scene.listening = false;
    setState(() {
      _mic = _Mic.idle;
      _nudge = nudge;
      _misses++;
    });
  }

  void _showHint() {
    if (_hint > 1 || _replying) return;
    setState(() {
      _hint++;
      _hintsUsed++;
      _nudge = null;
    });
  }

  void _pick(StoryChoice choice) {
    if (!_canSpeak || _mic != _Mic.idle || choice.selected) return;
    choice.pick();
    setState(_resetQuestion);
  }

  void _resetQuestion() {
    _mic = _Mic.idle;
    _passed = false;
    _hint = 0;
    _misses = 0;
    _nudge = null;
  }

  /// The sentence is done (said, or moved past): the friend reacts and asks the next.
  Future<void> _accept() async {
    if (_replying) return;
    final run = _run;
    final step = _scene.step;
    effect('good');
    _scene.reactAt = _clock.value;
    setState(() {
      _mic = _Mic.idle;
      _replying = true;
      _passed = true;
      _nudge = null;
      _line = null;
    });
    if (!await _wait(const Duration(milliseconds: 750), run)) return;
    final last = step == storyTalkSteps - 1;
    if (last) unawaited(_report());
    if (!await _scene.reply(this) || !mounted) return;
    if (!last) {
      _scene.step = step + 1;
      setState(() {
        _replying = false;
        _resetQuestion();
      });
      return;
    }
    setState(() => _phase = _Phase.done);
  }

  Future<bool> _wait(Duration time, int run) async {
    await Future<void>.delayed(time);
    return mounted && run == _run;
  }

  // ─── Finishing ────────────────────────────────────────────────────────

  Future<void> _report() async {
    if (_reported) return;
    _reported = true;
    _log('story_talk_completed', {'spoken': _spoken, 'hints': _hintsUsed});
    try {
      Future<MiniGameRewardResult> send() =>
          ref.read(miniGameRepositoryProvider).complete(
                'story_bites:${widget.storyId}',
                correctCount: _spoken,
                totalCount: storyTalkSteps,
                hintsUsed: _hintsUsed,
              );
      MiniGameRewardResult rewards;
      try {
        rewards = await send();
      } catch (_) {
        // Playing again to save it would cost a banana, so try once more here.
        await Future<void>.delayed(const Duration(seconds: 1));
        if (!mounted) return;
        rewards = await send();
      }
      if (!mounted) return;
      setState(() => _rewards = rewards);
      await rememberUiV2GameBadges(ref);
      if (!mounted) return;
      await refreshLearnPaths(ref);
      ref.invalidate(userProfileProvider);
    } catch (e) {
      // Let "Play again" send it once more.
      _reported = false;
      debugPrint('Story Talk complete failed: $e');
    }
    if (mounted) setState(() => _settled = true);
  }

  void _continue() {
    if (_leaving) return;
    setState(() => _leaving = true);
    unawaited(_voice.stop());
    continueAfterUiV2Game(
      context,
      ref,
      contentId: widget.storyId,
      streak: _rewards?.streak,
      nextRoute: learnPathRouteAfter(widget.storyId) ?? '/train',
    );
  }

  void _log(String name, [Map<String, Object> params = const {}]) =>
      unawaited(ref
          .read(analyticsServiceProvider)
          .log(name, {'story': widget.storyId, ...params}));

  // ─── UI ───────────────────────────────────────────────────────────────

  CustomPainter _painter() => _scene.painter(film: _film, clock: _clock.value);

  TextStyle _style(double size, {FontWeight? weight, Color? color}) =>
      (_en ? AppTheme.latin : AppTheme.thai)(
        fontSize: size,
        fontWeight: weight,
        color: color ?? UiV2Colors.ink,
        height: 1.4,
      );

  @override
  Widget build(BuildContext context) {
    ref.watch(contentLocaleProvider);
    _scene.english = _en;
    final top = MediaQuery.paddingOf(context).top;
    final line = _line;
    return Scaffold(
      backgroundColor: const Color(0xFFF6E3BC),
      body: LayoutBuilder(
        builder: (context, box) => Stack(
          children: [
            Positioned.fill(
              child: Semantics(
                image: true,
                label: _t(_scene.picture),
                child: RepaintBoundary(
                  child: ValueListenableBuilder<double>(
                    valueListenable: _clock,
                    builder: (_, __, ___) =>
                        CustomPaint(key: _sceneKey, painter: _painter()),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 12,
              top: top + 8,
              child: UiV2RoundBack(onPressed: () => leaveLearnOverlay(context)),
            ),
            if (_phase == _Phase.film)
              Positioned(
                right: 12,
                top: top + 6,
                child: TextButton(
                  onPressed: _skipFilm,
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: .9),
                    minimumSize: const Size(64, 44),
                    shape: const StadiumBorder(),
                  ),
                  child: Text(_en ? 'Skip' : 'ข้าม', style: _style(15)),
                ),
              ),
            Positioned(
              left: 20,
              right: 20,
              top: top + 58,
              child: IgnorePointer(
                child: _Column(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: line != null
                        ? _FriendBubble(
                            key: ValueKey(line.clip),
                            line: line,
                            thai: !_en,
                          )
                        : _caption != null
                            ? Container(
                                key: ValueKey(_caption),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: .92),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Text(
                                  _t(_caption!),
                                  textAlign: TextAlign.center,
                                  style: _style(17, weight: FontWeight.w600),
                                ),
                              )
                            : const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: AnimatedSwitcher(
                duration: Duration(milliseconds: _scene.still ? 0 : 340),
                switchInCurve: Curves.easeOutCubic,
                transitionBuilder: (child, animation) => SlideTransition(
                  position: Tween(begin: const Offset(0, 1), end: Offset.zero)
                      .animate(animation),
                  child: child,
                ),
                child: switch (_phase) {
                  _Phase.title => _sheet('title', null, _titleCard()),
                  _Phase.film || _Phase.ending => const SizedBox.shrink(),
                  _Phase.chat || _Phase.done => _sheet(
                      'chat',
                      (box.maxHeight * .36).clamp(284.0, 380.0),
                      _phase == _Phase.done
                          ? [Expanded(child: _fit(_doneCard(), height: 260))]
                          : _question(),
                    ),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sheet(String key, double? height, List<Widget> children) => Container(
        key: ValueKey(key),
        width: double.infinity,
        height: height,
        padding: EdgeInsets.fromLTRB(
            20, 18, 20, 16 + MediaQuery.paddingOf(context).bottom * .6),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: _Column(
            child: Column(mainAxisSize: MainAxisSize.min, children: children)),
      );

  /// Shrinks a little when the panel is too short, as on small phones. With a
  /// [height] it fills the panel, but never less than that.
  Widget _fit(List<Widget> children, {double? height}) => LayoutBuilder(
        builder: (context, box) => FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: box.maxWidth,
            height: height == null ? null : math.max(height, box.maxHeight),
            child: Column(mainAxisSize: MainAxisSize.min, children: children),
          ),
        ),
      );

  List<Widget> _titleCard() => [
        Text(_t(_scene.title), style: _style(25, weight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(
          _en
              ? 'Story Talk · Answer ${_scene.friend} in 3 short sentences'
              : 'Story Talk · ช่วยตอบ ${_scene.friend} 3 ประโยคสั้นๆ',
          textAlign: TextAlign.center,
          style: _style(15, color: UiV2Colors.muted),
        ),
        const SizedBox(height: 18),
        UiV2PrimaryButton(
          label: _loadingAccess || _starting
              ? (_en ? 'Loading…' : 'กำลังโหลด…')
              : _bananaCost == null
                  ? (_en ? 'Try again' : 'ลองอีกครั้ง')
                  : (_en ? 'Start the story' : 'เริ่มเรื่อง'),
          cost: _bananaCost,
          onPressed: _loadingAccess || _starting
              ? null
              : _bananaCost == null
                  ? _retryAccess
                  : _begin,
        ),
        const SizedBox(height: 6),
        if (_accessError case final message?)
          Text(message, style: _style(14, color: UiV2Colors.warnFg)),
      ];

  List<Widget> _question() {
    final answer = _scene.answer;
    final choices = _scene.choices(_clock.value);
    final guide = _en ? null : _scene.guideTh;
    final text = _passed
        ? '✓ ${answer.full}'
        : switch (_hint) {
            0 => null,
            1 => answer.start,
            _ => _scene.fullHint,
          };
    final stuck = _misses >= _maxMisses && !_replying && _mic == _Mic.idle;
    return [
      Text(_t(_scene.ask),
          textAlign: TextAlign.center,
          style: _style(15, color: UiV2Colors.muted)),
      const SizedBox(height: 10),
      if (choices.isNotEmpty) ...[
        Row(
          children: [
            for (final (i, choice) in choices.indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _PersonChip(
                  label: _t(choice.label),
                  selected: choice.selected,
                  onTap: () => _pick(choice),
                  style: _style(16, weight: FontWeight.w600),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
      ],
      Expanded(
        // Everything at once is taller than a small phone's panel.
        child: _fit([
          if (guide != null && !_passed)
            Text(
              guide,
              style: _style(18, weight: FontWeight.w600),
            ),
          if (text != null)
            FittedBox(
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: AppTheme.latin(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                  color: _passed ? UiV2Colors.doneFg : UiV2Colors.ink,
                ),
              ),
            ),
          if (_nudge != null)
            Text(
              _t(_nudge!),
              textAlign: TextAlign.center,
              maxLines: choices.isEmpty ? 2 : 1,
              overflow: TextOverflow.ellipsis,
              style: _style(14, color: UiV2Colors.warnFg),
            ),
        ]),
      ),
      Row(
        children: [
          Expanded(
            child: MicSideButton(
              icon: Icons.lightbulb_outline_rounded,
              label: _hint >= 1
                  ? (_en ? 'Show answer' : 'ดูเฉลย')
                  : (_en ? 'Hint' : 'คำใบ้'),
              hidden: _mic == _Mic.listening,
              onTap: _hint < 2 && !_replying && _mic == _Mic.idle
                  ? _showHint
                  : null,
            ),
          ),
          SizedBox(
            width: 96,
            height: 80,
            child: Center(
              child: _mic == _Mic.checking
                  ? const SizedBox(
                      width: 34,
                      height: 34,
                      child: CircularProgressIndicator(
                          strokeWidth: 3, color: UiV2Colors.gold),
                    )
                  : Opacity(
                      opacity: _replying ? .35 : 1,
                      child: Semantics(
                        button: true,
                        label: ContentLocaleResolver.sayItTapToSpeak(
                            ref.read(contentLocaleProvider)),
                        child: HoldToSpeakMicButton(
                          size: 72,
                          idleColor: AppColors.bananaYellow,
                          phase: holdToSpeakPhase(
                            isPreparing: _mic == _Mic.preparing,
                            isListening: _mic == _Mic.listening,
                          ),
                          enabled: _canSpeak,
                          onLongPressStart: () => unawaited(_micDown()),
                          onLongPressEnd: () => unawaited(_micUp()),
                        ),
                      ),
                    ),
            ),
          ),
          Expanded(
            child: stuck
                ? MicSideButton(
                    icon: Icons.arrow_forward_rounded,
                    label: _en ? 'Move on' : 'ไปต่อ',
                    onTap: () => unawaited(_accept()),
                  )
                : const SizedBox(height: 44),
          ),
        ],
      ),
      const SizedBox(height: 4),
      Text(
        switch (_mic) {
          _Mic.checking => _en ? 'Checking...' : 'กำลังตรวจ...',
          _Mic.listening => _en ? 'Listening...' : 'กำลังฟัง...',
          _ => _replying
              ? ''
              : ContentLocaleResolver.sayItTapToSpeak(
                  ref.read(contentLocaleProvider)),
        },
        style: _style(14, color: UiV2Colors.muted),
      ),
    ];
  }

  List<Widget> _doneCard() {
    final xp = _isReplay ? 0 : (_rewards?.xpEarned ?? 0);
    return [
      const Spacer(),
      Text(
          _en
              ? 'You talked with ${_scene.friend}!'
              : 'คุยกับ ${_scene.friend} สำเร็จ!',
          style: _style(24, weight: FontWeight.w700)),
      const SizedBox(height: 2),
      Text(
        _spoken == 0
            ? (_en ? 'Come back and say it out loud' : 'ไว้กลับมาลองพูดกันนะ')
            : (_en
                ? 'You said $_spoken of $storyTalkSteps sentences in English'
                : 'พูดภาษาอังกฤษได้ $_spoken จาก $storyTalkSteps ประโยค'),
        textAlign: TextAlign.center,
        style: _style(15, color: UiV2Colors.muted),
      ),
      if (xp > 0) ...[
        const SizedBox(height: 8),
        Text('+$xp XP',
            style: AppTheme.latin(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: UiV2Colors.gold)),
      ],
      const Spacer(),
      UiV2PrimaryButton(
        label: _en ? 'Continue' : 'ต่อไป',
        onPressed: _settled && !_leaving ? _continue : null,
      ),
      const SizedBox(height: 6),
      TextButton(
        onPressed: !_settled || _leaving || _loadingAccess || _starting
            ? null
            : _bananaCost == null
                ? _retryAccess
                : _begin,
        style: TextButton.styleFrom(minimumSize: const Size(120, 44)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(_accessError ?? (_en ? 'Play again' : 'เล่นอีกครั้ง'),
              style: _style(15,
                  weight: FontWeight.w600,
                  color: _accessError == null
                      ? UiV2Colors.muted
                      : UiV2Colors.warnFg)),
          if ((_bananaCost ?? 0) > 0) ...[
            const SizedBox(width: 8),
            Image.asset('assets/images/ui_v2/banana_icon.webp',
                width: 18, height: 18),
            const SizedBox(width: 3),
            Text('$_bananaCost',
                style: AppTheme.latin(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: UiV2Colors.muted)),
          ],
        ]),
      ),
    ];
  }
}

/// Phone-width content, centred on tablets.
class _Column extends StatelessWidget {
  const _Column({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: child,
        ),
      );
}

class _FriendBubble extends StatelessWidget {
  const _FriendBubble({super.key, required this.line, required this.thai});

  final StoryLine line;
  final bool thai;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: CustomPaint(
        painter: const _BubbleTail(),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 13),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            children: [
              Text(
                line.en,
                textAlign: TextAlign.center,
                style: AppTheme.latin(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  height: 1.35,
                  color: UiV2Colors.ink,
                ),
              ),
              if (thai)
                Text(
                  line.th,
                  textAlign: TextAlign.center,
                  style: AppTheme.thai(
                      fontSize: 15, height: 1.4, color: UiV2Colors.muted),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Points down at the friend, who stands right of the middle.
class _BubbleTail extends CustomPainter {
  const _BubbleTail();

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width * .7;
    canvas.drawPath(
      Path()
        ..moveTo(x - 12, size.height - 1)
        ..lineTo(x + 12, size.height - 1)
        ..lineTo(x + 2, size.height + 13)
        ..close(),
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_BubbleTail oldDelegate) => false;
}

class _PersonChip extends StatelessWidget {
  const _PersonChip({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.style,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? const Color(0xFFFFE27A) : const Color(0xFFF3EEE6),
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: SizedBox(
              height: 46,
              child: Center(child: Text(label, style: style)),
            ),
          ),
        ),
      );
}

