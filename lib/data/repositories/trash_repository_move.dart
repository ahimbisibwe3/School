part of 'trash_repository.dart';

extension TrashRepositoryMove on TrashRepository {
  /// Moves one document to Trash. Nothing happens if it is already gone. The
  /// label defaults to the document's name or title, then its id.
  Future<void> moveToTrash({
    required TrashKind kind,
    required String id,
    String? label,
  }) async {
    final original = _firestore.collection(kind.collection).doc(id);
    final type = switch (kind) {
      TrashKind.subject => PendingType.subjectDelete,
      TrashKind.timetable => PendingType.timetableDelete,
      TrashKind.tutorAssignment => PendingType.assignmentRemove,
      // A report is ignored through the inbox, which holds it itself.
      TrashKind.disciplineReport => null,
    };
    if (type != null) {
      await ConnectivityGuard.requireOnline();
      await TrashRepository._gate.holdLazy(
        type,
        target: original.path,
        summary: () async {
          String name = label ?? id;
          if (label == null) {
            try {
              final data = (await original.get()).data();
              if (data != null) name = TrashRepository.labelOf(data, id);
            } on FirebaseException {
              // The id will do.
            }
          }
          return '${type.label}: "$name" (moves to Trash)';
        },
        payload: () => {'id': id},
      );
    }
    await _run(() async {
      final found = await original.get();
      final data = found.data();
      if (!found.exists || data == null) return;
      final batch = _firestore.batch();
      stage(
        batch,
        kind: kind,
        original: original,
        data: data,
        label: label ?? TrashRepository.labelOf(data, id),
      );
      await batch.commit();
    }, 'Could not delete. Check your connection and permissions.');
  }
}
