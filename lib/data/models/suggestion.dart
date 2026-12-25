import 'package:cloud_firestore/cloud_firestore.dart';

/// One message in a suggestion's thread.
class SuggestionReply {
  final String id;

  /// 'staff', 'student' or 'guardian'.
  final String fromKind;
  final String fromName;
  final String body;
  final DateTime createdAt;

  const SuggestionReply({
    required this.id,
    required this.fromKind,
    required this.fromName,
    required this.body,
    required this.createdAt,
  });

  bool get fromSchool => fromKind == 'staff';

  factory SuggestionReply.fromMap(String id, Map<String, dynamic> d) =>
      SuggestionReply(
        id: id,
        fromKind: d['fromKind'] as String? ?? '',
        fromName: d['fromName'] as String? ?? '',
        body: d['body'] as String? ?? '',
        createdAt: _time(d['createdAt']) ?? DateTime.now(),
      );
}

/// A message to the school from a student or parent (`suggestions/{id}`).
class Suggestion {
  final String id;
  final String subject;
  final String body;

  /// Who wrote it ("Parent of Sam" for a guardian) and who it is for.
  final String fromName;
  final String fromKind;
  final String toRole;
  final String toName;

  /// open, seen, resolved or withdrawn.
  final String status;
  final DateTime createdAt;
  final bool unread;
  final List<SuggestionReply> replies;

  const Suggestion({
    required this.id,
    required this.subject,
    required this.body,
    required this.fromName,
    required this.fromKind,
    required this.toRole,
    required this.toName,
    required this.status,
    required this.createdAt,
    this.unread = false,
    this.replies = const [],
  });

  bool get isWithdrawn => status == 'withdrawn';
  bool get isResolved => status == 'resolved';

  /// "To the Registrar", "To Tutor Tia".
  String get toLabel => 'To ${roleLabel(toRole)}'
      '${toRole == 'tutor' && toName.isNotEmpty ? ' $toName' : ''}';

  static String roleLabel(String role) => switch (role) {
        'registrar' => 'the Registrar',
        'principal' => 'the Principal',
        'deputyPrincipal' => 'the Deputy Principal',
        'tutor' => 'Tutor',
        _ => 'the school',
      };

  static String statusLabel(String status) => switch (status) {
        'seen' => 'Seen',
        'resolved' => 'Resolved',
        'withdrawn' => 'Withdrawn',
        _ => 'Sent',
      };

  /// From Firestore, as the person written to reads it.
  factory Suggestion.fromMap(String id, Map<String, dynamic> d) => Suggestion(
        id: id,
        subject: d['subject'] as String? ?? '',
        body: d['body'] as String? ?? '',
        fromName: d['fromName'] as String? ?? '',
        fromKind: d['fromKind'] as String? ?? '',
        toRole: d['toRole'] as String? ?? '',
        toName: d['toName'] as String? ?? '',
        status: d['status'] as String? ?? 'open',
        createdAt: _time(d['createdAt']) ?? DateTime.now(),
      );

  /// From the Worker, as the person who wrote it reads it.
  factory Suggestion.fromJson(Map<String, dynamic> d) => Suggestion(
        id: d['id'] as String,
        subject: d['subject'] as String? ?? '',
        body: d['body'] as String? ?? '',
        fromName: '',
        fromKind: '',
        toRole: d['toRole'] as String? ?? '',
        toName: d['toName'] as String? ?? '',
        status: d['status'] as String? ?? 'open',
        createdAt: _time(d['createdAt']) ?? DateTime.now(),
        unread: d['unread'] == true,
        replies: [
          for (final r in (d['replies'] as List? ?? const []))
            SuggestionReply.fromMap(
                (r as Map)['id'] as String? ?? '', r.cast<String, dynamic>()),
        ],
      );
}

DateTime? _time(Object? v) {
  if (v is Timestamp) return v.toDate();
  if (v is String) return DateTime.tryParse(v)?.toLocal();
  return null;
}
