import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:livekit_client/livekit_client.dart';

/// One caption packet from the captions agent (host speech → text).
/// Interim packets ([isFinal] false) share an [id] and replace each other.
class LiveTalkCaption {
  const LiveTalkCaption({
    required this.id,
    required this.speakerId,
    required this.text,
    required this.isFinal,
  });

  final String id;
  final String speakerId;
  final String text;
  final bool isFinal;
}

/// Thin LiveKit wrapper. Empty url/token keeps the room UI usable offline.
///
/// Publishes who is speaking right now ([speakingIds]) and whose mic is on
/// ([micOnIds]) by LiveKit identity, which the API sets to the user id.
class LiveTalkRtc extends ChangeNotifier {
  Room? _room;
  EventsListener<RoomEvent>? _listener;

  /// LiveKit identity (API user id) joined or left the media room.
  void Function(String identity, {required bool joined})? onMembershipChanged;

  /// LiveKit dropped us (kick, room deleted, or transport). [kicked] is true
  /// when RoomService.RemoveParticipant ran.
  void Function({required bool kicked})? onForceDisconnected;

  /// Someone in the room sent an emoji reaction (X Spaces style).
  void Function(String identity, String emoji)? onReaction;

  /// Captions agent sent a line (host-only STT on LiveKit Cloud).
  void Function(LiveTalkCaption caption)? onCaption;

  /// Live Talk game state from the API (server packet, no participant).
  void Function(List<int> data)? onGamePacket;

  /// Draw & Guess strokes from a participant (the app checks it's the drawer).
  void Function(String identity, List<int> data)? onDrawPacket;

  static const gameTopic = 'lt-game';
  static const drawTopic = 'lt-draw';

  static const reactionTopic = 'reaction';
  static const captionTopic = 'caption';

  /// Thai for a finished caption line: {"id": "<caption id>", "th": "..."}.
  static const translationTopic = 'caption_tr';

  /// Captions agent translated a finished line to Thai.
  void Function(String captionId, String thai)? onTranslation;

  /// LiveKit agents join as `agent-<job id>`; they are not people.
  static bool isAgentIdentity(String identity) =>
      identity.startsWith('agent-');

  /// The captions agent is in the room (CC can work).
  bool get captionsAgentPresent =>
      _room?.remoteParticipants.values
          .any((p) => isAgentIdentity(p.identity)) ??
      false;
  static const reactions = ['👏', '😂', '❤️', '👍', '✋', '🐢'];
  DateTime _lastReactionAt = DateTime.fromMillisecondsSinceEpoch(0);

  // Debug view (room → long-press CC): what LiveKit actually delivered.
  final Map<String, int> debugDataByTopic = {};
  int debugCaptionCount = 0;
  DateTime? debugLastCaptionAt;
  String? debugLastCaption;
  String? debugLastError;
  DateTime? debugConnectedAt;
  String? debugLastDisconnect;

  String get debugRoomName => _room?.name ?? '';
  String get debugConnectionState =>
      _room?.connectionState.name ?? 'disconnected';

  /// identity → "agent"/"mic on"/"mic off", everyone LiveKit sees remotely.
  Map<String, String> get debugRemoteParticipants => {
        for (final p in _room?.remoteParticipants.values ??
            const <RemoteParticipant>[])
          p.identity: isAgentIdentity(p.identity)
              ? 'agent'
              : (p.isMicrophoneEnabled() ? 'mic on' : 'mic off'),
      };

  Set<String> _speaking = const {};
  Set<String> _micOn = const {};
  bool _roomAudioOn = true;

  /// Room audio held off for a moment (Game Mic "Hold to answer").
  bool _roomAudioHeld = false;
  bool _selfDisconnect = false;

  bool get _hearRoom => _roomAudioOn && !_roomAudioHeld;

  /// Whether we hear the room (remote audio). Local only — others are unaffected.
  bool get roomAudioOn => _roomAudioOn;

  bool get isConnected => _room != null;
  String? get localIdentity => _room?.localParticipant?.identity;
  bool get canPublish =>
      _room?.localParticipant?.permissions.canPublish ?? true;
  Set<String> get speakingIds => _speaking;
  Set<String> get micOnIds => _micOn;

  Future<void> connect({
    required String url,
    required String token,
    bool microphoneEnabled = false,
  }) async {
    if (url.isEmpty || token.isEmpty) return;
    await disconnect();
    _selfDisconnect = false;
    final room = Room(
      roomOptions: const RoomOptions(adaptiveStream: true, dynacast: true),
    );
    try {
      await room.connect(url, token);
      await room.localParticipant?.setMicrophoneEnabled(microphoneEnabled);
      _room = room;
      debugConnectedAt = DateTime.now();
      debugLastError = null;
      _listen(room);
      _refreshMics();
    } catch (e, st) {
      debugPrint('LiveTalkRtc connect failed: $e\n$st');
      debugLastError = 'connect: $e';
      await room.dispose();
    }
  }

