part of 'uhpab_publish_repository.dart';

extension UhpabPublishRepositoryPublishStudent on UhpabPublishRepository {
  /// Publishes one student's marks and sittings for [semesterKey]: typed
  /// marks are published, and a registered paper with no result is recorded
  /// as missed with no result (and logged as missed). The status is never
  /// changed and no semester record is made, so the semester can still be
  /// published later. An assistant's publish waits for the
  /// Registrar (the same [PendingType.resultsPublish] request, with the
  /// student named). [expectedHeadline] is set when the Registrar approves a
  /// request: the marks must still be what was proposed.
  Future<void> publishStudentMarks({
    required StudentRecord student,
    required String semesterKey,
    String? expectedHeadline,
  }) async {
    await ConnectivityGuard.requireOnline();
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    if (UhpabPublishRepository.unpublishable.contains(student.status)) {
      throw CourseworkFailure(
        'Marks cannot be published for a student whose status is '
        '${student.status.label.toLowerCase()}.',
      );
    }
    final PublishOutcome? outcome;
    try {
      // Subjects marked practical only matter for a status change, which
      // this never makes.
      outcome = await _evaluate(student, semesterKey, const <String>{});
    } on FirebaseException {
      throw const CourseworkFailure(
        'Could not read the registration. Check your connection and '
        'permissions.',
      );
    }
    if (outcome == null) {
      throw const CourseworkFailure(
        'This student has no registration for the current semester.',
      );
    }
    if (outcome.toPublish.isEmpty && outcome.missed.isEmpty) {
      throw const CourseworkFailure(
        'Nothing to publish: every registered paper of this semester is '
        'already published or recorded.',
      );
    }
    final papers = outcome.toPublish.length;
    final missed = outcome.missed.length;
    final headline = '$papers ${papers == 1 ? 'paper' : 'papers'}'
        '${missed == 0 ? '' : ', $missed missed'}';
    await const VerificationGate().hold(
      PendingType.resultsPublish,
      target: '$semesterKey/${student.id}',
      summary: "Publish ${student.name}'s marks for $semesterKey: $headline",
      payload: () => {
        'semesterKey': semesterKey,
        'studentId': student.id,
        'headline': headline,
      },
    );
    if (expectedHeadline != null && expectedHeadline != headline) {
      throw const CourseworkFailure(
        "The student's marks changed after this request. Reject it and ask "
        'for the marks to be checked again.',
      );
    }
    try {
      await _commitStudentMarks(student, outcome, semesterKey, uid);
    } on FirebaseException {
      throw const CourseworkFailure(
        'Could not publish the marks. Nothing was changed; try again.',
      );
    }
  }
}
