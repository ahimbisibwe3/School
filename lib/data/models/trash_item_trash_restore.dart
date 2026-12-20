part of 'trash_item.dart';

/// The data to write back when an item is restored. The rules decide what the
/// recreated document must look like, so each kind is fixed up to pass them.
class TrashRestore {
  const TrashRestore._();

  /// [serverTime] stands for `FieldValue.serverTimestamp()`.
  static Map<String, dynamic> prepare(
    TrashItem item, {
    required String uid,
    required Object serverTime,
  }) {
    final data = Map<String, dynamic>.from(item.snapshot);
    switch (item.kind) {
      case TrashKind.disciplineReport:
        // Back in the inbox, undecided.
        return data
          ..['state'] = 'pending'
          ..['outcome'] = ''
          ..['decidedBy'] = null
          ..['decidedAt'] = null;
      case TrashKind.timetable:
        // The rules stamp a created timetable with the creator and the time.
        return data
          ..['createdBy'] = uid
          ..['createdAt'] = serverTime
          ..['updatedBy'] = uid
          ..['updatedAt'] = serverTime;
      case TrashKind.subject:
      case TrashKind.tutorAssignment:
        return data;
    }
  }
}
