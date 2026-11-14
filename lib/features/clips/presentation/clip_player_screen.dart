import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/analytics/analytics_service.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../clip_analytics.dart';
import '../clips_access.dart';
import '../data/clips_repository.dart';
import '../domain/clip_models.dart';
import 'clip_access_gate.dart';
import 'clip_dictation_view.dart';
import 'clip_playback.dart';
import 'clip_shadowing_view.dart';
import 'clip_transcript_view.dart';
import 'clips_style.dart';

/// Designs 03–07: video on top, tabs บทพูด · ฝึกฟัง · พูดตาม below.
class ClipPlayerScreen extends ConsumerWidget {
  const ClipPlayerScreen({
    super.key,
    required this.clipId,
    this.initialMode = ClipMode.watch,
  });

  final String clipId;
  final ClipMode initialMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final english =
        ContentLocaleResolver.isEnglish(ref.watch(contentLocaleProvider));
    final detail = ref.watch(clipDetailProvider(clipId));
    return Scaffold(
      backgroundColor: ClipColors.bg,
      body: detail.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  english ? 'Couldn’t open this clip' : 'เปิดคลิปไม่สำเร็จ',
                  style: AppTheme.thai(fontSize: 15, color: ClipColors.brown),
                ),
                TextButton(
                  onPressed: () => ref.invalidate(clipDetailProvider(clipId)),
                  child: Text(english ? 'Try again' : 'ลองใหม่'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  child: Text(english ? 'Back' : 'กลับ'),
                ),
              ],
            ),
          ),
        ),
        data: (d) => _ClipPlayerBody(
          detail: d,
          initialMode: initialMode,
          english: english,
        ),
      ),
    );
  }
}

class _ClipPlayerBody extends ConsumerStatefulWidget {
  const _ClipPlayerBody({
    required this.detail,
    required this.initialMode,
    required this.english,
  });

  final ClipDetail detail;
  final ClipMode initialMode;
  final bool english;

  @override
  ConsumerState<_ClipPlayerBody> createState() => _ClipPlayerBodyState();
}

