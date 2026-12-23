import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/errors/app_failure.dart';
import '../../core/utils/admission_number.dart';
import '../models/pending_action.dart';
import '../models/reentry.dart';
import '../models/student_record.dart';
import '../models/student_status.dart';
import '../services/connectivity_guard.dart';
import '../services/student_status_hold.dart';
import '../services/verification_gate.dart';
import 'student_bio_repository.dart';

part 'student_reentry_repository_students.dart';
part 'student_reentry_repository_leave.dart';
part 'student_reentry_repository_records_of.dart';
part 'student_reentry_repository_commit.dart';

/// Re-entering a held student (pushed back, or back from leave) under a new
/// record and admission number, and the movement history. Fees, coursework,
/// attendance, discipline and placements belong to the old number and so
/// start fresh; exam attempts follow the person
/// (`personId`) and carry over, and the bio data is copied to the new number
/// because the parents' fee check reads it by admission number. The Registrar's,
/// or an assistant's (it waits for approval while Auto-verify is off).
class StudentReentryRepository {
  static const _gate = VerificationGate();

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  StudentReentryRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  /// Creates the new record, copies the bio data to the new number, closes the
  /// old record (archived, pointing at the new number), writes the movement
  /// history, all together. Returns the new record's ID.
  Future<String> reenter({
    required StudentRecord from,
    required String newNumber,
    required String intake,
    required num setNumber,
    required int year,
    required int semester,
    required String reason,
  }) async {
    await ConnectivityGuard.requireOnline();
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    final kind = ReentryKind.forStatus(from.status);
    if (kind == null) {
      throw const UnknownFailure(
        'Only a pushed-back student or one on leave can be re-entered.',
      );
    }
    final number = AdmissionNumber.normalize(newNumber);
    if (number.length < 3) {
      throw const UnknownFailure('Type the new admission number.');
    }
    try {
      final taken = await _numberRef(number).get();
      if (taken.exists) {
        throw UnknownFailure('A student record already exists for $number.');
      }
      await _gate.hold(
        PendingType.studentReenter,
        target: 'students',
        summary: 'Re-enter ${from.name} (${from.admissionNumber}) as $number',
        payload: () => {
          'fromId': from.id,
          'newNumber': number,
          'intake': intake,
          'setNumber': setNumber,
          'year': year,
          'semester': semester,
          'reason': reason,
        },
      );
      final oldBio = (await _bio(from.admissionNumber).get()).data();
      final bio = StudentBioRepository.copyable(oldBio);
      final officialPhoto = oldBio?['officialPhoto'];
      final person = from.personKey;
      final record = StudentRecord(
        id: '',
        admissionNumber: number,
        name: from.name,
        programType: from.programType,
        year: year,
        semester: semester,
        status: StudentStatus.active,
        // The person's admission, not the day they were placed again.
        admittedAt: from.admittedAt,
        intake: intake,
        setNumber: setNumber,
        personId: person,
        reentryOf: from.id,
      );
      return await _commitReentry(
        from: from,
        record: record,
        bio: bio,
        officialPhoto: officialPhoto,
        kind: kind,
        reason: reason,
        uid: uid,
      );
    } on FirebaseException {
      throw const UnknownFailure(
        'Could not re-enter the student. Check your connection and that '
        'they are still waiting for re-entry.',
      );
    }
  }
}
