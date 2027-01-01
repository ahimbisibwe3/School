part of 'student_reentry_repository.dart';

extension StudentReentryRepositoryRecordsOf on StudentReentryRepository {
  /// Every record of one person (one per admission number), oldest first.
  Future<List<StudentRecord>> recordsOf(String personId) async {
    try {
      final byPerson =
          await _students.where('personId', isEqualTo: personId).get();
      final records = [
        for (final d in byPerson.docs) StudentRecord.fromFirestore(d),
      ];
      // A record made before person links existed has no `personId`; its own
      // ID is the person's.
      if (!records.any((r) => r.id == personId)) {
        final first = await _students.doc(personId).get();
        if (first.exists) records.add(StudentRecord.fromFirestore(first));
      }
      return records..sort((a, b) => a.admittedAt.compareTo(b.admittedAt));
    } on FirebaseException {
      throw const UnknownFailure('Could not load the student records.');
    }
  }

  /// The latest automatic change logged for the person when results were
  /// published (a pushback, for example), with its reason; null if none.
  Future<String?> latestLoggedReason(String personId, String kind) async {
    try {
      final snap = await _firestore
          .collection('lifecycle_log')
          .where('personId', isEqualTo: personId)
          .get();
      String? reason;
      DateTime? latest;
      for (final d in snap.docs) {
        final data = d.data();
        if (data['kind'] != kind) continue;
        final at = (data['createdAt'] as Timestamp?)?.toDate();
        if (at == null) continue;
        if (latest == null || at.isAfter(latest)) {
          latest = at;
          reason = data['reason'] as String?;
        }
      }
      return reason;
    } on FirebaseException {
      return null;
    }
  }
}
