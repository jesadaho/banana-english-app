import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/api_config.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/catalog_avatar.dart';
import '../../../domain/entities/entities.dart' show SubscriptionTier;
import '../../membership/presentation/membership_routes.dart';
import '../../subscription/subscription_access.dart';
import '../data/live_talk_repository.dart';
import '../domain/live_talk_leave_rating.dart';
import '../domain/live_talk_room.dart';
import '../games/live_talk_game.dart';
import '../games/live_talk_game_controller.dart';
import '../games/live_talk_game_views.dart';
import '../games/live_talk_chain_view.dart';
import '../live_talk_access.dart';
import '../live_talk_routes.dart';
import '../live_talk_rtc.dart';
import 'live_talk_answer_ideas_sheet.dart';
import 'live_talk_captions.dart';
import 'live_talk_debug_sheet.dart';
import 'live_talk_quiet_speak.dart';
import 'live_talk_cards.dart' show LiveSoundWave;
import 'live_talk_host_badge.dart';
import 'live_talk_host_sheet.dart';
import 'live_talk_invite_sheet.dart';
import 'live_talk_reactions.dart';
import 'live_talk_leave_sheet.dart';
import 'live_talk_speak_pro.dart';

/// Live room (overview panels 05 Speaker / 06 Listener).
class LiveTalkRoomScreen extends ConsumerStatefulWidget {
  const LiveTalkRoomScreen({super.key, required this.args});

  final LiveTalkRoomArgs args;

  @override
  ConsumerState<LiveTalkRoomScreen> createState() => _LiveTalkRoomScreenState();
}

