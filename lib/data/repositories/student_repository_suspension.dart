part of 'student_repository.dart';

extension StudentSuspension on StudentRepository {
  CollectionReference<Map<String, dynamic>> _suspensionLog(String studentId) =>
      _firestore
          .collection('student_suspensions')
          .doc(studentId)
          .collection('events');

  String _signedInUid() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    return uid;
  }

  /// The Registrar sends a student home. The student stays Active; the terms
  /// go on the record and the same batch adds a line to the suspension log,
  /// so neither is written without the other.
  Future<void> suspendStudent({
    required StudentRecord student,
    required Suspension suspension,
  }) async {
    await ConnectivityGuard.requireOnline();
    final uid = _signedInUid();
    try {
      final batch = _firestore.batch();
      batch.update(_students.doc(student.id), {
        'suspension': suspension.toMap(),
      });
      batch.set(_suspensionLog(student.id).doc(), {
        'kind': 'suspended',
        'studentName': student.name,
        'admissionNumber': student.admissionNumber,
        'reason': suspension.reason.trim(),
        'days': suspension.days,
        'returnDate': suspension.returnDate,
        'accompaniedBy': suspension.accompaniedBy.trim(),
        'bring': suspension.bring.trim(),
        'createdBy': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
    } on FirebaseException {
      throw const UnknownFailure(
        'Could not save. Check your connection and permissions.',
      );
    }
  }

  /// The Registrar ends a suspension early (or tidies it after the return
  /// date). The log keeps both lines.
  Future<void> endSuspension({required StudentRecord student}) async {
    await ConnectivityGuard.requireOnline();
    final uid = _signedInUid();
    try {
      final batch = _firestore.batch();
      batch.update(_students.doc(student.id), {
        'suspension': FieldValue.delete(),
      });
      batch.set(_suspensionLog(student.id).doc(), {
        'kind': 'ended',
        'studentName': student.name,
        'admissionNumber': student.admissionNumber,
        'createdBy': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
    } on FirebaseException {
      throw const UnknownFailure(
        'Could not save. Check your connection and permissions.',
      );
    }
  }
}