  void _listen(Room room) {
    final listener = room.createListener();
    _listener = listener;
    listener
      ..on<ActiveSpeakersChangedEvent>((event) {
        final next = {
          for (final p in event.speakers)
            if (p.identity.isNotEmpty) p.identity,
        };
        if (!setEquals(next, _speaking)) {
          _speaking = next;
          notifyListeners();
        }
      })
      ..on<TrackSubscribedEvent>((event) {
        final track = event.track;
        if (!_hearRoom && track is RemoteAudioTrack) {
          unawaited(_setPublicationAudio(event.publication, track, false));
        }
      })
      ..on<TrackMutedEvent>((_) => _refreshMics())
      ..on<TrackUnmutedEvent>((_) => _refreshMics())
      ..on<TrackPublishedEvent>((_) => _refreshMics())
      ..on<TrackUnpublishedEvent>((_) => _refreshMics())
      ..on<LocalTrackPublishedEvent>((_) => _refreshMics())
      ..on<LocalTrackUnpublishedEvent>((_) => _refreshMics())
      ..on<ParticipantConnectedEvent>((event) {
        _refreshMics();
        final id = event.participant.identity;
        if (isAgentIdentity(id)) {
          notifyListeners();
          return;
        }
        if (id.isNotEmpty) onMembershipChanged?.call(id, joined: true);
      })
      ..on<ParticipantDisconnectedEvent>((event) {
        _refreshMics();
        final id = event.participant.identity;
        if (isAgentIdentity(id)) {
          notifyListeners();
          return;
        }
        if (id.isNotEmpty) onMembershipChanged?.call(id, joined: false);
      })
      ..on<ParticipantPermissionsUpdatedEvent>((event) {
        final local = room.localParticipant;
        if (local == null || event.participant.sid != local.sid) return;
        if (!event.permissions.canPublish) {
          unawaited(() async {
            try {
              await local.setMicrophoneEnabled(false);
            } catch (_) {}
          }());
        }
        _refreshMics();
      })
      ..on<DataReceivedEvent>((event) {
        final topic = event.topic ?? '(none)';
        debugDataByTopic[topic] = (debugDataByTopic[topic] ?? 0) + 1;
        final id = event.participant?.identity ?? '';
        if (event.topic == gameTopic) {
          // Only the API (server-sent, no participant) may set game state.
          if (event.participant == null) onGamePacket?.call(event.data);
          return;
        }
        if (id.isEmpty) return;
        if (event.topic == drawTopic) {
          onDrawPacket?.call(id, event.data);
          return;
        }
        if (event.topic == captionTopic) {
          // Only the agent may caption (anyone can publish data).
          if (isAgentIdentity(id)) _onCaptionData(event.data);
          return;
        }
        if (event.topic == translationTopic) {
          if (isAgentIdentity(id)) _onTranslationData(event.data);
          return;
        }
        if (event.topic != reactionTopic) return;
        try {
          final json = jsonDecode(utf8.decode(event.data));
          final emoji = json is Map ? json['e'] : null;
          if (emoji is String && reactions.contains(emoji)) {
            onReaction?.call(id, emoji);
          }
        } catch (_) {}
      })
      ..on<RoomDisconnectedEvent>((event) {
        debugLastDisconnect = '${event.reason?.name ?? 'unknown'}'
            ' @ ${DateTime.now().toIso8601String().substring(11, 19)}';
        if (_selfDisconnect) return;
        onForceDisconnected?.call(
          kicked: event.reason == DisconnectReason.participantRemoved,
        );
      });
  }

  void _onCaptionData(List<int> data) {
    try {
      final json = jsonDecode(utf8.decode(data));
      if (json is! Map) return;
      final id = json['id'];
      final spk = json['spk'];
      final text = json['t'];
      if (id is! String || spk is! String || text is! String) return;
      final trimmed = text.trim();
      if (trimmed.isEmpty) return;
      debugCaptionCount++;
      debugLastCaptionAt = DateTime.now();
      debugLastCaption = '${json['f'] == true ? 'final' : 'interim'}: $trimmed';
      onCaption?.call(LiveTalkCaption(
        id: id,
        speakerId: spk,
        text: trimmed,
        isFinal: json['f'] == true,
      ));
    } catch (e) {
      debugLastError = 'caption parse: $e';
    }
  }

