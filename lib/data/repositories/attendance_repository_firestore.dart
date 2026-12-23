part of 'attendance_repository.dart';

extension AttendanceRepositoryFirestore on AttendanceRepository {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _records =>
      _firestore.collection('student_attendance');

  /// One student's attendance, newest class first.
  Stream<List<Attendance>> watch(String admissionNumber) =>
      _records.doc(AdmissionNumber.bioKey(admissionNumber)).snapshots().map((snapshot) {
        final units = snapshot.data()?['units'] as Map? ?? const {};
        return Attendance.sorted([
          for (final e in units.entries)
            Attendance.fromMap(e.key as String, e.value as Map),
        ]);
      });

  /// Everyone with attendance in a course unit, by admission number. Staff only.
  Future<Map<String, Attendance>> forSubject(String subjectId) async {
    try {
      final found = await _records
          .where(
            FieldPath(['units', subjectId, 'year']),
            isGreaterThan: 0,
          )
          .get();
      return {
        for (final d in found.docs)
          d.data()['admissionNumber'] as String: Attendance.fromMap(
            subjectId,
            (d.data()['units'] as Map)[subjectId] as Map,
          ),
      };
    } on FirebaseException {
      throw const CourseworkFailure(
        'Could not load the attendance. Check your connection and try again.',
      );
    }
  }
}
