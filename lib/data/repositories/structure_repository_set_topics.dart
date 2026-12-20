part of 'structure_repository.dart';

extension StructureRepositorySetTopics on StructureRepository {
  /// Sets topics (max 50), removing dropped ones from assignments. Refuses if a
  /// tutor would lose all topics, which would silently widen access. Files keep
  /// labels.
  Future<void> setTopics(String subjectId, List<String> topics) async {
    await ConnectivityGuard.requireOnline();
    final clean = <String>[];
    for (final t in topics) {
      final topic = t.trim();
      if (topic.isNotEmpty && !clean.contains(topic)) clean.add(topic);
    }

    final subjectRef = _subjects.doc(subjectId);
    final before = await subjectRef.get();
    final old = (before.data()?['topics'] as List?)?.whereType<String>().toList() ??
        const <String>[];

    final assignments = await _firestore
        .collection('tutor_assignments')
        .where('subjectId', isEqualTo: subjectId)
        .get();

    final blocked = <String>[];
    final fixes = <DocumentReference<Map<String, dynamic>>, List<String>>{};
    for (final doc in assignments.docs) {
      final held =
          (doc.data()['topics'] as List?)?.whereType<String>().toList() ??
              const <String>[];
      if (held.isEmpty) continue; // the whole subject: nothing to fix
      if (held.every(clean.contains)) continue; // still all valid
      // Keep topics valid both before and after.
      final keep = [
        for (final t in held)
          if (clean.contains(t) && old.contains(t)) t,
      ];
      if (keep.isEmpty) {
        blocked.add(doc.data()['tutorId'] as String? ?? doc.id);
      } else {
        fixes[doc.reference] = keep;
      }
    }

    if (blocked.isNotEmpty) {
      final names = <String>[];
      for (final id in blocked) {
        final tutor = await _firestore.collection('tutors').doc(id).get();
        names.add(tutor.data()?['name'] as String? ?? id);
      }
      throw UnknownFailure(
        'Not saved. ${names.join(', ')} would be left with no topics. '
        'Change their topics first, then remove this one.',
      );
    }

    await const VerificationGate().holdLazy(
      PendingType.subjectTopics,
      target: subjectId,
      summary: () async => 'Change the topics of '
          '"${await recordLabel('subjects/$subjectId')}"',
      payload: () => {'subjectId': subjectId, 'topics': clean},
    );
    final batch = _firestore.batch()
      ..update(subjectRef, {
        'topics': clean.isEmpty ? FieldValue.delete() : clean,
      });
    fixes.forEach((ref, keep) => batch.update(ref, {'topics': keep}));
    await batch.commit();
  }

  /// Moves the subject to Trash (Registrar). Does not cascade to files or
  /// assignments (needs server code).
  Future<void> deleteSubject(String subjectId) =>
      TrashRepository(firestore: _firestore)
          .moveToTrash(kind: TrashKind.subject, id: subjectId);
}
