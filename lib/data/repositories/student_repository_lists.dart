part of 'student_repository.dart';

extension StudentLists on StudentRepository {
  /// Admission numbers that start with [prefix], for suggesting the next one.
  /// Staff only: listing students is not open to the public.
  Future<List<String>> numbersWithPrefix(String prefix) async {
    final head = AdmissionNumber.normalize(prefix);
    try {
      final query = await _students
          .where('admissionNumber', isGreaterThanOrEqualTo: head)
          .where('admissionNumber', isLessThan: '$head\uf8ff')
          .get();
      return [
        for (final doc in query.docs) doc.data()['admissionNumber'] as String,
      ];
    } on FirebaseException {
      throw const UnknownFailure(
        'Could not look up the existing numbers. Check your connection.',
      );
    }
  }

  /// The admission numbers already in one class (an intake and a track), so the
  /// next student follows them. Staff only.
  Future<List<String>> numbersInClass(String intake, ProgramType track) async {
    try {
      final query = await _students
          .where('intake', isEqualTo: intake)
          .where('programType', isEqualTo: track.name)
          .get();
      return [
        for (final doc in query.docs) doc.data()['admissionNumber'] as String,
      ];
    } on FirebaseException {
      throw const UnknownFailure(
        'Could not look up the class. Check your connection.',
      );
    }
  }

  /// Every student whose set is [set]. Staff only (listing is not public).
  Future<List<StudentRecord>> inSet(num set) async {
    try {
      final query = await _students.where('setNumber', isEqualTo: set).get();
      return [for (final doc in query.docs) StudentRecord.fromFirestore(doc)];
    } on FirebaseException {
      throw const UnknownFailure(
        'Could not look up the set. Check your connection.',
      );
    }
  }

  /// Only the students in a class, live. Class lists and attendance need no
  /// more, and the archive grows every year.
  Stream<List<StudentRecord>> watchEnrolled() {
    return _students.where('status', whereIn: StudentRepository.enrolledStatuses).snapshots().map(
          (snap) => snap.docs.map(StudentRecord.fromFirestore).toList(),
        );
  }

  /// Every student except the archived ones, live. The archive grows every
  /// year, so a list that is not asked for it should not read it.
  Stream<List<StudentRecord>> watchExceptArchived() {
    return _students.where('status', isNotEqualTo: 'archived').snapshots().map(
          (snap) => snap.docs.map(StudentRecord.fromFirestore).toList(),
        );
  }

  /// Every student who is not archived. A terminated course is archived, so
  /// rosters, counts and publishing lists built from this never include one.
  Stream<List<StudentRecord>> watchAllStudents() => watchExceptArchived();

  /// Every student, the archive included: only for the Archive view.
  Stream<List<StudentRecord>> watchIncludingArchived() {
    return _students.snapshots().map(
          (snap) => snap.docs.map(StudentRecord.fromFirestore).toList(),
        );
  }
}
