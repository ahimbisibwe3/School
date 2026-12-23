part of 'tutor_repository.dart';

extension TutorAssignments on TutorRepository {
  /// Registrar only. ID `{tutorId}_{subjectId}` lets rules check it with
  /// exists(). [topics] empty = whole subject; reassigning replaces them.
  Future<TutorAssignment> assignTutorToSubject({
    required String tutorId,
    required String subjectId,
    List<String> topics = const [],
  }) async {
    await ConnectivityGuard.requireOnline();
    await const VerificationGate().holdLazy(
      PendingType.tutorAssign,
      target: tutorId,
      summary: () async =>
          'Assign tutor ${await recordLabel('tutors/$tutorId')} to '
          '${await recordLabel('subjects/$subjectId')}',
      payload: () => {
        'tutorId': tutorId,
        'subjectId': subjectId,
        'topics': topics,
      },
    );
    final assignmentId = '${tutorId}_$subjectId';
    final assignment = TutorAssignment(
      id: assignmentId,
      tutorId: tutorId,
      subjectId: subjectId,
      assignedAt: DateTime.now(),
      topics: topics,
    );
    await _assignments.doc(assignmentId).set(assignment.toFirestore());
    final snapshot = await _assignments.doc(assignmentId).get();
    return TutorAssignment.fromFirestore(snapshot);
  }

  /// Changes the topics one tutor teaches in a subject (empty = the whole
  /// subject). Goes through the same Registrar approval as assigning.
  Future<TutorAssignment> setAssignmentTopics(
    TutorAssignment assignment,
    List<String> topics,
  ) =>
      assignTutorToSubject(
        tutorId: assignment.tutorId,
        subjectId: assignment.subjectId,
        topics: topics,
      );

  /// Gives [newTutorId] the place of [old], with the same topics, then takes
  /// [old] off the subject (to Trash). If the assignment is sent for approval,
  /// the old tutor stays until it is approved and the Registrar removes him.
  Future<void> replaceTutor(TutorAssignment old, String newTutorId) async {
    await assignTutorToSubject(
      tutorId: newTutorId,
      subjectId: old.subjectId,
      topics: old.topics,
    );
    await removeAssignment(old.id);
  }

  /// Copies the tutors of [from] to [to], keeping only topics that [to] has.
  /// A tutor who already teaches [to], or whose chosen topics [to] does not
  /// have, is left out. Returns how many were copied.
  Future<int> copyTutors(Subject from, Subject to) async {
    final source =
        await _assignments.where('subjectId', isEqualTo: from.id).get();
    final existing = await tutorIdsFor(to.id);
    var copied = 0;
    for (final doc in source.docs) {
      final a = TutorAssignment.fromFirestore(doc);
      if (existing.contains(a.tutorId)) continue;
      final topics = [
        for (final t in a.topics)
          if (to.topics.contains(t)) t,
      ];
      if (a.topics.isNotEmpty && topics.isEmpty) continue;
      await assignTutorToSubject(
        tutorId: a.tutorId,
        subjectId: to.id,
        topics: topics,
      );
      copied++;
    }
    return copied;
  }

  /// Who teaches a subject.
  Future<List<String>> tutorIdsFor(String subjectId) async {
    final found =
        await _assignments.where('subjectId', isEqualTo: subjectId).get();
    return [for (final doc in found.docs) doc.data()['tutorId'] as String];
  }

  /// A subject's assignments, live.
  Stream<List<TutorAssignment>> watchForSubject(String subjectId) {
    return _assignments
        .where('subjectId', isEqualTo: subjectId)
        .snapshots()
        .map((snap) => snap.docs.map(TutorAssignment.fromFirestore).toList());
  }

  /// Every assignment, live, for the Registrar's class overview.
  Stream<List<TutorAssignment>> watchAllAssignments() {
    return _assignments
        .snapshots()
        .map((snap) => snap.docs.map(TutorAssignment.fromFirestore).toList());
  }

  /// Tutors covering [topic]; mirrors coversTopic() in rules.
  Future<List<String>> tutorIdsCovering(String subjectId, String? topic) async {
    final found =
        await _assignments.where('subjectId', isEqualTo: subjectId).get();
    return [
      for (final doc in found.docs)
        if (TutorAssignment.fromFirestore(doc).covers(topic))
          doc.data()['tutorId'] as String,
    ];
  }

  /// Removes one subject to Trash (Registrar); account unchanged.
  Future<void> removeAssignment(String assignmentId) async {
    await ConnectivityGuard.requireOnline();
    await TrashRepository(firestore: _firestore)
        .moveToTrash(kind: TrashKind.tutorAssignment, id: assignmentId);
  }

  /// Own assignments, live; empty = "Not yet assigned".
  Stream<List<TutorAssignment>> watchAssignmentsForTutor(String tutorId) {
    return _assignments
        .where('tutorId', isEqualTo: tutorId)
        .snapshots()
        .map((snap) => snap.docs.map(TutorAssignment.fromFirestore).toList());
  }

  /// Assigned subjects (one read each).
  Future<List<Subject>> getAssignedSubjects(String tutorId) async {
    final assignmentSnap =
        await _assignments.where('tutorId', isEqualTo: tutorId).get();

    if (assignmentSnap.docs.isEmpty) return [];

    final subjectIds = assignmentSnap.docs
        .map((doc) => TutorAssignment.fromFirestore(doc).subjectId)
        .toList();

    final subjects = <Subject>[];
    for (final id in subjectIds) {
      final doc = await _firestore.collection('subjects').doc(id).get();
      if (doc.exists) subjects.add(Subject.fromFirestore(doc));
    }
    return subjects;
  }
}
