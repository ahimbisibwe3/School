part of 'student_repository.dart';

extension StudentUpdates on StudentRepository {
  /// The Registrar and assistants (the secretary) type these; blank clears.
  /// [setNumber] may be x.5 after a pushback.
  Future<void> updateSetAndNsin({
    required String studentId,
    num? setNumber,
    String? uhpabNsin,
  }) async {
    await ConnectivityGuard.requireOnline();
    try {
      await _students.doc(studentId).update({
        'setNumber': setNumber ?? FieldValue.delete(),
        'uhpabNsin': uhpabNsin == null || uhpabNsin.isEmpty
            ? FieldValue.delete()
            : uhpabNsin,
      });
    } on FirebaseException {
      throw const UnknownFailure(
        'Could not save. Check your connection and permissions.',
      );
    }
  }

  /// The Registrar, or an assistant (it waits for approval while the
  /// Registrar's Auto-verify is off), sets status; never deleted. A transfer out needs
  /// [transferLetter]; a leave needs [leaveReason] and [leaveSemesters] (the
  /// rules refuse it otherwise). The details belong to their status alone, so
  /// any other status clears them.
  Future<void> updateStudentStatus({
    required String studentId,
    required StudentStatus status,
    String? transferLetter,
    String? leaveReason,
    int? leaveSemesters,
  }) async {
    await ConnectivityGuard.requireOnline();
    await holdStatusChange(
      studentId: studentId,
      status: status,
      transferLetter: transferLetter,
      leaveReason: leaveReason,
      leaveSemesters: leaveSemesters,
    );
    final transferred = status == StudentStatus.transferredOut;
    final onLeave = status == StudentStatus.onLeave;
    await _students.doc(studentId).update({
      'status': status.name,
      'transferLetter': transferred && transferLetter != null
          ? transferLetter
          : FieldValue.delete(),
      'leaveReason':
          onLeave && leaveReason != null ? leaveReason : FieldValue.delete(),
      'leaveSemesters': onLeave && leaveSemesters != null
          ? leaveSemesters
          : FieldValue.delete(),
    });
  }
}
