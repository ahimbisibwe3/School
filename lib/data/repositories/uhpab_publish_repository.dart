import '../models/pending_action.dart';
import '../services/verification_gate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/subject.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/errors/app_failure.dart';
import '../../core/utils/admission_number.dart';
import '../models/publish_rules.dart';
import '../models/student_record.dart';
import '../models/uhpab.dart';
import '../models/uhpab_attempt.dart';
import '../models/uhpab_registration.dart';
import '../services/connectivity_guard.dart';

part 'uhpab_publish_repository_record.dart';
part 'uhpab_publish_repository_publish_student.dart';

/// Publishing a semester's UHPAB results. The Registrar's, or an assistant's with his verification. It
/// reads every student's registration for the semester, works out what the
/// rules do ([evaluatePublish]) and writes it a few students at a time, each
/// student in a batch of their own, so a student is either fully done or
/// untouched and a stopped publish can be run again: finished students then
/// have nothing left to do.
class UhpabPublishRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  UhpabPublishRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  /// Students read at once while the plan is built.
  static const int _readChunk = 25;

  /// Students written at once while publishing. Each student is still their
  /// own batch, so a stopped publish leaves every student whole or untouched.
  static const int _writeChunk = 10;

  /// What publishing the semester named by [semesterKey] would do, from what
  /// is stored now. Nothing is written.
  Future<PublishPlan> buildPlan(String semesterKey) async {
    try {
      final snap = await _firestore.collection('students').get();
      final students = [for (final d in snap.docs) StudentRecord.fromFirestore(d)];
      // Subjects marked practical, found once for every student.
      final subjects = await _firestore.collection('subjects').get();
      final practical = {
        for (final d in subjects.docs)
          if (Subject.fromFirestore(d).practical) d.id,
      };
      final outcomes = <PublishOutcome>[];
      for (var i = 0; i < students.length; i += _readChunk) {
        final chunk = students.skip(i).take(_readChunk);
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
      for (var i = 0; i < work.length; i += _writeChunk) {
        await Future.wait([
          for (final outcome in work.skip(i).take(_writeChunk))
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
