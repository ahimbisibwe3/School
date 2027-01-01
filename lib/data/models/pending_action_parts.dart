part of 'pending_action.dart';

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

/// True only for an assistant while [senior]'s Auto-verify is off (missing =
/// on). The Deputy is never held back: the Principal has no switch.
bool needsVerification({
  required Senior senior,
  required String? role,
  required List<Object?> roles,
  required Map<String, dynamic>? switches,
}) =>
    senior != Senior.principal &&
    role != senior.name &&
    roles.contains(senior.assistantRole) &&
    !autoVerifyOn(switches, senior);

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
