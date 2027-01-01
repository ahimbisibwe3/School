part of 'uhpab_publish_repository.dart';

extension UhpabPublishRepositoryPublish on UhpabPublishRepository {
  /// Publishes [plan], then writes the record that the Registrar confirmed the
  /// marks were verified. [onProgress] gets the students done so far.
  Future<void> publish({
    required String semesterKey,
    required PublishPlan plan,
    void Function(int done, int total)? onProgress,
  }) async {
    await ConnectivityGuard.requireOnline();
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    // The record of a semester can be written once only (rules), so a second
    // publish is stopped before it touches any student.
    if (await isRecorded(semesterKey)) {
      throw const CourseworkFailure(
        'This semester has already been published.',
      );
    }
    await const VerificationGate().hold(
      PendingType.resultsPublish,
      target: semesterKey,
      summary: 'Publish results of $semesterKey: ${plan.headline}',
      payload: () => {'semesterKey': semesterKey, 'headline': plan.headline},
    );
    final work = plan.work;
    try {
      var done = 0;
      for (var i = 0; i < work.length; i += UhpabPublishRepository._writeChunk) {
        await Future.wait([
          for (final outcome in work.skip(i).take(UhpabPublishRepository._writeChunk))
            _publishStudent(outcome, semesterKey, uid).then((_) {
              done++;
              onProgress?.call(done, work.length);
            }),
        ]);
      }
    } on FirebaseException {
      throw const CourseworkFailure(
        'Publishing stopped. Nothing is lost. Run Publish again to '
        'finish the remaining students.',
      );
    }
    try {
      await _record(semesterKey).set({
        'semesterKey': semesterKey,
        'verified': true,
        'headline': plan.headline,
        'students': work.length,
        'pushbacks': plan.withChange(PublishChange.pushback).length,
        'terminations': plan.withChange(PublishChange.termination).length,
        'completed': plan.withChange(PublishChange.completed).length,
        'retakeStudents': plan.withChange(PublishChange.retake).length,
        'retakePapers': plan.retakePapers,
        'missedPapers': plan.missedPapers,
        'publishedBy': uid,
        'publishedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException {
      throw const CourseworkFailure(
        'All students were published, but the record could not be '
        'saved. Open Publish again; if the semester shows as published, '
        'nothing more is needed.',
      );
    }
  }
}
