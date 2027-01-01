import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/student_record.dart';
import '../models/student_status.dart';
import '../models/suspension.dart';
import '../../core/constants/academic_structure.dart';
import '../../core/utils/admission_number.dart';
import '../../core/errors/app_failure.dart';
import '../models/pending_action.dart';
import '../services/connectivity_guard.dart';
import '../services/student_status_hold.dart';
import '../services/verification_gate.dart';

part 'student_repository_admit.dart';
part 'student_repository_updates.dart';
part 'student_repository_suspension.dart';
part 'student_repository_lists.dart';

/// Admission and lookup. Check the number with AdmissionNumber.basicError before [findByAdmissionNumber].
class StudentRepository {
  static const _gate = VerificationGate();

  final FirebaseFirestore _firestore;

  StudentRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _students =>
      _firestore.collection('students');

  /// One document per admission number: the public way in, and the reservation
  /// that keeps numbers unique (see the `admission_numbers` rules).
  CollectionReference<Map<String, dynamic>> get _numbers =>
      _firestore.collection('admission_numbers');

  /// The number's document in `admission_numbers`, for a normalized number.
  DocumentReference<Map<String, dynamic>> numberRef(String normalized) =>
      _numbers.doc(AdmissionNumber.bioKey(normalized));

  /// One record by its ID; null if there is none.
  Future<StudentRecord?> getById(String id) async {
    try {
      final snapshot = await _students.doc(id).get();
      return snapshot.exists ? StudentRecord.fromFirestore(snapshot) : null;
    } on FirebaseException {
      throw const UnknownFailure(
        'Could not load the student. Check your connection and permissions.',
      );
    }
  }

  /// Exact lookup; null if not found. Reads the number's document, then the
  /// student it points at, so it needs no permission to list students.
  Future<StudentRecord?> findByAdmissionNumber(String admissionNumber) async {
    final normalized = AdmissionNumber.normalize(admissionNumber);
    final entry = await numberRef(normalized).get();
    final studentId = entry.data()?['studentId'];
    if (studentId is! String || studentId.isEmpty) return null;

    final snapshot = await _students.doc(studentId).get();
    if (!snapshot.exists) return null;
    return StudentRecord.fromFirestore(snapshot);
  }

  /// A student's (or guardian's) own record, for opening the app. The rules
  /// refuse it for a student whose course was terminated, so a refusal here
  /// means the account is blocked.
  Future<StudentRecord?> findForSession(String admissionNumber) async {
    try {
      return await findByAdmissionNumber(admissionNumber);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw const StudentBlockedFailure();
      rethrow;
    }
  }

  /// The same, by record id (a guardian session).
  Future<StudentRecord?> getForSession(String id) async {
    try {
      final snapshot = await _students.doc(id).get();
      return snapshot.exists ? StudentRecord.fromFirestore(snapshot) : null;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw const StudentBlockedFailure();
      throw const UnknownFailure(
        'Could not load the student. Check your connection and permissions.',
      );
    }
  }

  /// The statuses that sit in a class: the ones `StudentStatus.isEnrolled`
  /// accepts. Archived, graduated and the other held students are left out.
  static const enrolledStatuses = ['active', 'pushedBack', 'retake'];
}