  void _onTranslationData(List<int> data) {
    try {
      final json = jsonDecode(utf8.decode(data));
      if (json is! Map) return;
      final id = json['id'];
      final th = json['th'];
      if (id is! String || th is! String || th.trim().isEmpty) return;
      onTranslation?.call(id, th.trim());
    } catch (e) {
      debugLastError = 'translation parse: $e';
    }
  }

  void _refreshMics() {
    final room = _room;
    if (room == null) return;
    final next = <String>{};
    final local = room.localParticipant;
    if (local != null && local.isMicrophoneEnabled()) {
      next.add(local.identity);
    }
    for (final p in room.remoteParticipants.values) {
      if (isAgentIdentity(p.identity)) continue;
      if (p.isMicrophoneEnabled()) next.add(p.identity);
    }
    if (!setEquals(next, _micOn)) {
      _micOn = next;
      notifyListeners();
    }
  }

  /// Mute / unmute everyone else for this listener only.
  Future<void> setRoomAudioEnabled(bool enabled) async {
    _roomAudioOn = enabled;
    notifyListeners();
    await _applyRoomAudio();
  }

  /// Silence the room while the Game Mic records, then restore the user's
  /// own setting (the speaker button state is not changed).
  Future<void> holdRoomAudio(bool held) async {
    if (_roomAudioHeld == held) return;
    _roomAudioHeld = held;
    await _applyRoomAudio();
  }

  Future<void> _applyRoomAudio() async {
    final room = _room;
    if (room == null) return;
    final on = _hearRoom;
    for (final p in room.remoteParticipants.values) {
      for (final pub in p.audioTrackPublications) {
        await _setPublicationAudio(pub, pub.track, on);
      }
    }
  }

  /// Disabling only the local media track still played on some iPhones;
  /// the publication disable also asks the server to stop sending it.
  Future<void> _setPublicationAudio(
    RemoteTrackPublication pub,
    Track? track,
    bool on,
  ) async {
    try {
      if (on) {
        await pub.enable();
        await track?.enable();
      } else {
        await track?.disable();
        await pub.disable();
      }
    } catch (e) {
      debugPrint('LiveTalkRtc room audio toggle failed: $e');
    }
  }

  /// Broadcast a reaction (lossy, data channel; no server). At most one a
  /// second per person. Returns false when throttled or offline.
  Future<bool> sendReaction(String emoji) async {
    final local = _room?.localParticipant;
    if (local == null || !reactions.contains(emoji)) return false;
    final now = DateTime.now();
    if (now.difference(_lastReactionAt) < const Duration(seconds: 1)) {
      return false;
    }
    _lastReactionAt = now;
    try {
      await local.publishData(
        utf8.encode(jsonEncode({'e': emoji})),
        reliable: false,
        topic: reactionTopic,
      );
      return true;
    } catch (e) {
      debugPrint('LiveTalkRtc reaction failed: $e');
      return false;
    }
  }

  /// Draw & Guess stroke packet to the room (reliable, ordered).
  Future<void> publishDraw(Map<String, Object?> packet) async {
    final local = _room?.localParticipant;
    if (local == null) return;
    try {
      await local.publishData(
        utf8.encode(jsonEncode(packet)),
        reliable: true,
        topic: drawTopic,
      );
    } catch (e) {
      debugPrint('LiveTalkRtc draw failed: $e');
    }
  }

  /// Drop and re-create the mic track. After another recorder (Game Mic)
  /// used the microphone, iOS can leave the old track silent.
  Future<void> republishMicrophone() async {
    final local = _room?.localParticipant;
    if (local == null) return;
    try {
      final pub = local.getTrackPublicationBySource(TrackSource.microphone);
      if (pub != null) await local.removePublishedTrack(pub.sid);
      await local.setMicrophoneEnabled(true);
    } catch (e) {
      debugPrint('LiveTalkRtc mic republish failed: $e');
      debugLastError = 'mic republish: $e';
    }
    _refreshMics();
  }

  Future<void> setMicrophoneEnabled(bool enabled) async {
    await _room?.localParticipant?.setMicrophoneEnabled(enabled);
    _refreshMics();
  }

  Future<void> disconnect() async {
    _selfDisconnect = true;
    final room = _room;
    _room = null;
    await _listener?.dispose();
    _listener = null;
    if (_speaking.isNotEmpty || _micOn.isNotEmpty) {
      _speaking = const {};
      _micOn = const {};
      notifyListeners();
    }
    if (room == null) return;
    try {
      await room.disconnect();
    } finally {
      await room.dispose();
    }
  }
}
