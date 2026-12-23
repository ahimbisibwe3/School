import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/student_record.dart';
import '../models/student_status.dart';
import '../../core/constants/academic_structure.dart';
import '../../core/utils/admission_number.dart';
import '../../core/errors/app_failure.dart';
import '../models/pending_action.dart';
import '../services/connectivity_guard.dart';
import '../services/student_status_hold.dart';
import '../services/verification_gate.dart';

part 'student_repository_admit.dart';
part 'student_repository_updates.dart';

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

  /// Admission numbers that start with [prefix], for suggesting the next one.
  /// Staff only: listing students is not open to the public.
  Future<List<String>> numbersWithPrefix(String prefix) async {
    final head = AdmissionNumber.normalize(prefix);
    try {
      final query = await _students
          .where('admissionNumber', isGreaterThanOrEqualTo: head)
          .where('admissionNumber', isLessThan: '$head\uf8ff')
          .get();
      return [
        for (final doc in query.docs) doc.data()['admissionNumber'] as String,
      ];
    } on FirebaseException {
      throw const UnknownFailure(
        'Could not look up the existing numbers. Check your connection.',
      );
    }
  }

  /// The admission numbers already in one class (an intake and a track), so the
  /// next student follows them. Staff only.
  Future<List<String>> numbersInClass(String intake, ProgramType track) async {
    try {
      final query = await _students
          .where('intake', isEqualTo: intake)
          .where('programType', isEqualTo: track.name)
          .get();
      return [
        for (final doc in query.docs) doc.data()['admissionNumber'] as String,
      ];
    } on FirebaseException {
      throw const UnknownFailure(
        'Could not look up the class. Check your connection.',
      );
    }
  }

  /// Every student whose set is [set]. Staff only (listing is not public).
  Future<List<StudentRecord>> inSet(num set) async {
    try {
      final query = await _students.where('setNumber', isEqualTo: set).get();
      return [for (final doc in query.docs) StudentRecord.fromFirestore(doc)];
    } on FirebaseException {
      throw const UnknownFailure(
        'Could not look up the set. Check your connection.',
      );
    }
  }

  /// The statuses that sit in a class: the ones `StudentStatus.isEnrolled`
  /// accepts. Archived, graduated and the other held students are left out.
  static const enrolledStatuses = ['active', 'pushedBack', 'retake'];

  /// Only the students in a class, live. Class lists and attendance need no
  /// more, and the archive grows every year.
  Stream<List<StudentRecord>> watchEnrolled() {
    return _students.where('status', whereIn: enrolledStatuses).snapshots().map(
          (snap) => snap.docs.map(StudentRecord.fromFirestore).toList(),
        );
  }

  /// Every student except the archived ones, live. The archive grows every
  /// year, so a list that is not asked for it should not read it.
  Stream<List<StudentRecord>> watchExceptArchived() {
    return _students.where('status', isNotEqualTo: 'archived').snapshots().map(
          (snap) => snap.docs.map(StudentRecord.fromFirestore).toList(),
        );
  }

  Stream<List<StudentRecord>> watchAllStudents() {
    return _students.snapshots().map(
          (snap) => snap.docs.map(StudentRecord.fromFirestore).toList(),
        );
  }
}
