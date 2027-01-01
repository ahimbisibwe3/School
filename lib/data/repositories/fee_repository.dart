import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/student_entry.dart';
import '../models/student_fee.dart';
import '../models/carried_balance.dart';
import '../models/circular_requirement.dart';
import '../models/class_setup.dart';
import '../models/class_tuition_change.dart';
import '../models/fee_line.dart';
import '../../core/constants/academic_structure.dart';
import '../../core/errors/app_failure.dart';
import '../models/pending_action.dart';
import '../services/verification_gate.dart';
import '../../core/utils/admission_number.dart';
import '../services/connectivity_guard.dart';

part 'fee_numbers.dart';
part 'fee_watch.dart';
part 'fee_reads.dart';
part 'fee_internals.dart';
part 'fee_class_tuition.dart';
part 'fee_opening_balance.dart';
part 'fee_records_write.dart';
part 'fee_records_write_set_tuition.dart';
part 'fee_status_sync.dart';
part 'fee_class_tuition_save_class_setup.dart';
part 'fee_class_tuition_signer_name.dart';
part 'fee_class_tuition_save_class_tuition.dart';
part 'fee_class_tuition_commit_tuition.dart';
part 'fee_repository_set_tuition.dart';

/// Tuition records. Rules require `paid` to change with a payment.
class FeeRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  static const _gate = VerificationGate();

  FeeRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _fees =>
      _firestore.collection('student_fees');

  /// [fees] without the records of the admission numbers in [left].
  static List<StudentFee> withoutLeft(
    List<StudentFee> fees,
    Set<String> left,
  ) =>
      [
        for (final f in fees)
          if (!left.contains(f.admissionNumber)) f,
      ];

  /// Admission numbers of students archived without being moved to a new
  /// number: a terminated course.
  static Set<String> _leftNumbers(QuerySnapshot<Map<String, dynamic>> snap) => {
        for (final d in snap.docs)
          if (d.data()['movedTo'] == null &&
              (d.data()['admissionNumber'] as String? ?? '').isNotEmpty)
            d.data()['admissionNumber'] as String,
      };

  Stream<Set<String>> _watchLeftNumbers() => _firestore
      .collection('students')
      .where('status', isEqualTo: 'archived')
      .snapshots()
      .map(_leftNumbers);

  static String _reasonOrDefault(String reason, String fallback) {
    final trimmed = reason.trim();
    if (trimmed.isEmpty) return fallback;
    return trimmed.length > 200 ? trimmed.substring(0, 200) : trimmed;
  }

  CollectionReference<Map<String, dynamic>> get _numbers =>
      _firestore.collection('fee_numbers');

  String get _uid {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    return uid;
  }
}
