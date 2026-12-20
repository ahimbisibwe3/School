part of 'student_reentry_repository.dart';

extension StudentReentryRepositoryStudents on StudentReentryRepository {
  CollectionReference<Map<String, dynamic>> get _students =>
      _firestore.collection('students');

  DocumentReference<Map<String, dynamic>> _numberRef(String number) =>
      _firestore
          .collection('student_numbers')
          .doc(StudentNumber.bioKey(number));

  CollectionReference<Map<String, dynamic>> _events(String personId) =>
      _firestore
          .collection('student_movements')
          .doc(personId)
          .collection('events');

  DocumentReference<Map<String, dynamic>> _bio(String studentNumber) =>
      _firestore
          .collection('student_bio')
          .doc(StudentNumber.bioKey(studentNumber));

  /// Students who wait to be re-entered: pushed back or on leave, and not
  /// already replaced. Only these are read, not every student.
  Future<List<StudentRecord>> held() async {
    try {
      final snap = await _students.where('status', whereIn: [
        for (final kind in ReentryKind.values) kind.fromStatus.name,
      ]).get();
      return [
        for (final d in snap.docs)
          if (d.data()['movedTo'] == null) StudentRecord.fromFirestore(d),
      ];
    } on FirebaseException {
      throw const UnknownFailure(
        'Could not load the students waiting for re-entry. Check your '
        'connection and permissions.',
      );
    }
  }
}
