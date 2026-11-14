enum BugTicketStatus { open, done }

BugTicketStatus parseBugTicketStatus(String? raw) {
  switch (raw?.trim().toLowerCase()) {
    case 'done':
    case 'resolved':
    case 'closed':
      return BugTicketStatus.done;
    default:
      return BugTicketStatus.open;
  }
}

class BugTicket {
  const BugTicket({
    required this.id,
    required this.ticketNumber,
    required this.ticketCode,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final int ticketNumber;
  final String ticketCode;
  final BugTicketStatus status;
  final DateTime createdAt;

  factory BugTicket.fromJson(Map<String, dynamic> json) {
    final number = (json['ticketNumber'] as num?)?.toInt() ?? 0;
    final code = (json['ticketCode'] as String?)?.trim();
    return BugTicket(
      id: json['id'] as String? ?? '',
      ticketNumber: number,
      ticketCode: (code == null || code.isEmpty) ? 'B-$number' : code,
      status: parseBugTicketStatus(json['status'] as String?),
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

class BugTicketMessage {
  const BugTicketMessage({
    required this.id,
    required this.fromTeam,
    required this.body,
    required this.createdAt,
  });

  final String id;
  final bool fromTeam;
  final String body;
  final DateTime createdAt;

  factory BugTicketMessage.fromJson(Map<String, dynamic> json) {
    return BugTicketMessage(
      id: json['id'] as String? ?? '',
      fromTeam: json['author'] == 'admin',
      body: json['body'] as String? ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

/// Ticket with its original report text and reply thread.
class BugTicketThread {
  const BugTicketThread({
    required this.ticket,
    required this.message,
    required this.messages,
  });

  final BugTicket ticket;
  final String message;
  final List<BugTicketMessage> messages;

  bool get hasTeamReply => messages.any((m) => m.fromTeam);

  factory BugTicketThread.fromJson(Map<String, dynamic> json) {
    final raw = json['messages'];
    return BugTicketThread(
      ticket: BugTicket.fromJson(json),
      message: json['message'] as String? ?? '',
      messages: raw is List
          ? raw
              .whereType<Map<String, dynamic>>()
              .map(BugTicketMessage.fromJson)
              .toList(growable: false)
          : const [],
    );
  }
}
