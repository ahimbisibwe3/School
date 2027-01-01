import '../models/pending_action.dart';
import '../services/verification_gate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/subject.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/errors/app_failure.dart';
import '../../core/utils/admission_number.dart';
import '../models/lifecycle_log.dart';
import '../models/publish_rules.dart';
import '../models/student_record.dart';
import '../models/student_status.dart';
import '../models/uhpab.dart';
import '../models/uhpab_attempt.dart';
import '../models/uhpab_registration.dart';
import '../services/connectivity_guard.dart';

part 'uhpab_publish_repository_plan.dart';
part 'uhpab_publish_repository_publish.dart';
part 'uhpab_publish_repository_record.dart';
part 'uhpab_publish_repository_publish_student.dart';
part 'uhpab_publish_repository_publish_student_commit.dart';
part 'uhpab_publish_repository_publish_student_more.dart';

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

  /// Statuses whose marks can no longer be published.
  static const unpublishable = {
    StudentStatus.courseTerminated,
    StudentStatus.archived,
    StudentStatus.transferredOut,
  };

  /// Students read at once while the plan is built.
  static const int _readChunk = 25;

  /// Students written at once while publishing. Each student is still their
  /// own batch, so a stopped publish leaves every student whole or untouched.
  static const int _writeChunk = 10;
}
