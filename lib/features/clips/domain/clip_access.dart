/// POST /clips/:id/unlock — practice lock state for one clip.
enum ClipAccessStatus { unlocked, locked, insufficient }

class ClipAccess {
  const ClipAccess({
    required this.status,
    this.kind,
    this.token,
    this.cost = 2,
    this.bananaBalance = 0,
    this.freeLeft = 0,
  });

  final ClipAccessStatus status;

  /// off | pro_max | free | banana
  final String? kind;

  /// Sent back with word-meaning requests.
  final String? token;
  final int cost;
  final int bananaBalance;
  final int freeLeft;

  bool get unlocked => status == ClipAccessStatus.unlocked;

  factory ClipAccess.fromJson(Map<String, dynamic> json) => ClipAccess(
        status: switch (json['status']) {
          'unlocked' => ClipAccessStatus.unlocked,
          'insufficient' => ClipAccessStatus.insufficient,
          _ => ClipAccessStatus.locked,
        },
        kind: json['kind'] as String?,
        token: json['token'] as String?,
        cost: (json['cost'] as num?)?.toInt() ?? 2,
        bananaBalance: (json['bananaBalance'] as num?)?.toInt() ?? 0,
        freeLeft: (json['freeLeft'] as num?)?.toInt() ?? 0,
      );
}
