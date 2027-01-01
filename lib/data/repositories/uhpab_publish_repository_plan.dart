part of 'uhpab_publish_repository.dart';

extension UhpabPublishRepositoryPlan on UhpabPublishRepository {
  /// What publishing the semester named by [semesterKey] would do, from what
  /// is stored now. Nothing is written.
  Future<PublishPlan> buildPlan(String semesterKey) async {
    try {
      final snap = await _firestore.collection('students').get();
      // An archived (or terminated, or transferred out) student's data is not
      // published.
      final students = [
        for (final d in snap.docs)
          if (!UhpabPublishRepository.unpublishable
              .contains(StudentRecord.fromFirestore(d).status))
            StudentRecord.fromFirestore(d),
      ];
      // Subjects marked practical, found once for every student.
      final subjects = await _firestore.collection('subjects').get();
      final practical = {
        for (final d in subjects.docs)
          if (Subject.fromFirestore(d).practical) d.id,
      };
      final outcomes = <PublishOutcome>[];
      for (var i = 0; i < students.length; i += UhpabPublishRepository._readChunk) {
        final chunk = students.skip(i).take(UhpabPublishRepository._readChunk);
        final done = await Future.wait([
          for (final s in chunk) _evaluate(s, semesterKey, practical),
        ]);
        outcomes.addAll(done.whereType<PublishOutcome>());
      }
      outcomes.sort((a, b) =>
          a.student.admissionNumber.compareTo(b.student.admissionNumber));
      return PublishPlan(outcomes);
    } on FirebaseException {
      throw const CourseworkFailure(
        'Could not read the registrations. Check your connection and '
        'permissions.',
      );
    }
  }
}
