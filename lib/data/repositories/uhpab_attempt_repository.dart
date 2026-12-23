import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/errors/app_failure.dart';
import '../../core/utils/admission_number.dart';
import '../models/pending_action.dart';
import '../models/uhpab.dart';
import '../models/uhpab_attempt.dart';
import '../models/uhpab_registration.dart';
import '../services/verification_gate.dart';
import '../services/connectivity_guard.dart';

part 'uhpab_attempt_repository_sittings.dart';
part 'uhpab_attempt_repository_corrections.dart';

/// The attempts ledger and the per-paper registration. The Registrar writes. A
/// Registrar assistant writes while Auto-verify is on; with it off the change
/// is sent to the Registrar for approval ([VerificationGate]) and carried out
/// by this same method when approved. Publishing is not here: it is the
/// Registrar's alone. Read by staff only.
///
/// The ledger is kept under the person's ID, so a pushback or a return from
/// leave (a new admission number) keeps the attempts already used. A
/// registration belongs to one admission number and one semester.
class UhpabAttemptRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const _gate = VerificationGate();

  /// Replaces the registration of the semester named in [registration].
  Future<void> saveRegistration(
    String admissionNumber,
    UhpabRegistration registration,
  ) async {
    await _gate.hold(
      PendingType.uhpabRegistrationSave,
      target: 'uhpab_registration',
      summary: '${PendingType.uhpabRegistrationSave.label}: '
          '${registration.papers.length} paper(s) for $admissionNumber, '
          'semester ${registration.semesterKey}',
      payload: () => {
        'admissionNumber': admissionNumber,
        'registration': registration.toMap(),
      },
    );
    await _write((uid) => _registrations(admissionNumber)
            .doc(registration.semesterKey)
            .set({
          'admissionNumber': admissionNumber,
          ...registration.toMap(),
          'updatedBy': uid,
          'updatedAt': FieldValue.serverTimestamp(),
        }));
  }

  /// Adds [attempt] to the person's ledger. A paper that was sat also becomes
  /// the student's draft mark in `uhpab_results` (under the current student
  /// number), so what the student is shown, once published, is the latest
  /// sitting; it stays unpublished until the Registrar publishes it.
  ///
  /// An entry that already exists is never overwritten: an assistant's
  /// proposal can be approved after the same sitting was recorded.
  Future<void> recordSitting({
    required String personId,
    required String admissionNumber,
    required UhpabAttempt attempt,
  }) async {
    await _gate.hold(
      PendingType.uhpabSittingSave,
      target: 'uhpab_attempts',
      summary: '${PendingType.uhpabSittingSave.label}: '
          '${attempt.subjectName} for $admissionNumber (${attempt.summary})',
      payload: () => {
        'personId': personId,
        'admissionNumber': admissionNumber,
        'attempt': attempt.toMap(),
      },
    );
    await _write((uid) {
      final ref = _sittings(personId).doc(attempt.id);
      final draft = _draftMark(admissionNumber, attempt, uid);
      return _firestore.runTransaction((transaction) async {
        if ((await transaction.get(ref)).exists) {
          throw const CourseworkFailure(
            'This sitting is already recorded. Correct the mark in the '
            'history if it is wrong.',
          );
        }
        transaction.set(ref, {
          'personId': personId,
          'admissionNumber': admissionNumber,
          ...attempt.toMap(),
          'updatedBy': uid,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        if (draft != null) {
          transaction.set(draft.ref, draft.data, draft.options);
        }
      });
    });
  }
}
