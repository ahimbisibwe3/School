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
