import 'package:cloud_firestore/cloud_firestore.dart';

part 'pending_action_pending_type.dart';

/// The people whose subordinates' work can need approval. The Principal's
/// subordinate is the Deputy, known by role rather than a granted one.
enum Senior {
  principal('Principal', 'deputyPrincipal'),
  registrar('Registrar', 'registrarAssistant'),
  bursar('Bursar', 'bursarAssistant');

  final String label;

  /// The role (in the staff record's `roles`) of this senior's assistants.
  final String assistantRole;

  const Senior(this.label, this.assistantRole);
}

enum PendingStatus {
  pending('Waiting'),
  approved('Approved'),
  rejected('Rejected');

  final String label;
  const PendingStatus(this.label);
}

/// True only for a subordinate (an assistant, or the Deputy) while [senior]'s
/// Auto-verify is off (missing = on).
bool needsVerification({
  required Senior senior,
  required String? role,
  required List<Object?> roles,
  required Map<String, dynamic>? switches,
}) =>
    role != senior.name &&
    (senior == Senior.principal
        ? role == senior.assistantRole
        : roles.contains(senior.assistantRole)) &&
    !autoVerifyOn(switches, senior);

bool autoVerifyOn(Map<String, dynamic>? switches, Senior senior) =>
    switches?[senior.name] != false;

/// Every value, so the senior sees exactly what will be written.
List<String> describePayload(Object? value, [String indent = '']) {
  final entries = value is Map
      ? [for (final e in value.entries) ('${e.key}', e.value as Object?)]
      : value is List
          ? [for (var i = 0; i < value.length; i++) ('${i + 1}', value[i] as Object?)]
          : <(String, Object?)>[];
  // A list keeps its order.
  if (value is Map) entries.sort((a, b) => a.$1.compareTo(b.$1));
  return [
    for (final (key, item) in entries)
      if (item is Map || item is List) ...[
        '$indent$key:',
        ...describePayload(item, '$indent    '),
      ] else
        '$indent$key: ${item ?? '(removed)'}',
  ];
}

/// One entry in `pending_actions`.
class PendingAction {
  final String id;
  final Senior senior;

  /// Null if this version of the app does not know the stored type.
  final PendingType? type;
  final String target;
  final String summary;
  final Map<String, dynamic> payload;
  final String requestedBy;
  final String requestedByName;
  final PendingStatus status;
  final String reason;
  final DateTime? createdAt;

  const PendingAction({
    required this.id,
    required this.senior,
    required this.type,
    required this.target,
    required this.summary,
    required this.payload,
    required this.requestedBy,
    required this.requestedByName,
    required this.status,
    this.reason = '',
    this.createdAt,
  });

  /// A type that belongs to the other senior is never carried out.
  bool get canApprove => type != null && type!.senior == senior;

  factory PendingAction.fromMap(String id, Map<String, dynamic> data) =>
      PendingAction(
        id: id,
        senior: Senior.values.byName(data['senior'] as String),
        type: PendingType.fromWire(data['type']),
        target: data['target'] as String,
        summary: data['summary'] as String,
        payload: Map<String, dynamic>.from(data['payload'] as Map),
        requestedBy: data['requestedBy'] as String,
        requestedByName: data['requestedByName'] as String,
        status: PendingStatus.values.byName(data['status'] as String),
        reason: data['reason'] as String? ?? '',
        createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      );
}
