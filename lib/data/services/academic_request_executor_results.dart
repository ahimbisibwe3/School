part of 'academic_request_executor.dart';

extension AcademicRequestExecutorResults on AcademicRequestExecutor {
  /// Publishes a semester, or one student's marks, once the Registrar has
  /// approved it.
  Future<void> _applyResultsPublish(Map<String, dynamic> p) async {
    final repository = UhpabPublishRepository();
    final studentId = p['studentId'] as String?;
    if (studentId != null) {
      // One student's marks, not the whole semester.
      final doc = await FirebaseFirestore.instance
          .collection('students')
          .doc(studentId)
          .get();
      if (!doc.exists) {
        throw const CourseworkFailure('That student no longer exists.');
      }
      await repository.publishStudentMarks(
        student: StudentRecord.fromFirestore(doc),
        semesterKey: p['semesterKey'] as String,
        expectedHeadline: p['headline'] as String,
      );
      return;
    }
    final plan = await repository.buildPlan(p['semesterKey'] as String);
    // The Registrar approves what was proposed, not something newer.
    if (plan.headline != p['headline'] as String) {
      throw const CourseworkFailure(
        'The marks or registrations changed after this request. Reject '
        'it and ask for the results to be checked again.',
      );
    }
    await repository.publish(
      semesterKey: p['semesterKey'] as String,
      plan: plan,
    );
  }
}