class _LiveTalkRoomScreenState extends ConsumerState<LiveTalkRoomScreen>
    with WidgetsBindingObserver {
  final _rtc = LiveTalkRtc();
  final _sfx = AudioPlayer();
  final _lobbyMusic = AudioPlayer();
  Future<void> _musicTask = Future.value();
  bool _musicWanted = false;
  bool _audioReady = false;
  bool _lobbyMicPending = false;
  bool _startingLive = false;
  bool _reloadingRoom = false;
  late String _role;
  LiveTalkRoom? _room;
  bool _micOn = false;
  bool _busy = false;
  Timer? _poll;
  Timer? _debounce;
  final _departed = <String>{};
  bool _leaving = false;
  bool _toldHostMute = false;
  late final DateTime _joinedAt;

  bool get _isSpeaker =>
      _role == 'host' || _role == 'cohost' || _role == 'speaker';

  /// Host and co-hosts may mute; only the host kicks or names co-hosts.
  bool get _canModerate => _role == 'host' || _role == 'cohost';

  /// Invites already shown (the 3s poll would show them again).
  final _shownInviteIds = <String>{};

  // Reactions (X Spaces style) + "called up to speak".
  final _stackKey = GlobalKey();
  final _reactionLayer = GlobalKey<LiveTalkReactionLayerState>();
  final _anchorKeys = <String, GlobalKey>{};
  final _slowAt = <DateTime>[];
  bool _trayOpen = false;
  bool _calledUp = false;

  // Captions (CC): host speech → text from the LiveKit captions agent.
  final _captions = LiveTalkCaptionLog();
  bool _ccOn = true;
  bool _ccLarge = false;
  bool _ccThai = true; // Pro Max only

  /// "💡 ideas": non–Pro Max get a few free tries (ever), then it locks.
  static const _ideasFreeTries = 3;
  static const _ideasTrialKey = 'live_talk_ideas_trial_used';
  int _ideasTrialUsed = 0;

  /// My level lets me step up myself (API `myCanSpeak`; host can still invite).
  bool _canSpeak = true;

  // Mini games (Draw & Guess, Who Am I?): server state over LiveKit `lt-game`.
  late final LiveTalkGameController _game = LiveTalkGameController(
    api: LiveTalkGameApi(ref.read(dioProvider), widget.args.roomId),
    selfId: () => _rtc.localIdentity,
    sendDraw: _rtc.publishDraw,
  );

  /// Games never touch the room mic: everyone talks freely (Draw & Guess
  /// answers are typed, Who Am I? uses the room captions).
  void _onGameChanged() {
    if (!mounted) return;
    _cueGameSounds();
    setState(() {});
  }

  // Game sounds: same player / audio context as the mic cues, so they mix
  // with the call instead of taking the iOS audio session.
  static const _gameCorrectSfx = 'audio/vocab_drill_success.mp3';
  static const _gameEndSfx = 'audio/live_game_end.wav';
  final Set<String> _cuedCorrect = {};
  String? _cuedEndFor;

  /// First game state seen after joining: remember it, play nothing (no
  /// "game over" sound for a game that ended before I came in).
  bool _gameSoundsPrimed = false;

  /// Correct: once per turn when I guessed the drawing / got my Who Am I?
  /// card. Game over: once per game, for everyone in the room.
  void _cueGameSounds() {
    final g = _game.game;
    final me = _rtc.localIdentity;
    if (g == null || me == null) return;
    final turn = g.turn;
    final key = '${g.id}:${g.turnNumber}';
    final iGotIt = turn != null &&
        (g.isDraw
            ? turn.guessed.contains(me)
            : turn.userId == me && turn.result == 'correct');
    if (!_gameSoundsPrimed) {
      _gameSoundsPrimed = true;
      if (iGotIt) _cuedCorrect.add(key);
      if (g.phase == LiveTalkGamePhase.over) _cuedEndFor = g.id;
      return;
    }
    if (iGotIt && _cuedCorrect.add(key)) {
      unawaited(_playGameSfx(_gameCorrectSfx));
    }
    if (g.phase == LiveTalkGamePhase.over && _cuedEndFor != g.id) {
      _cuedEndFor = g.id;
      unawaited(_playGameSfx(_gameEndSfx));
    }
  }

  Future<void> _playGameSfx(String asset) async {
    if (!_inForeground) return;
    try {
      await _sfx.stop();
      await _sfx.play(AssetSource(asset));
    } catch (_) {}
  }

  String _gameNameOf(String userId) {
    if (userId == _rtc.localIdentity) {
      return ContentLocaleResolver.isEnglish(ref.read(contentLocaleProvider)) ? 'You' : 'คุณ';
    }
    return _game.game?.playerOf(userId)?.name ?? '';
  }

  GlobalKey _anchorKey(String userId) =>
      _anchorKeys.putIfAbsent(userId, GlobalKey.new);

  /// 🐢 taps in the last minute (host / co-host chip).
  int get _slowCount {
    final cutoff = DateTime.now().subtract(const Duration(minutes: 1));
    _slowAt.removeWhere((t) => t.isBefore(cutoff));
    return _slowAt.length;
  }

  LiveTalkPerson? _selfIn(LiveTalkRoom room) {
    final id = _rtc.localIdentity;
    if (id == null) return null;
    for (final p in [...room.speakers, ...room.listeners]) {
      if (p.userId == id) return p;
    }
    return null;
  }

  bool get _selfMutedByHost {
    final id = _rtc.localIdentity;
    final room = _room;
    if (id == null || room == null) return false;
    return [...room.speakers, ...room.listeners]
        .any((p) => p.userId == id && p.mutedByHost);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _joinedAt = DateTime.now();
    _role = widget.args.role;
    _room = widget.args.initialRoom;
    _lobbyMicPending = _room?.isWaiting ?? false;
    _rtc.onMembershipChanged = _onMembershipChanged;
    _rtc.onForceDisconnected = _onForceDisconnected;
    _rtc.onReaction = _onReaction;
    _rtc.onCaption = (caption) {
      _captions.add(caption);
      _game.onCaption(
        speakerId: caption.speakerId,
        text: caption.text,
        isFinal: caption.isFinal,
      );
    };
    _rtc.onTranslation = _captions.addTranslation;
    _rtc.onGamePacket = _game.onPacket;
    _rtc.onDrawPacket = _game.onDrawPacket;
    _game.addListener(_onGameChanged);
    unawaited(_game.refresh());
    final prefs = ref.read(sharedPreferencesProvider);
    _ccOn = prefs.getBool(liveTalkCaptionsEnabledKey) ?? true;
    _ccLarge = prefs.getBool(liveTalkCaptionsLargeKey) ?? false;
    _ccThai = prefs.getBool(liveTalkCaptionsThaiKey) ?? true;
    _ideasTrialUsed = prefs.getInt(_ideasTrialKey) ?? 0;
    unawaited(_setupSfx());
    _connect();
    _reload();
    _poll = Timer.periodic(const Duration(seconds: 3), (_) => _reload());
  }

  Future<void> _connect() async {
    final micOn = _role == 'host' && !(_room?.isWaiting ?? false);
    await _rtc.connect(
      url: widget.args.livekitUrl,
      token: widget.args.token,
      microphoneEnabled: micOn,
    );
    if (!mounted || _leaving) return;
    _audioReady = true;
    setState(() => _micOn = micOn && _rtc.canPublish && _rtc.isConnected);
    _syncLobbyMusic();
    // "You're in" cue — after connect, so LiveKit's audio session setup
    // can't cut it off. Before any mic is live for listeners/speakers.
    unawaited(_playJoinCue());
  }

  Future<void> _playJoinCue() async {
    if (!_inForeground) return;
    unawaited(HapticFeedback.lightImpact());
    try {
      await _sfx.stop();
      await _sfx.play(AssetSource('audio/live_join.wav'));
    } catch (_) {}
  }

  void _onForceDisconnected({required bool kicked}) {
    if (kicked) {
      unawaited(_onKicked());
    } else {
      unawaited(_onRoomEnded());
    }
  }

  void _onMembershipChanged(String identity, {required bool joined}) {
    if (joined) {
      _departed.remove(identity);
    } else {
      // Never hide the host seat on a LiveKit blip — listeners used to lose
      // the host forever while the room stayed live (_departed stuck).
      final hostId = _room?.host.userId;
      if (identity.isNotEmpty && identity != hostId) {
        _departed.add(identity);
        final room = _room;
        if (room != null && mounted) {
          setState(() => _room = room.withoutUser(identity));
        }
      }
    }
    _scheduleReload();
  }

  void _scheduleReload() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), _reload);
  }

  LiveTalkRoom _visibleRoom(LiveTalkRoom room) {
    var next = room;
    for (final id in _departed) {
      next = next.withoutUser(id);
    }
    return next;
  }

  Future<void> _reload() async {
    if (_leaving || _reloadingRoom) return;
    _reloadingRoom = true;
    final repo = ref.read(liveTalkRepositoryProvider);
    try {
      LiveTalkRoom? match;
      LiveTalkInvite? invite;
      try {
        final result = await repo.getRoomWithInvite(widget.args.roomId);
        match = result.$1;
        invite = result.$2;
        if (result.$3 != null) _canSpeak = result.$3!;
      } catch (_) {
        final rooms = await repo.listRooms();
        for (final room in rooms) {
          if (room.id == widget.args.roomId) match = room;
        }
        if (match == null) {
          await _onRoomEnded();
          return;
        }
      }
      if (!mounted || _leaving) return;
      final room = match;
      if (!room.isLive) {
        await _onRoomEnded();
        return;
      }
      final present = {
        for (final person in [...room.speakers, ...room.listeners])
          person.userId,
      };
      // Host left the roster but the room is still marked live → treat as
      // ended (covers the pre-fix stuck-room case on older API builds).
      final hostId = room.host.userId;
      if (hostId.isNotEmpty &&
          !present.contains(hostId) &&
          !room.speakers.any((p) => p.isHost)) {
        await _onRoomEnded();
        return;
      }
      // API is source of truth: restore anyone still rostered after a
      // LiveKit disconnect blip (old logic kept them hidden forever).
      _departed.removeWhere(present.contains);
      _applyRoom(room);
      _syncOwnRole(room);
      if (!room.isWaiting &&
          _lobbyMicPending &&
          _isSpeaker &&
          !_selfMutedByHost &&
          !_busy &&
          _audioReady) {
        if (_rtc.isConnected && _rtc.canPublish) {
          _lobbyMicPending = false;
        } else {
          unawaited(_switchRole('speaker', keepMicOff: true));
        }
      }
      if (invite != null && !_shownInviteIds.contains(invite.id)) {
        _shownInviteIds.add(invite.id);
        unawaited(_showInvite(invite));
      }
      if (_selfMutedByHost) {
        unawaited(_onHostMutedSelf());
      } else {
        _toldHostMute = false;
      }
    } catch (_) {
      // A failed poll should leave the last valid roster on screen.
    } finally {
      _reloadingRoom = false;
    }
  }

  void _applyRoom(LiveTalkRoom room) {
    // A poll started before the Host's start request may still return later.
    if (_room?.isWaiting == false && room.isWaiting) return;
    if (room.isWaiting) _lobbyMicPending = true;
    setState(() => _room = _visibleRoom(room));
    _syncLobbyMusic();
  }

  Future<void> _startLive() async {
    if (_startingLive || _leaving || _role != 'host') return;
    setState(() => _startingLive = true);
    try {
      final room = await ref.read(liveTalkRepositoryProvider).startRoom(widget.args.roomId);
      if (!mounted || _leaving) return;
      _applyRoom(room);
      ref.invalidate(liveTalkRoomsProvider);
      unawaited(_reload());
    } catch (_) {
      if (!mounted || _leaving) return;
      final english = ContentLocaleResolver.isEnglish(ref.read(contentLocaleProvider));
      _snack(english ? 'Couldn’t start Live. Try again.' : 'เริ่ม Live ไม่ได้ ลองอีกครั้ง');
    } finally {
      if (mounted && !_leaving) setState(() => _startingLive = false);
    }
  }

  void _syncLobbyMusic() {
    final wanted = mounted && !_leaving && _audioReady &&
        (_room?.isWaiting ?? false) && _rtc.roomAudioOn;
    if (_musicWanted == wanted) return;
    _musicWanted = wanted;
    _musicTask = _musicTask.then((_) async {
      try {
        if (!wanted) {
          await _lobbyMusic.stop();
          return;
        }
        await _lobbyMusic.setAudioContext(_cueContext);
        await _lobbyMusic.setReleaseMode(ReleaseMode.loop);
        await _lobbyMusic.setVolume(0.15);
        if (_musicWanted) {
          await _lobbyMusic.play(AssetSource('audio/live_talk_lobby_cafe.m4a'));
        }
      } catch (_) {
        // An unavailable music asset does not interrupt the room.
      }
    });
  }

  /// The host made me co-host (or took it back) from their phone.
  void _syncOwnRole(LiveTalkRoom room) {
    final me = _selfIn(room);
    if (me == null || _busy) return;
    if (me.role == 'cohost' && _role != 'cohost') {
      // The API grants the mic on this connection (no reconnect).
      setState(() => _role = 'cohost');
      unawaited(_ensureCanPublish());
    } else if (_role == 'cohost' && me.role == 'speaker') {
      setState(() => _role = 'speaker');
    } else if (_role == 'listener' && me.role == 'speaker') {
      _quietDropSent = false;
      // The host called me up: mic granted on this connection, still off.
      setState(() {
        _role = 'speaker';
        _calledUp = true;
      });
      HapticFeedback.mediumImpact();
      unawaited(_ensureCanPublish());
    } else if (_isSpeaker && _role != 'host' && me.role == 'listener') {
      // Moved back to listeners by the host (publish already revoked).
      setState(() {
        _role = 'listener';
        _micOn = false;
        _calledUp = false;
      });
    }
  }

  void _onReaction(String identity, String emoji) {
    if (emoji == '🐢') _slowAt.add(DateTime.now());
    final avatar = _anchorOf(identity);
    _reactionLayer.currentState?.show(emoji, avatar, from: identity);
    if (emoji == '🐢' && mounted) setState(() {});
  }

  LiveTalkPerson? _speakerPerson(String userId) {
    final room = _room;
    if (room == null) return null;
    if (room.host.userId == userId) return room.host;
    for (final p in [...room.speakers, ...room.listeners]) {
      if (p.userId == userId) return p;
    }
    return null;
  }

  String _speakerName(String userId) {
    final room = _room;
    if (room == null) return 'Host';
    if (room.host.userId == userId) return room.host.displayName;
    for (final p in [...room.speakers, ...room.listeners]) {
      if (p.userId == userId) return p.displayName;
    }
    return room.host.displayName;
  }

  void _setCc(bool on) {
    setState(() => _ccOn = on);
    unawaited(
      ref.read(sharedPreferencesProvider).setBool(liveTalkCaptionsEnabledKey, on),
    );
  }

  /// CC "💡 ideas" for the host's latest question.
  void _openAnswerIdeas(
    LiveTalkCaptionLine line,
    bool english, {
    required bool unlimited,
  }) {
    if (!unlimited) {
      if (_ideasTrialUsed >= _ideasFreeTries) {
        unawaited(showLiveTalkIdeasLockedSheet(
          context: context,
          english: english,
          freeTries: _ideasFreeTries,
          // Unlimited ideas is a Pro Max feature.
          onUpgrade: () => context.push(MembershipRoutes.plansFor(proMax: true)),
        ));
        return;
      }
      setState(() => _ideasTrialUsed++);
      unawaited(ref
          .read(sharedPreferencesProvider)
          .setInt(_ideasTrialKey, _ideasTrialUsed));
    }
    final lines = _captions.lines;
    final idx = lines.indexOf(line);
    final earlier = [
      for (var i = (idx - 3).clamp(0, lines.length); i < idx; i++) lines[i].text,
    ];
    final ideas = ref.read(liveTalkRepositoryProvider).answerIdeas(
          widget.args.roomId,
          question: line.text,
          context: earlier,
        );
    unawaited(showLiveTalkAnswerIdeasSheet(
      context: context,
      question: line.text,
      english: english,
      ideas: ideas,
    ));
  }

  void _toggleCcThai() {
    setState(() => _ccThai = !_ccThai);
    unawaited(ref
        .read(sharedPreferencesProvider)
        .setBool(liveTalkCaptionsThaiKey, _ccThai));
  }

  void _toggleCcLarge() {
    setState(() => _ccLarge = !_ccLarge);
    unawaited(ref
        .read(sharedPreferencesProvider)
        .setBool(liveTalkCaptionsLargeKey, _ccLarge));
  }

  Future<void> _sendReaction(String emoji) async {
    setState(() => _trayOpen = false);
    final sent = await _rtc.sendReaction(emoji);
    final self = _rtc.localIdentity;
    if (sent && self != null) _onReaction(self, emoji);
  }

  /// Centre of someone's seat or listener avatar, in the stack's coordinates.
  /// Someone's avatar circle, in the stack's coordinates.
  Rect _anchorOf(String identity) {
    final stack = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    final target =
        _anchorKeys[identity]?.currentContext?.findRenderObject() as RenderBox?;
    if (stack == null) {
      return Rect.fromCircle(center: const Offset(180, 400), radius: 20);
    }
    if (target == null || !target.attached) {
      // Not on screen (scrolled listener strip): just above the panel.
      return Rect.fromCircle(
        center: Offset(stack.size.width / 2, stack.size.height - 180),
        radius: 20,
      );
    }
    final topLeft = stack.globalToLocal(target.localToGlobal(Offset.zero));
    return topLeft & target.size;
  }

  /// Fallback only: if the live grant didn't arrive, reconnect with a
  /// publishing token ([fallback], or a fresh one from "speak").
  Future<void> _ensureCanPublish({LiveTalkJoinResult? fallback}) async {
    await Future<void>.delayed(const Duration(seconds: 2));
    if (!mounted ||
        _leaving ||
        _busy ||
        _rtc.canPublish ||
        (_room?.isWaiting ?? false)) {
      return;
    }
    if (fallback == null || fallback.token.isEmpty) {
      await _switchRole('speaker');
      return;
    }
    setState(() => _busy = true);
    try {
      await _rtc.disconnect();
      await _rtc.connect(
        url: fallback.livekitUrl,
        token: fallback.token,
        microphoneEnabled: false,
      );
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _micOn = false;
      _busy = false;
    });
  }

  Future<void> _showInvite(LiveTalkInvite invite) async {
    final locale = ref.read(contentLocaleProvider);
    final accept = await showLiveTalkInviteSheet(
      context: context,
      locale: locale,
      invite: invite,
    );
    if (!mounted || _leaving) return;
    final repo = ref.read(liveTalkRepositoryProvider);
    setState(() => _busy = true);
    try {
      final result = await repo.respondInvite(
        inviteId: invite.id,
        accept: accept == true,
      );
      if (!mounted) return;
      setState(() {
        if (result != null) {
          _role = result.role;
          _room = _visibleRoom(result.room);
        }
        _busy = false;
      });
      if (result == null) return;
      final cohost = result.role == 'cohost';
      if (cohost) unawaited(_ensureCanPublish(fallback: result));
      final en = ContentLocaleResolver.isEnglish(locale);
      // Say only what the API actually gave (room full / inviter not host
      // = Trainee without the co-host seat).
      _snack(switch ((invite.isTrainee, cohost)) {
        (true, true) => en
            ? "You're a Host Trainee 🌱 and co-host of this room"
            : 'คุณเป็น Host Trainee แล้ว 🌱 และเป็น co-host ห้องนี้',
        (true, false) => en
            ? "You're a Host Trainee 🌱 — co-host in a later room"
            : 'คุณเป็น Host Trainee แล้ว 🌱 ได้เป็น co-host ห้องถัดไป',
        (false, true) => en ? "You're co-host now" : 'คุณเป็น co-host แล้ว',
        (false, false) => en
            ? 'Co-host seats are full'
            : 'co-host ในห้องนี้ครบแล้ว',
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _snack(ContentLocaleResolver.isEnglish(locale)
          ? 'The invite has expired'
          : 'คำเชิญหมดอายุแล้ว');
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _onHostMutedSelf() async {
    if (_micOn) {
      try {
        await _rtc.setMicrophoneEnabled(false);
      } catch (_) {}
      if (mounted) setState(() => _micOn = false);
    }
    if (_toldHostMute || !mounted) return;
    _toldHostMute = true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ContentLocaleResolver.liveTalkMutedByHost(
            ref.read(contentLocaleProvider),
          ),
        ),
      ),
    );
  }

  Future<void> _onKicked() async {
    if (_leaving || !mounted) return;
    _leaving = true;
    _syncLobbyMusic();
    _poll?.cancel();
    _quietTicker?.cancel();
    await _rtc.disconnect();
    _playLeaveCue();
    ref.invalidate(liveTalkRoomsProvider);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ContentLocaleResolver.liveTalkRemovedByHost(
            ref.read(contentLocaleProvider),
          ),
        ),
      ),
    );
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/missions');
    }
  }

  Future<void> _onRoomEnded() async {
    if (_leaving || !mounted) return;
    _leaving = true;
    _syncLobbyMusic();
    _poll?.cancel();
    _quietTicker?.cancel();
    // Disconnect FIRST: LiveKit resets the iOS audio session when the call
    // ends, which cut off a cue that was already playing.
    await _rtc.disconnect();
    _playLeaveCue();
    ref.invalidate(liveTalkRoomsProvider);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ContentLocaleResolver.isEnglish(ref.read(contentLocaleProvider))
              ? 'This Live has ended'
              : 'ไลฟ์นี้จบแล้ว',
        ),
      ),
    );
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/missions');
    }
  }

  /// One audio context for every cue. audioplayers sets the *shared*
  /// AVAudioSession on iOS, so a cue must never switch the category away
  /// from play-and-record while the LiveKit call is still running
  /// (switching to `playback` mid-call can kill the WebRTC audio unit).
  static AudioContext get _cueContext => AudioContext(
        iOS: AudioContextIOS(
          category: AVAudioSessionCategory.playAndRecord,
          options: const {
            AVAudioSessionOptions.mixWithOthers,
            AVAudioSessionOptions.defaultToSpeaker,
            AVAudioSessionOptions.allowBluetooth,
          },
        ),
        android: const AudioContextAndroid(
          contentType: AndroidContentType.sonification,
          usageType: AndroidUsageType.assistanceSonification,
          audioFocus: AndroidAudioFocus.none,
        ),
      );

  bool get _inForeground {
    final state = WidgetsBinding.instance.lifecycleState;
    return state == null || state == AppLifecycleState.resumed;
  }

  /// App went to background (home / lock / app switcher).
  /// - Stay in the room and keep listening (UIBackgroundModes: audio).
  /// - Close the mic for privacy; the user re-opens it on return.
  ///   No cue sound in background.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      if (_micOn && !_leaving) {
        unawaited(_rtc.setMicrophoneEnabled(false).catchError((_) {}));
        if (mounted) setState(() => _micOn = false);
      }
    } else if (state == AppLifecycleState.resumed && !_leaving) {
      unawaited(_reload());
    }
  }

  /// Mic on/off cue. Plays alongside the LiveKit call: iOS stays in
  /// play-and-record (mixing), Android takes no audio focus.
  Future<void> _setupSfx() async {
    try {
      await _sfx.setReleaseMode(ReleaseMode.stop);
      await _sfx.setVolume(0.6);
      await _sfx.setAudioContext(_cueContext);
    } catch (_) {}
  }

  Future<void> _playMicCue(bool on) async {
    if (!_inForeground) return;
    try {
      await _sfx.stop();
      await _sfx.play(
        AssetSource(on ? 'audio/live_mic_on.wav' : 'audio/live_mic_off.wav'),
      );
    } catch (_) {}
  }

  /// "Bye" cue on leave / room ended. Call AFTER the LiveKit disconnect: the
  /// call is over, so a plain playback session is safe (no mic indicator).
  /// Uses its own player so the sound keeps playing after this screen is
  /// popped and [_sfx] is disposed.
  void _playLeaveCue() {
    unawaited(HapticFeedback.lightImpact());
    if (!_inForeground) return;
    final player = AudioPlayer();
    var disposed = false;
    void release() {
      if (disposed) return;
      disposed = true;
      unawaited(player.dispose());
    }

    unawaited(() async {
      try {
        // Let LiveKit finish tearing down its audio session first.
        await Future<void>.delayed(const Duration(milliseconds: 150));
        await player.setAudioContext(
          AudioContext(
            iOS: AudioContextIOS(
              category: AVAudioSessionCategory.playback,
              options: const {AVAudioSessionOptions.mixWithOthers},
            ),
            android: const AudioContextAndroid(
              contentType: AndroidContentType.sonification,
              usageType: AndroidUsageType.assistanceSonification,
              audioFocus: AndroidAudioFocus.none,
            ),
          ),
        );
        await player.setVolume(0.6);
        player.onPlayerComplete.first.then((_) => release());
        await player.play(AssetSource('audio/live_leave.wav'));
      } catch (_) {
        release();
      }
    }());
    // Safety net if completion never fires.
    Timer(const Duration(seconds: 4), release);
  }

  Future<void> _toggleMic() async {
    if (_selfMutedByHost || !_rtc.canPublish || (_room?.isWaiting ?? false)) {
      return;
    }
    final next = !_micOn;
    if (_calledUp) setState(() => _calledUp = false);
    unawaited(HapticFeedback.selectionClick());
    // Cue before the mic opens / after it closes, so the room doesn't hear it.
    if (next) await _playMicCue(true);
    await _rtc.setMicrophoneEnabled(next);
    if (!next) unawaited(_playMicCue(false));
    if (!mounted) return;
    setState(() => _micOn = next);
  }

  bool _quietDropSent = false;
  DateTime? _micOffAt;
  Timer? _quietTicker;

  /// The 7-minute clock stays on this phone. The server does not move the seat.
  void _syncQuietClock() {
    final counting = quietSpeakCounting(
      role: _role,
      micOn: _micOn,
      mutedByHost: _selfMutedByHost,
      waiting: _room?.isWaiting ?? false,
    );
    if (!counting) {
      _micOffAt = null;
      _quietTicker?.cancel();
      _quietTicker = null;
      return;
    }
    _micOffAt ??= DateTime.now();
    final until = quietSpeakListenAt(_micOffAt, DateTime.now());
    if (until != null && !until.isAfter(DateTime.now()) && !_quietDropSent) {
      _quietDropSent = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _quietDropSent = false;
        if (mounted) unawaited(_dropQuietSeat());
      });
    }
    _quietTicker ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final still = quietSpeakCounting(
        role: _role,
        micOn: _micOn,
        mutedByHost: _selfMutedByHost,
        waiting: _room?.isWaiting ?? false,
      );
      if (!still) {
        _micOffAt = null;
        _quietTicker?.cancel();
        _quietTicker = null;
        setState(() {});
        return;
      }
      final deadline = quietSpeakListenAt(_micOffAt, DateTime.now());
      if (deadline == null) return;
      setState(() {});
      if (!deadline.isAfter(DateTime.now())) unawaited(_dropQuietSeat());
    });
  }

  Future<void> _dropQuietSeat() async {
    if (_quietDropSent || _role != 'speaker' || _micOn || _leaving) return;
    _quietDropSent = true;
    await _switchRole('listener');
    if (mounted && _role == 'speaker') _quietDropSent = false;
  }

  Future<void> _onHostTap(
    LiveTalkPerson person, {
    required bool isSpeaker,
  }) async {
    if (!_canModerate || _busy || person.isHost) return;
    final iAmHost = _role == 'host';
    // Co-hosts moderate speakers and listeners, not each other.
    if (!iAmHost && person.isCohost) return;
    final room = _room;
    final me = room == null ? null : _selfIn(room);
    final locale = ref.read(contentLocaleProvider);
    final english = ContentLocaleResolver.isEnglish(locale);
    final action = await showLiveTalkHostSheet(
      context: context,
      locale: locale,
      name: person.displayName,
      isSpeaker: isSpeaker,
      mutedByHost: person.mutedByHost,
      canKick: iAmHost,
      canSetCohost: iAmHost,
      isCohost: person.isCohost,
      canScout: me?.hostLevel == LiveTalkHostLevel.official &&
          person.hostLevel == LiveTalkHostLevel.none,
      canInviteToSpeak: !isSpeaker,
      canMoveToListen:
          isSpeaker && !person.isHost && (iAmHost || !person.isCohost),
    );
    if (action == null || !mounted) return;
    if (action == LiveTalkHostAction.kick) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFF171B25),
          title: Text(
            ContentLocaleResolver.liveTalkHostKickConfirm(
              locale,
              person.displayName,
            ),
            style: (english ? AppTheme.latin : AppTheme.thai)(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          content: Text(
            ContentLocaleResolver.liveTalkHostKickBody(locale),
            style: (english ? AppTheme.latin : AppTheme.thai)(
              fontSize: 14,
              color: const Color(0xFFAAB2C0),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(
                ContentLocaleResolver.liveTalkEndCancel(locale),
                style: (english ? AppTheme.latin : AppTheme.thai)(
                  color: const Color(0xFFAAB2C0),
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(
                ContentLocaleResolver.liveTalkHostKick(locale),
                style: (english ? AppTheme.latin : AppTheme.thai)(
                  color: const Color(0xFFFF8B84),
                ),
              ),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    setState(() => _busy = true);
    try {
      final repo = ref.read(liveTalkRepositoryProvider);
      final roomId = widget.args.roomId;
      if (action == LiveTalkHostAction.scoutTrainee) {
        await repo.scoutTrainee(roomId: roomId, userId: person.userId);
        if (!mounted) return;
        setState(() => _busy = false);
        _snack(english
            ? 'Invite sent to ${person.displayName}'
            : 'ส่งคำชวนให้ ${person.displayName} แล้ว');
        return;
      }
      final next = switch (action) {
        LiveTalkHostAction.kick =>
          await repo.kickParticipant(roomId: roomId, userId: person.userId),
        LiveTalkHostAction.inviteToSpeak || LiveTalkHostAction.moveToListen =>
          await repo.setSpeaker(
            roomId: roomId,
            userId: person.userId,
            on: action == LiveTalkHostAction.inviteToSpeak,
          ),
        LiveTalkHostAction.makeCohost || LiveTalkHostAction.removeCohost =>
          await repo.setCohost(
            roomId: roomId,
            userId: person.userId,
            on: action == LiveTalkHostAction.makeCohost,
          ),
        _ => await repo.muteParticipant(
            roomId: roomId,
            userId: person.userId,
            muted: action == LiveTalkHostAction.mute,
          ),
      };
      if (!mounted) return;
      if (action == LiveTalkHostAction.kick) {
        _departed.add(person.userId);
      }
      setState(() {
        _room = _visibleRoom(next);
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      if (action == LiveTalkHostAction.makeCohost ||
          action == LiveTalkHostAction.scoutTrainee) {
        _snack(english
            ? "Couldn't do that (co-host seats full?)"
            : 'ทำไม่ได้ (co-host อาจเต็ม 2 คนแล้ว)');
      } else if (action == LiveTalkHostAction.inviteToSpeak) {
        _snack(english ? 'Speaker seats are full' : 'ที่นั่งคนพูดเต็มแล้ว');
      }
    }
  }

  Future<void> _switchRole(String role, {bool keepMicOff = false}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final result = await ref.read(liveTalkRepositoryProvider).changeRole(
            roomId: widget.args.roomId,
            role: role,
          );
      if (result.officialSpeakTrialUsed) noteOfficialSpeakTrialUsed(ref);
      if (!mounted || _leaving) return;
      final micOn = result.role == 'host' && !keepMicOff && !result.room.isWaiting;
      await _rtc.disconnect();
      await _rtc.connect(
        url: result.livekitUrl,
        token: result.token,
        microphoneEnabled: micOn,
      );
      if (!mounted || _leaving) return;
      setState(() {
        _role = result.role;
        _micOn = micOn && _rtc.isConnected && _rtc.canPublish;
        _busy = false;
        if (result.role == 'speaker') _quietDropSent = false;
      });
      if (_rtc.isConnected && _rtc.canPublish) _lobbyMicPending = false;
      _applyRoom(result.room);
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      if (liveTalkApiCode(error) == 'speak_pro_required') {
        noteOfficialSpeakTrialUsed(ref);
        final english = ContentLocaleResolver.isEnglish(
          ref.read(contentLocaleProvider),
        );
        await showLiveTalkSpeakProSheet(context: context, english: english);
      }
    }
  }

  Future<void> _requestLeave() async {
    if (_leaving) return;
    final locale = ref.read(contentLocaleProvider);
    final prefs = ref.read(sharedPreferencesProvider);
    final now = DateTime.now();
    final showRating = shouldAskLiveTalkLeaveRating(
      listened: now.difference(_joinedAt),
      now: now,
      askedToday: wasAskedLiveTalkRatingToday(prefs, now),
    );
    final result = await showLiveTalkLeaveSheet(
      context: context,
      locale: locale,
      isHost: _role == 'host',
      showRating: showRating,
    );
    if (result?.choice != LiveTalkLeaveChoice.leave || !mounted) return;
    if (showRating) {
      await markLiveTalkRatingAsked(prefs, now);
    }
    final rating = result?.rating;
    if (rating != null) {
      // Fire-and-forget: `ignore()` already drops the future and its errors.
      ref
          .read(liveTalkRepositoryProvider)
          .submitLeaveRating(
            roomId: widget.args.roomId,
            rating: rating,
            feedback: result?.feedback,
            listenedSeconds: now.difference(_joinedAt).inSeconds,
          )
          .ignore();
    }
    await _leave();
  }

  Future<void> _leave() async {
    if (_leaving) return;
    _leaving = true;
    _syncLobbyMusic();
    _poll?.cancel();
    _quietTicker?.cancel();
    // End the room on the API before disconnecting. Host leave used to
    // disconnect first; if leave failed after that, the room stayed live
    // while listeners remained in LiveKit (webhook only ends empty rooms).
    try {
      final repo = ref.read(liveTalkRepositoryProvider);
      if (_role == 'host') {
        await repo.endRoom(widget.args.roomId);
      } else {
        await repo.leaveRoom(widget.args.roomId);
      }
    } catch (_) {}
    // Disconnect, then the cue: LiveKit resets the iOS audio session when
    // the call ends, which used to cut the cue off mid-play.
    await _rtc.disconnect();
    _playLeaveCue();
    ref.invalidate(liveTalkRoomsProvider);
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/missions');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _poll?.cancel();
    _quietTicker?.cancel();
    _debounce?.cancel();
    _rtc.onMembershipChanged = null;
    _rtc.onForceDisconnected = null;
    _rtc.onCaption = null;
    _rtc.onTranslation = null;
    _rtc.onGamePacket = null;
    _rtc.onDrawPacket = null;
    _game.removeListener(_onGameChanged);
    _game.dispose();
    _captions.dispose();
    _musicWanted = false;
    unawaited(_musicTask.whenComplete(_lobbyMusic.dispose));
    unawaited(_sfx.dispose());
    unawaited(_rtc.disconnect().whenComplete(_rtc.dispose));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final flags = ref.watch(featureFlagsProvider);
    if (!flags.isLoading && !liveTalkVisible(flags.valueOrNull)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go('/missions');
      });
      return const SizedBox.shrink();
    }
    final locale = ref.watch(contentLocaleProvider);
    final english = ContentLocaleResolver.isEnglish(locale);
    final room = _room;
    final waiting = room?.isWaiting ?? false;
    // Thai translation is Pro Max; staging/local unlock it for testing.
    final apiEnv = ref.watch(apiEnvironmentProvider);
    final subscription = ref.watch(effectiveSubscriptionProvider);
    final proMax = subscription.isProMax ||
        apiEnv == ApiEnvironment.staging ||
        apiEnv == ApiEnvironment.local;
    final speakTier = subscription.tier;
    final speakTrials = flags.valueOrNull?.officialSpeakTrials ?? 1;
    final speakTrialUsed = watchOfficialSpeakTrialUsed(ref);
    final profileId = ref.watch(userProfileProvider).valueOrNull?.id;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || _leaving) return;
        unawaited(_requestLeave());
      },
      child: Scaffold(
        backgroundColor: _C.bg,
        body: SafeArea(
          bottom: false,
          child: ListenableBuilder(
            listenable: _rtc,
            builder: (context, _) {
              final selfId = _rtc.localIdentity;
              final speakGate = officialSpeakGate(
                hostLevel: room?.host.hostLevel ?? LiveTalkHostLevel.none,
                hostUserId: room?.host.userId ?? '',
                tier: speakTier,
                trialUsed: speakTrialUsed,
                selfId: profileId ?? selfId,
                trials: speakTrials,
              );
              final g = _game.game;
              final inGame = g != null && g.phase != LiveTalkGamePhase.over;
              final drawing =
                  g != null && g.phase != LiveTalkGamePhase.over && g.isDraw;
              // Who Am I? / Word Chain: the player whose turn it is leaves
              // the grid for the spotlight below.
              final whoAsker = g != null &&
                      g.phase != LiveTalkGamePhase.over &&
                      (g.type == LiveTalkGameType.who || g.isChain)
                  ? g.turn?.userId
                  : null;
              LiveTalkPerson? askerPerson;
              for (final p in room?.speakers ?? const <LiveTalkPerson>[]) {
                if (p.userId == whoAsker) askerPerson = p;
              }
              final speakers = _orderedSpeakers(room)
                  .where((p) => p.userId != whoAsker)
                  .toList();
              _syncQuietClock();
              final quietUntil = quietSpeakListenAt(_micOffAt, DateTime.now());
              final column = Column(
                children: [
                  _Header(
                    title: room?.title ?? widget.args.title,
                    speakerCount: room?.speakerCount ?? speakers.length,
                    speakerCap: room?.speakerCap ?? 8,
                    listenerCount: room?.listenerCount ?? 0,
                    listenerCap: room?.listenerCap ?? 50,
                    onBack: _requestLeave,
                    slowCount: _canModerate ? _slowCount : 0,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_canModerate && !inGame && !waiting)
                          IconButton(
                            tooltip: english ? 'Games' : 'เกม',
                            onPressed: () => showLiveTalkGamePicker(
                              context: context,
                              ctl: _game,
                              english: english,
                              speakerCount: room?.speakers.length ?? 0,
                            ),
                            icon: const Icon(Icons.sports_esports_outlined,
                                color: Colors.white),
                          ),
                        LiveTalkCaptionToggle(
                      on: _ccOn,
                      english: english,
                      onChanged: _setCc,
                      // Testers: long-press CC → debug view.
                      onLongPress:
                          liveTalkDebugAllowed(isHostLike: _canModerate)
                              ? () => showLiveTalkDebugSheet(
                                    context: context,
                                    rtc: _rtc,
                                    captions: _captions,
                                    roomId: widget.args.roomId,
                                    role: _role,
                                    ccOn: _ccOn,
                                  )
                              : null,
                    ),
                      ],
                    ),
                  ),
                  if (waiting)
                    _LobbyCountdown(until: room!.waitingUntil!, english: english),
                  if (inGame) LiveTalkGameStrip(ctl: _game, english: english),
                  Expanded(
                    child: drawing
                        ? LiveTalkDrawGame(
                            ctl: _game,
                            selfId: selfId,
                            english: english,
                            nameOf: _gameNameOf,
                            speakingIds: _rtc.speakingIds,
                          )
                        : speakers.isEmpty
                        ? Center(
                            child: Text(
                              english
                                  ? 'No one on stage yet'
                                  : 'ยังไม่มีผู้พูด',
                              style:
                                  AppTheme.thai(fontSize: 12, color: _C.muted),
                            ),
                          )
                        : LayoutBuilder(
                            builder: (context, constraints) {
                              const side = 14.0, gap = 10.0;
                              final cardWidth =
                                  (constraints.maxWidth - side * 2 - gap * 2) /
                                      3;
                              // Centred stage: rows (incl. a short last row) sit
                              // in the middle; vertically centred when it fits.
                              return SingleChildScrollView(
                                padding: const EdgeInsets.fromLTRB(
                                    side, 5, side, 16),
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minHeight:
                                        math.max(0, constraints.maxHeight - 21),
                                  ),
                                  child: Center(
                                    child: Wrap(
                                      alignment: WrapAlignment.center,
                                      spacing: gap,
                                      runSpacing: gap,
                                      children: [
                                        for (final person in speakers)
                                          SizedBox(
                                            width: cardWidth,
                                            height: 134,
                                            child: Builder(builder: (_) {
                                              final isSelf = selfId != null &&
                                                  person.userId == selfId;
                                              final micOn = !person.mutedByHost &&
                                                  (_rtc.micOnIds.contains(
                                                          person.userId) ||
                                                      (isSelf && _micOn));
                                              final speaking = _rtc.speakingIds
                                                  .contains(person.userId);
                                              final out = inGame &&
                                                  (g.chain?.isOut(person.userId) ?? false);
                                              final Widget seat = Opacity(
                                                // Word Chain: out of hearts.
                                                opacity: out ? 0.45 : 1,
                                                child: _Seat(
                                                avatarKey:
                                                    _anchorKey(person.userId),
                                                person: person,
                                                isSelf: isSelf,
                                                speaking: speaking,
                                                micOn: micOn,
                                                english: english,
                                                score: inGame
                                                    ? g.playerOf(person.userId)?.score
                                                    : null,
                                                chainHearts: inGame &&
                                                        g.isPlaying(person.userId)
                                                    ? g.chain?.heartsOf(person.userId)
                                                    : null,
                                                chainMaxHearts:
                                                    g?.chain?.maxHearts ?? 2,
                                              ),
                                              );
                                              if (_canModerate && !isSelf) {
                                                return GestureDetector(
                                                  onTap: _busy
                                                      ? null
                                                      : () => _onHostTap(
                                                            person,
                                                            isSpeaker: true,
                                                          ),
                                                  child: seat,
                                                );
                                              }
                                              return seat;
                                            }),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                  if (whoAsker != null && g?.isChain == true)
                    LiveTalkChainSpotlight(
                      ctl: _game,
                      selfId: selfId,
                      english: english,
                      micOn: _micOn,
                      playerAvatar: Container(
                        width: 58,
                        height: 58,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: _C.avatarBg,
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: CatalogAvatar(
                          avatarId: askerPerson?.avatarId,
                          size: 58,
                          membership: askerPerson?.subscriptionTier ??
                              SubscriptionTier.free,
                        ),
                      ),
                    )
                  else if (whoAsker != null)
                    LiveTalkWhoSpotlight(
                      ctl: _game,
                      selfId: selfId,
                      english: english,
                      askerAvatar: Container(
                        width: 58,
                        height: 58,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: _C.avatarBg,
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: CatalogAvatar(
                          avatarId: askerPerson?.avatarId,
                          size: 58,
                          membership: askerPerson?.subscriptionTier ??
                              SubscriptionTier.free,
                        ),
                      ),
                    ),
                  if (_ccOn)
                    LiveTalkCaptionBox(
                      log: _captions,
                      english: english,
                      speakerName: _speakerName,
                      speakerPerson: _speakerPerson,
                      agentReady: _rtc.captionsAgentPresent,
                      large: _ccLarge,
                      onToggleLarge: _toggleCcLarge,
                      proMax: proMax,
                      thaiOn: _ccThai,
                      onToggleThai: _toggleCcThai,
                      onUpsell: () =>
                          // Thai captions are a Pro Max feature.
                          context.push(MembershipRoutes.plansFor(proMax: true)),
                      onAnswerIdeas: (line) =>
                          _openAnswerIdeas(line, english, unlimited: proMax),
                      ideasTrialLeft: proMax
                          ? null
                          : (_ideasFreeTries - _ideasTrialUsed)
                              .clamp(0, _ideasFreeTries),
                      onOpenHistory: () => showLiveTalkCaptionHistory(
                        context: context,
                        log: _captions,
                        english: english,
                        speakerName: _speakerName,
                        speakerPerson: _speakerPerson,
                        showThai: proMax,
                      ),
                    ),
                  if (waiting && _role == 'host')
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFFFD644),
                            foregroundColor: const Color(0xFF302503),
                            minimumSize: const Size.fromHeight(44),
                          ),
                          onPressed: _startingLive ? null : _startLive,
                          child: Text(english ? 'Start Live now' : 'เริ่ม Live ตอนนี้'),
                        ),
                      ),
                    ),
                  if (quietUntil != null)
                    _QuietSpeakCountdown(
                      until: quietUntil,
                      english: english,
                      onMic: _toggleMic,
                      onElapsed: _dropQuietSeat,
                    ),
                  _BottomPanel(
                    room: room,
                    speakingIds: _rtc.speakingIds,
                    selfId: selfId,
                    speakPro: speakGate.show,
                    speakTrialUsed: speakGate.trialUsed,
                    onSpeakLocked: () {
                      final english = ContentLocaleResolver.isEnglish(locale);
                      showLiveTalkSpeakProSheet(
                        context: context,
                        english: english,
                      );
                    },
                    isSpeaker: _isSpeaker,
                    // Co-hosts tap listeners too (mute); host-only actions
                    // are filtered in the sheet.
                    isHost: _canModerate,
                    micOn: _micOn &&
                        !_selfMutedByHost &&
                        _rtc.canPublish,
                    roomAudioOn: _rtc.roomAudioOn,
                    busy: _busy,
                    locale: locale,
                    onToggleMic: (waiting || _selfMutedByHost || !_rtc.canPublish)
                        ? null
                        : _toggleMic,
                    onToggleRoomAudio: () {
                      HapticFeedback.selectionClick();
                      _rtc.setRoomAudioEnabled(!_rtc.roomAudioOn);
                      _syncLobbyMusic();
                    },
                    onListen: () => _switchRole('listener'),
                    onSpeak: () => _switchRole('speaker'),
                    onLeave: _requestLeave,
                    onHostTap: (person) =>
                        _onHostTap(person, isSpeaker: false),
                    canSpeak: _canSpeak,
                    reactionsOpen: _trayOpen,
                    onReact: () => setState(() => _trayOpen = !_trayOpen),
                    // Players focus on the game; listeners keep the full bar.
                    hideListeners: _isSpeaker && inGame,
                    anchorKey: _anchorKey,
                  ),
                ],
              );
              return Stack(
                key: _stackKey,
                children: [
                  column,
                  Positioned.fill(
                    child: LiveTalkReactionLayer(key: _reactionLayer),
                  ),
                  if (_trayOpen)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 96 + MediaQuery.paddingOf(context).bottom,
                      child: Center(
                        child: LiveTalkReactionTray(
                          english: english,
                          onPick: _sendReaction,
                        ),
                      ),
                    ),
                  if (_calledUp && _isSpeaker && !waiting)
                    Positioned(
                      left: 12,
                      right: 12,
                      bottom: 170 + MediaQuery.paddingOf(context).bottom,
                      child: LiveTalkCalledUpCard(
                        english: english,
                        hostName: room?.host.displayName ?? 'Host',
                        onMic: _toggleMic,
                        onDismiss: () => setState(() => _calledUp = false),
                      ),
                    ),
                  if (_game.showGameOver)
                    Positioned.fill(
                      child: LiveTalkGameOverPopup(
                        ctl: _game,
                        selfId: selfId,
                        english: english,
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// Host first, then everyone else as the API sends them.
  List<LiveTalkPerson> _orderedSpeakers(LiveTalkRoom? room) {
    final list = [...?room?.speakers];
    list.sort((a, b) => (b.isHost ? 1 : 0) - (a.isHost ? 1 : 0));
    return list;
  }
}

// ---------------------------------------------------------------------------
// Palette (live-talk-overview.html, dark room).

abstract final class _C {
  static const bg = Color(0xFF0D1017);
  /// Light blue: same family as HOST (both run the room), quieter.
  static const cohostBadge = Color(0xFF193D39);
  static const cohostBadgeInk = Color(0xFFA4DFD3);
  static const live = Color(0xFFFF9990);
  static const subtitle = Color(0xFFAAB2C0);
  static const muted = Color(0xFF8E98A9);

  static const seat = Color(0xFF202530);
  static const seatBorder = Color(0xFF303642);
  static const seatStatus = Color(0xFFBAC3D1);
  static const avatarBg = Color(0xFFE4E5EB);

  // Speaking (green), bottom → top.
  static const speak = [
    Color(0xFF319851),
    Color(0xFF286C42),
    Color(0xFF253D30),
    seat,
  ];
  static const speakBorder = Color(0xFF467453);
  static const speakRing = Color(0xFF73D59F);
  static const speakStatus = Color(0xFFA2E7BE);

  // Host speaking (blue). Idle seats — host included — stay grey.
  static const hostSpeak = [
    Color(0xFF3048DB),
    Color(0xFF2D3C96),
    Color(0xFF273254),
    seat,
  ];
  static const hostSpeakBorder = Color(0xFF5369B3);
  static const hostRing = Color(0xFF90BCFF);
  static const hostStatus = Color(0xFFE1EFFF);
  static const hostBadge = Color(0xFF203858);
  static const hostBadgeInk = Color(0xFFBBD9FF);

  static const panel = Color(0xFF171B25);
  static const panelBorder = Color(0xFF2C3440);
  static const controlsBorder = Color(0xFF303744);
  static const listenerTitle = Color(0xFFD9DEEA);
  static const listenerName = Color(0xFFB5BDCB);
}

// ---------------------------------------------------------------------------
// Header: back · LIVE TALK · title · 🎤 n/10 · 🎧 n

class _LobbyCountdown extends StatefulWidget {
  const _LobbyCountdown({required this.until, required this.english});

  final DateTime until;
  final bool english;

  @override
  State<_LobbyCountdown> createState() => _LobbyCountdownState();
}

class _LobbyCountdownState extends State<_LobbyCountdown> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remaining = widget.until.difference(DateTime.now()).inMilliseconds;
    final seconds = math.max(0, (remaining / 1000).ceil());
    String pad(int n) => n.toString().padLeft(2, '0');
    final countdown = [
      if (seconds >= 3600) pad(seconds ~/ 3600),
      pad(seconds ~/ 60 % 60),
      pad(seconds % 60),
    ].join(':');
    const gold = Color(0xFFFFDF83);
    final style = widget.english ? AppTheme.latin : AppTheme.thai;
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFF312818),
        border: Border.all(color: const Color(0xFF5D4E28)),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        children: [
          const Icon(Icons.schedule, size: 16, color: gold),
          const SizedBox(width: 7),
          Expanded(child: Text(widget.english ? 'Starts in' : 'เริ่มคุยใน',
              style: style(fontSize: 13, color: gold))),
          Text(countdown,
              style: AppTheme.latin(fontSize: 24, fontWeight: FontWeight.w800, color: gold)),
        ],
      ),
    );
  }
}

class _QuietSpeakCountdown extends StatefulWidget {
  const _QuietSpeakCountdown({
    required this.until,
    required this.english,
    required this.onMic,
    required this.onElapsed,
  });

  final DateTime until;
  final bool english;
  final VoidCallback onMic;
  final VoidCallback onElapsed;

  @override
  State<_QuietSpeakCountdown> createState() => _QuietSpeakCountdownState();
}

class _QuietSpeakCountdownState extends State<_QuietSpeakCountdown> {
  Timer? _ticker;
  var _fired = false;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    WidgetsBinding.instance.addPostFrameCallback((_) => _tick());
  }

  @override
  void didUpdateWidget(covariant _QuietSpeakCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.until != widget.until) _fired = false;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _tick() {
    if (!mounted) return;
    final left = widget.until.difference(DateTime.now()).inMilliseconds;
    if (left <= 0 && !_fired) {
      _fired = true;
      widget.onElapsed();
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.until.difference(DateTime.now()).inMilliseconds;
    final seconds = math.max(0, (left / 1000).ceil());
    final style = widget.english ? AppTheme.latin : AppTheme.thai;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      child: Material(
        color: const Color(0xFF3A1C1C),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: widget.onMic,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFF6A3030)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.mic_off_outlined, size: 18, color: Color(0xFFFFB4AE)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.english
                        ? 'Tap the mic or move down to listen'
                        : 'กดไมค์ ไม่งั้นจะลงไปฟัง',
                    style: style(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFFFFD2CE),
                    ),
                  ),
                ),
                Text(
                  '$seconds',
                  style: AppTheme.latin(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFFFF8B84),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.speakerCount,
    required this.speakerCap,
    required this.listenerCount,
    required this.listenerCap,
    required this.onBack,
    this.slowCount = 0,
    this.trailing,
  });

  /// Top-right control (CC toggle).
  final Widget? trailing;

  /// Host / co-host: 🐢 "slower, please" taps in the last minute.
  final int slowCount;

  final String title;
  final int speakerCount;
  final int speakerCap;
  final int listenerCount;
  final int listenerCap;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final sub = AppTheme.latin(fontSize: 12, color: _C.subtitle);
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 8, 15, 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.chevron_left_rounded,
                color: Colors.white, size: 28),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const LiveSoundWave(color: _C.live, height: 10),
                      const SizedBox(width: 6),
                      Text(
                        'LIVE TALK',
                        style: AppTheme.latin(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: _C.live,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.latin(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.mic_none_rounded,
                          size: 14, color: _C.subtitle),
                      const SizedBox(width: 3),
                      Text('$speakerCount/$speakerCap', style: sub),
                      Text('  ·  ', style: sub),
                      const Icon(Icons.headphones_outlined,
                          size: 14, color: _C.subtitle),
                      const SizedBox(width: 3),
                      Text('$listenerCount/$listenerCap', style: sub),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (slowCount > 0)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Semantics(
                label: '$slowCount slower please',
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2A3324),
                    border: Border.all(color: const Color(0xFF3D4A2C)),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    '🐢 $slowCount',
                    style: AppTheme.latin(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFFCFE8B0),
                    ),
                  ),
                ),
              ),
            ),
          if (trailing != null)
            Padding(
              padding: const EdgeInsets.only(top: 2, left: 4),
              child: trailing,
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Seat card. The speaking card's gradient rises and falls ("voice glow"):
// the colour bands stretch from 100% to 120% of the card height, anchored at
// the bottom, like `background-size: 100% 120%` in the overview.

class _Seat extends StatefulWidget {
  const _Seat({
    this.avatarKey,
    required this.person,
    required this.isSelf,
    required this.speaking,
    required this.micOn,
    required this.english,
    this.score,
    this.chainHearts,
    this.chainMaxHearts = 2,
  });

  /// Live Talk game score under the name (null = no game).
  final int? score;

  /// Word Chain: hearts left (0 = out, seat dimmed); null = not in Word Chain.
  final int? chainHearts;
  final int chainMaxHearts;

  /// On the avatar circle: reactions pop from here.
  final GlobalKey? avatarKey;
  final LiveTalkPerson person;
  final bool isSelf;
  final bool speaking;
  final bool micOn;
  final bool english;

  @override
  State<_Seat> createState() => _SeatState();
}

class _SeatState extends State<_Seat> with SingleTickerProviderStateMixin {
  late final AnimationController _glow;

  @override
  void initState() {
    super.initState();
    _glow = AnimationController(
      vsync: this,
      // Half of the CSS cycle: forward + reverse = 3.2s (host 3.8s).
      duration: Duration(milliseconds: widget.person.isHost ? 1900 : 1600),
    );
    if (widget.speaking) _glow.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant _Seat oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.speaking && !_glow.isAnimating) {
      _glow.repeat(reverse: true);
    } else if (!widget.speaking && _glow.isAnimating) {
      _glow.animateTo(0, duration: const Duration(milliseconds: 400));
    }
  }

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.person;
    final host = p.isHost;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    const idle = [_C.seat, _C.seat, _C.seat, _C.seat];
    final active = host ? _C.hostSpeak : _C.speak;
    const idleBorder = _C.seatBorder;
    final activeBorder = host ? _C.hostSpeakBorder : _C.speakBorder;
    final ring = host ? _C.hostRing : _C.speakRing;
    final name =
        widget.isSelf ? (widget.english ? 'You' : 'คุณ') : p.displayName;

    return TweenAnimationBuilder<double>(
      tween: Tween(end: widget.speaking ? 1 : 0),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOut,
      builder: (context, t, _) {
        return AnimatedBuilder(
          animation: _glow,
          builder: (context, _) {
            final pulse =
                reduceMotion ? 0.0 : Curves.easeInOut.transform(_glow.value);
            final stretch = 1 + 0.2 * pulse * t;
            final colors = [
              for (var i = 0; i < 4; i++) Color.lerp(idle[i], active[i], t)!,
            ];
            const base = [0.0, 0.38, 0.72, 1.0];
            final stops = [for (final s in base) math.min(1.0, s * stretch)];

            return Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border:
                    Border.all(color: Color.lerp(idleBorder, activeBorder, t)!),
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: colors,
                  stops: stops,
                ),
              ),
              child: Stack(
                children: [
                  if (host || p.isCohost)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(
                          color: host ? _C.hostBadge : _C.cohostBadge,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          host ? 'HOST' : 'CO-HOST',
                          style: AppTheme.latin(
                            fontSize: 8,
                            fontWeight: FontWeight.w800,
                            color: host ? _C.hostBadgeInk : _C.cohostBadgeInk,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 13, 4, 9),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          key: widget.avatarKey,
                          width: 51,
                          height: 51,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _C.avatarBg,
                            boxShadow: t > 0
                                ? [
                                    BoxShadow(
                                      color: ring.withValues(alpha: t),
                                      spreadRadius: 3,
                                    ),
                                  ]
                                : null,
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: CatalogAvatar(
                              avatarId: p.avatarId,
                              size: 51,
                              membership: p.subscriptionTier),
                        ),
                        const SizedBox(height: 7),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: (widget.isSelf && !widget.english
                                    ? AppTheme.thai
                                    : AppTheme.latin)(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            if (p.hostLevel != LiveTalkHostLevel.none) ...[
                              const SizedBox(width: 3),
                              HostLevelDot(level: p.hostLevel, darkBackground: true),
                            ],
                          ],
                        ),
                        const SizedBox(height: 5),
                        if (widget.chainHearts == 0)
                          Text(
                            widget.english ? 'Out' : 'ตกรอบ',
                            style: AppTheme.thai(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF8E98A9),
                            ),
                          )
                        else if (widget.score != null)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (widget.chainHearts != null) ...[
                                ChainHearts(
                                  left: widget.chainHearts!,
                                  max: widget.chainMaxHearts,
                                  size: 11,
                                ),
                                const SizedBox(width: 4),
                              ],
                              Text(
                                '${widget.score} pts',
                                style: AppTheme.latin(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFFFFD93D),
                                ),
                              ),
                            ],
                          )
                        else
                          _SeatStatus(
                            speaking: widget.speaking,
                            micOn: widget.micOn,
                            host: host,
                            english: widget.english,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _SeatStatus extends StatelessWidget {
  const _SeatStatus({
    required this.speaking,
    required this.micOn,
    required this.host,
    required this.english,
  });

  final bool speaking;
  final bool micOn;
  final bool host;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final style = english ? AppTheme.latin : AppTheme.thai;
    if (speaking || micOn) {
      final color =
          speaking ? (host ? _C.hostStatus : _C.speakStatus) : _C.seatStatus;
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(
            speaking
                ? (english ? 'Speaking' : 'กำลังพูด')
                : (english ? 'Mic on' : 'เปิดไมค์'),
            style: style(fontSize: 10, color: color, height: 1.4),
          ),
        ],
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.mic_off_outlined, size: 12, color: _C.seatStatus),
        const SizedBox(width: 4),
        Text(
          english ? 'Muted' : 'ปิดไมค์',
          style: style(fontSize: 10, color: _C.seatStatus, height: 1.4),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Bottom panel: listeners strip + controls + caption.

class _BottomPanel extends StatelessWidget {
  const _BottomPanel({
    required this.room,
    required this.selfId,
    required this.isSpeaker,
    required this.isHost,
    required this.micOn,
    required this.roomAudioOn,
    required this.busy,
    required this.locale,
    required this.onToggleMic,
    required this.onToggleRoomAudio,
    required this.onListen,
    required this.onSpeak,
    required this.onLeave,
    this.onHostTap,
    this.canSpeak = true,
    this.reactionsOpen = false,
    this.onReact,
    this.anchorKey,
    this.speakPro = false,
    this.speakTrialUsed = false,
    this.onSpeakLocked,
    this.hideListeners = false,
    this.speakingIds = const {},
  });

  /// People LiveKit currently hears. Their listener avatars pulse.
  final Set<String> speakingIds;

  /// Speakers during a game: no listener row (more room for the game).
  final bool hideListeners;

  /// My level allows stepping up myself (host can still invite anyone).
  final bool canSpeak;
  final bool reactionsOpen;
  final VoidCallback? onReact;

  /// Reactions float from this listener avatar.
  final GlobalKey Function(String userId)? anchorKey;

  final LiveTalkRoom? room;
  final String? selfId;
  final bool isSpeaker;
  final bool isHost;
  final bool micOn;
  final bool roomAudioOn;
  final bool busy;
  final ContentLocale locale;
  final VoidCallback? onToggleMic;
  final VoidCallback onToggleRoomAudio;
  final VoidCallback onListen;
  final VoidCallback onSpeak;
  final VoidCallback? onSpeakLocked;
  final bool speakPro;
  final bool speakTrialUsed;
  final VoidCallback onLeave;
  final void Function(LiveTalkPerson person)? onHostTap;

  @override
  Widget build(BuildContext context) {
    final english = ContentLocaleResolver.isEnglish(locale);
    final style = english ? AppTheme.latin : AppTheme.thai;
    final listeners = room?.listeners ?? const <LiveTalkPerson>[];
    final count = room?.listenerCount ?? listeners.length;
    final full = room?.isFull ?? false;
    final listenerFull = room?.isListenerFull ?? false;

    return Container(
      decoration: const BoxDecoration(
        color: _C.panel,
        border: Border(top: BorderSide(color: _C.panelBorder)),
      ),
      padding: EdgeInsets.fromLTRB(
        14,
        10,
        14,
        14 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!hideListeners) Row(
            children: [
              const Icon(Icons.headphones_outlined,
                  size: 14, color: _C.listenerTitle),
              const SizedBox(width: 5),
              Text(
                isSpeaker
                    ? '$count'
                    : (english
                        ? '$count · You’re listening'
                        : '$count · คุณกำลังฟัง'),
                style: style(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _C.listenerTitle,
                ),
              ),
            ],
          ),
          if (listeners.isNotEmpty && !hideListeners) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 62,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: listeners.length,
                separatorBuilder: (_, __) => const SizedBox(width: 14),
                itemBuilder: (_, i) {
                  final person = listeners[i];
                  final self = selfId != null && person.userId == selfId;
                  final speaking = speakingIds.contains(person.userId);
                  return GestureDetector(
                    onTap: isHost && !self
                        ? () => onHostTap?.call(person)
                        : null,
                    child: SizedBox(
                    width: 48,
                    child: Column(
                      children: [
                        // Same light circle as the seat avatars, smaller.
                        LiveTalkSpeakRing(
                          speaking: speaking,
                          size: 30,
                          child: Container(
                          key: anchorKey?.call(person.userId),
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _C.avatarBg,
                            border: Border.all(
                              color: self
                                  ? _C.speakRing
                                  : Colors.white.withValues(alpha: 0.18),
                              width: self ? 1.5 : 1,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: CatalogAvatar(
                              avatarId: person.avatarId,
                              size: 30,
                              membership: person.subscriptionTier),
                        ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          self ? (english ? 'You' : 'คุณ') : person.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: style(
                            fontSize: 10,
                            fontWeight: speaking ? FontWeight.w800 : FontWeight.w400,
                            color: speaking ? GameColors.score : _C.listenerName,
                          ),
                        ),
                        SizedBox(
                          height: 8,
                          child: speaking
                              ? const LiveTalkVoiceBars(height: 8, color: GameColors.score)
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: 9),
          Container(
            padding: const EdgeInsets.only(top: 7),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: _C.controlsBorder)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // LINE-call style: line icons only, a slash when something is off.
                _Control(
                  icon: Icons.logout_rounded,
                  label: ContentLocaleResolver.liveTalkLeave(locale),
                  onTap: onLeave,
                ),
                _Control(
                  icon: roomAudioOn
                      ? Icons.volume_up_outlined
                      : Icons.volume_off_outlined,
                  label: roomAudioOn
                      ? (english ? 'Mute room' : 'ปิดเสียงห้อง')
                      : (english ? 'Unmute room' : 'เปิดเสียงห้อง'),
                  onTap: onToggleRoomAudio,
                ),
                _Control(
                  icon: reactionsOpen
                      ? Icons.close_rounded
                      : Icons.emoji_emotions_outlined,
                  label: english ? 'React' : 'รีแอค',
                  onTap: onReact,
                ),
                if (isSpeaker && !isHost)
                  _Control(
                    icon: Icons.headphones_outlined,
                    label: ContentLocaleResolver.liveTalkGoListen(locale),
                    onTap: busy || listenerFull ? null : onListen,
                  ),
                if (isSpeaker)
                  _Control(
                    icon: micOn
                        ? Icons.mic_none_outlined
                        : Icons.mic_off_outlined,
                    label: micOn
                        ? ContentLocaleResolver.liveTalkMicOn(locale)
                        : ContentLocaleResolver.liveTalkMicOff(locale),
                    onTap: onToggleMic,
                  ),
                // Only people whose level fits the room step up themselves;
                // the host can still call anyone up from their name.
                if (!isSpeaker && canSpeak)
                  _Control(
                    icon: Icons.record_voice_over_outlined,
                    label: ContentLocaleResolver.liveTalkGoSpeak(locale),
                    showPro: speakPro,
                    onTap: busy || full
                        ? null
                        : (speakPro && speakTrialUsed
                            ? onSpeakLocked
                            : onSpeak),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Control extends StatelessWidget {
  const _Control({
    required this.icon,
    required this.label,
    required this.onTap,
    this.showPro = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool showPro;

  @override
  Widget build(BuildContext context) {
    final color =
        onTap == null ? Colors.white.withValues(alpha: 0.35) : Colors.white;
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        enabled: onTap != null,
        child: InkResponse(
          onTap: onTap,
          radius: 30,
          child: SizedBox(
            width: 64,
            height: 56,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Icon(icon, size: 28, color: color),
                if (showPro)
                  const Positioned(
                    top: 0,
                    right: 0,
                    child: LiveTalkProPill(compact: true),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

