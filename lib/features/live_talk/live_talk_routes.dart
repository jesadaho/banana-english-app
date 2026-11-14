abstract final class LiveTalkRoutes {
  static const list = '/conversation/live-talk';
  static const create = '/conversation/live-talk/create';
  static String room(String id) => '/conversation/live-talk/$id';
}

class LiveTalkRoomArgs {
  const LiveTalkRoomArgs({
    required this.roomId,
    required this.role,
    required this.livekitUrl,
    required this.token,
    this.title = '',
  });

  final String roomId;
  final String role;
  final String livekitUrl;
  final String token;
  final String title;
}
