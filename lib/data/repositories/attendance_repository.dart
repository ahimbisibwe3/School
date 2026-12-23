import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/errors/app_failure.dart';
import '../models/pending_action.dart';
import '../services/verification_gate.dart';
import '../../core/utils/admission_number.dart';
import '../models/attendance.dart';

part 'attendance_repository_firestore.dart';

/// One doc per student; own by number, search staff only.
class AttendanceRepository {
  static const _gate = VerificationGate();

  /// Saves one course unit for several students. A null value removes it.
  Future<void> save(String subjectId, Map<String, Attendance?> byNumber) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    final entries = byNumber.entries.toList();
    await _gate.hold(
      PendingType.attendanceSave,
      target: 'student_attendance',
      summary: 'Attendance for ${entries.length} student(s)',
      payload: () => {
        'subjectId': subjectId,
        'students': [
          for (final e in entries)
            {'admissionNumber': e.key, 'attendance': e.value?.toMap()},
        ],
      },
    );
    try {
      // Under Firestore's limit of 500 writes in a batch.
      for (var i = 0; i < entries.length; i += 400) {
        final batch = _firestore.batch();
        for (final entry in entries.skip(i).take(400)) {
          batch.set(
            _records.doc(AdmissionNumber.bioKey(entry.key)),
            {
              'admissionNumber': entry.key,
              'units': {
                subjectId: entry.value?.toMap() ?? FieldValue.delete(),
              },
              'updatedBy': uid,
              'updatedAt': FieldValue.serverTimestamp(),
            },
            SetOptions(
              mergeFields: [
                'admissionNumber',
                FieldPath(['units', subjectId]),
                'updatedBy',
                'updatedAt',
              ],
            ),
          );
        }
        await batch.commit();
      }
    } on FirebaseException {
      throw const CourseworkFailure(
        'Could not save. Check your connection and permissions.',
      );
    }
  }
}