class _ClipPlayerBodyState extends ConsumerState<_ClipPlayerBody>
    with SingleTickerProviderStateMixin {
  late final ClipPlayback _playback = ClipPlayback.forClip(widget.detail.clip);

  /// Back button over the video: always shown while the video is paused;
  /// while it plays it hides after a few seconds. Tap the video to show /
  /// hide it.
  bool _chrome = true;
  Timer? _chromeTimer;
  bool _wasPlaying = false;

  /// Practice lock (RC `clips_lock_enabled`): Dictation · Shadowing · word
  /// meanings unlock together for this page visit.
  late final ClipAccessGate _gate = ClipAccessGate(
    clipId: widget.detail.clip.id,
    repo: ref.read(clipsRepositoryProvider),
    enabled: ref.read(featureFlagsProvider).valueOrNull?.clipsLockEnabled ??
        false,
  );

  // ---- analytics: time per mode, furthest point watched
  late final AnalyticsService _analytics = ref.read(analyticsServiceProvider);
  final DateTime _openedAt = DateTime.now();
  late ClipMode _mode = widget.initialMode;
  DateTime _modeSince = DateTime.now();
  final Map<ClipMode, int> _modeMs = {};
  int _maxPositionMs = 0;

  Map<String, Object?> get _clipParams => clipParams(widget.detail.clip);

  /// Admin session counts: one per mode per page visit.
  final Map<ClipMode, Future<void>> _sessionLogged = {};
  Future<void> _logSession(ClipMode mode) => _sessionLogged.putIfAbsent(
        mode,
        () => ref
            .read(clipsRepositoryProvider)
            .logSession(widget.detail.clip.id, mode),
      );

  void _closeModeSpan() {
    final now = DateTime.now();
    _modeMs[_mode] = (_modeMs[_mode] ?? 0) + now.difference(_modeSince).inMilliseconds;
    _modeSince = now;
  }

  /// Paid / free unlock while on a practice tab → that session counts.
  void _onGate() {
    if (_gate.unlocked && _mode != ClipMode.watch) unawaited(_logSession(_mode));
  }

  bool _watchCompleted = false;

  void _trackPosition() {
    final pos = _playback.positionMs;
    if (pos > _maxPositionMs) _maxPositionMs = pos;
    // Watch played to the end: past the last line while on the Transcript
    // tab (practice tabs also play lines, so they don't count here).
    final sentences = widget.detail.sentences;
    if (!_watchCompleted &&
        _mode == ClipMode.watch &&
        sentences.isNotEmpty &&
        pos >= sentences.last.endMs) {
      _watchCompleted = true;
      final repo = ref.read(clipsRepositoryProvider);
      final clipId = widget.detail.clip.id;
      // After the open ping lands, so the same session row is marked.
      unawaited(_logSession(ClipMode.watch)
          .then((_) => repo.completeSession(clipId, ClipMode.watch)));
      logClipEventWith(_analytics, ClipEvents.modeCompleted, {
        ..._clipParams,
        'mode': ClipMode.watch.name,
        'practice_sec': DateTime.now().difference(_openedAt).inSeconds,
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _playback.addListener(_trackPosition);
    _gate.addListener(_onGate);
    logClipEventWith(_analytics, ClipEvents.opened, {
      ..._clipParams,
      'mode': widget.initialMode.name,
      'lock_on': _gate.enabled,
    });
    if (widget.initialMode == ClipMode.watch || _gate.unlocked) {
      unawaited(_logSession(widget.initialMode));
    }
    _playback.addListener(_onPlayback);
    if (widget.initialMode != ClipMode.watch) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _enterPractice());
    }
  }

  /// Entering Dictation / Shadowing: free / Pro Max unlock right away; not
  /// enough bananas → "กล้วยไม่พอ" sheet, then back to the transcript.
  Future<void> _enterPractice() async {
    if (!mounted || _gate.unlocked) return;
    final mode = ClipMode.values[_tabs.index];
    final ok = await clipGateCheck(
      context,
      _gate,
      trigger: ClipMode.values[_tabs.index].name,
    );
    if (ok) unawaited(_logSession(mode));
    if (!mounted || ok) return;
    if (_gate.access?.status == ClipAccessStatus.insufficient) {
      _tabs.animateTo(ClipMode.watch.index);
    }
  }

  void _onPlayback() {
    final playing = _playback.playing;
    if (playing == _wasPlaying) return;
    _wasPlaying = playing;
    if (!mounted) return;
    if (playing) {
      _armChromeTimer();
    } else {
      _chromeTimer?.cancel();
      setState(() => _chrome = true);
    }
  }

  /// iPhone/iPad: Flutter widgets don't show on top of the native YouTube
  /// view, so back lives in a slim black bar above the video (design A).
  /// Web / Android keep the round button floating on the video.
  bool get _useTopBar =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  void _goBack() {
    // Opened straight from a link / after a web reload there's nothing to
    // pop: go to the Clips tab.
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(ClipRoutes.tab);
    }
  }

  void _toggleChrome() {
    setState(() => _chrome = !_chrome);
    _armChromeTimer();
  }

  void _armChromeTimer() {
    _chromeTimer?.cancel();
    if (!_chrome || !_playback.playing) return;
    _chromeTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _chrome = false);
    });
  }
  late final TabController _tabs = TabController(
    length: 3,
    vsync: this,
    initialIndex: widget.initialMode.index,
  )..addListener(_onTab);

  void _onTab() {
    if (_tabs.indexIsChanging) {
      // Leaving a practice tab: stop any sentence loop.
      _playback.setLoop(false);
      _playback.pause();
      final to = ClipMode.values[_tabs.index];
      if (to != _mode) {
        _closeModeSpan();
        logClipEventWith(_analytics, ClipEvents.modeSwitched, {
          ..._clipParams,
          'from': _mode.name,
          'to': to.name,
        });
        _mode = to;
        // Practice modes count once they're actually open (not locked).
        if (to == ClipMode.watch || _gate.unlocked) unawaited(_logSession(to));
      }
      if (_tabs.index != ClipMode.watch.index) unawaited(_enterPractice());
    }
  }

  @override
  void dispose() {
    _chromeTimer?.cancel();
    _closeModeSpan();
    final durMs = widget.detail.clip.durationSec * 1000;
    int sec(ClipMode m) => ((_modeMs[m] ?? 0) / 1000).round();
    logClipEventWith(_analytics, ClipEvents.closed, {
      ..._clipParams,
      'last_mode': _mode.name,
      'time_spent_sec': DateTime.now().difference(_openedAt).inSeconds,
      'watch_sec': sec(ClipMode.watch),
      'dictation_sec': sec(ClipMode.dictation),
      'shadowing_sec': sec(ClipMode.shadowing),
      'modes_visited': _modeMs.keys.where((m) => (_modeMs[m] ?? 0) > 1000).length,
      'max_position_pct':
          durMs > 0 ? (_maxPositionMs * 100 / durMs).round().clamp(0, 100) : null,
      'unlock_kind': _gate.access?.kind,
    });
    _playback.removeListener(_trackPosition);
    _gate.removeListener(_onGate);
    _gate.release();
    _gate.dispose();
    _playback.removeListener(_onPlayback);
    _tabs.dispose();
    _playback.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final english = widget.english;
    final style = english ? AppTheme.latin : AppTheme.thai;
    Widget tab(IconData icon, String label) => Tab(
          height: 40,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16),
              const SizedBox(width: 5),
              Flexible(
                child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
        );
    final topBar = _useTopBar
        ? ColoredBox(
            // Black from the very top (status bar) into the video, so the
            // bar reads as part of the player.
            color: Colors.black,
            child: Padding(
              padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
              child: SizedBox(
                height: 44,
                child: Row(
                  children: [
                    // The bar keeps its height (no video jump); only the
                    // arrow fades with play / pause like the overlay button.
                    IgnorePointer(
                      ignoring: !_chrome,
                      child: AnimatedOpacity(
                        opacity: _chrome ? 1 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: IconButton(
                          onPressed: _goBack,
                          icon: const Icon(
                            Icons.chevron_left_rounded,
                            size: 30,
                          ),
                          color: Colors.white,
                          tooltip: english ? 'Back' : 'กลับ',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        : null;
    final body = SafeArea(
      top: !_useTopBar,
      bottom: false,
      child: Column(
        children: [
          if (topBar != null) topBar,
          // Video flush under the status bar (or the iOS top bar); on web /
          // Android back is a round button on the video, tap to show / hide.
          Stack(
            children: [
              // Black behind the player (loading, letterboxing).
              ColoredBox(color: Colors.black, child: _playback.buildView()),
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _toggleChrome,
                ),
              ),
              // Built only while shown (no Opacity layer): on iOS the video
              // is a native platform view, and a semi-transparent Opacity
              // layer over it may not be composited, so the button vanished.
              if (_chrome && !_useTopBar)
                Positioned(
                  top: 8,
                  left: 8,
                  child: Semantics(
                    button: true,
                    label: english ? 'Back' : 'กลับ',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      // Opened straight from a link / after a web reload
                      // there's nothing to pop: go to the Clips tab.
                      onTap: _goBack,
                      child: Container(
                        width: 38,
                        height: 38,
                        // White like the app's other round buttons; the soft
                        // shadow keeps it visible on bright video frames.
                        decoration: const BoxDecoration(
                          color: Color(0xF2FFFFFF),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Color(0x33000000),
                              blurRadius: 6,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.chevron_left_rounded,
                          size: 28,
                          color: ClipColors.ink,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          Material(
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: TabBar(
              controller: _tabs,
              labelColor: ClipColors.brown,
              unselectedLabelColor: const Color(0xFFA8998A),
              indicatorColor: ClipColors.brown,
              indicatorWeight: 2.5,
              indicatorSize: TabBarIndicatorSize.label,
              labelPadding: const EdgeInsets.symmetric(horizontal: 8),
              labelStyle: style(fontSize: 14, fontWeight: FontWeight.w800),
              unselectedLabelStyle: style(fontSize: 14, fontWeight: FontWeight.w700),
              tabs: [
                tab(Icons.subject_rounded, english ? 'Transcript' : 'บทพูด'),
                tab(Icons.headphones_rounded, english ? 'Dictation' : 'ฝึกฟัง'),
                tab(Icons.mic_none_rounded, english ? 'Shadowing' : 'พูดตาม'),
              ],
            ),
                ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                ClipTranscriptView(
                  detail: widget.detail,
                  playback: _playback,
                  english: english,
                  gate: _gate,
                  isActive: () =>
                      _tabs.index == ClipMode.watch.index &&
                      !_tabs.indexIsChanging,
                ),
                ClipPracticeLock(
                  gate: _gate,
                  english: english,
                  trigger: ClipMode.dictation.name,
                  child: ClipDictationView(
                    detail: widget.detail,
                    playback: _playback,
                    english: english,
                    startIdx: _resumeIdx(ClipMode.dictation),
                  ),
                ),
                ClipPracticeLock(
                  gate: _gate,
                  english: english,
                  trigger: ClipMode.shadowing.name,
                  child: ClipShadowingView(
                    detail: widget.detail,
                    playback: _playback,
                    english: english,
                    startIdx: _resumeIdx(ClipMode.shadowing),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    // Light status-bar icons over the black bar on iOS.
    return _useTopBar
        ? AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.light,
            child: body,
          )
        : body;
  }

  /// Continue where they left off (unless they already finished the clip).
  int _resumeIdx(ClipMode mode) {
    final p = widget.detail.clip.progressFor(mode);
    if (p == null || p.completed) return 0;
    final next = p.lastIdx + 1;
    return next < widget.detail.sentences.length ? next : 0;
  }
}
