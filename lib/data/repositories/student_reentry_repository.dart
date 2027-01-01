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
part 'student_reentry_repository_reenter.dart';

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
}
