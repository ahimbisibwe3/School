import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/errors/app_failure.dart';
import '../models/pending_action.dart';
import '../services/verification_gate.dart';
import '../../core/utils/admission_number.dart';
import '../models/discipline_case.dart';
import '../services/connectivity_guard.dart';

part 'discipline_repository_firestore.dart';

/// `discipline_cases`: private record. `student_discipline`: visible cases
/// only.
class DisciplineRepository {
  static const _gate = VerificationGate();

  /// Saves and shows or hides it; cases are never deleted.
  Future<void> save(DisciplineCase item) async {
    await ConnectivityGuard.requireOnline();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    await _gate.hold(
      PendingType.disciplineSave,
      target: 'discipline_cases/${item.id}',
      summary: 'Disciplinary case for ${item.admissionNumber}',
      payload: () => {
        'id': item.id,
        'admissionNumber': item.admissionNumber,
        ...item.toStudentMap(),
        'visible': item.visible,
      },
    );
    final stamp = {
      'updatedBy': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    final batch = _firestore.batch()
      ..set(_cases.doc(item.id), {
        'admissionNumber': item.admissionNumber,
        ...item.toStudentMap(),
        'visible': item.visible,
        ...stamp,
      })
      ..set(
        _visible(item.admissionNumber),
        {
          'admissionNumber': item.admissionNumber,
          'cases': {
            item.id: item.visible ? item.toStudentMap() : FieldValue.delete(),
          },
          ...stamp,
        },
        SetOptions(
          mergeFields: [
            'admissionNumber',
            FieldPath(['cases', item.id]),
            'updatedBy',
            'updatedAt',
          ],
        ),
      );
    try {
      await batch.commit();
    } on FirebaseException {
      throw const CourseworkFailure(
        'Could not save. Check your connection and permissions.',
      );
    }
  }
}
