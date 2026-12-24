import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/errors/app_failure.dart';
import '../models/pending_action.dart';
import '../services/verification_gate.dart';
import '../../core/utils/admission_number.dart';
import '../models/placement.dart';
import '../services/connectivity_guard.dart';

/// One doc per student; opened by number, not listed.
class PlacementRepository {
  static const _gate = VerificationGate();

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _doc(String admissionNumber) => _firestore
      .collection('student_placements')
      .doc(AdmissionNumber.bioKey(admissionNumber));

  /// For a placement not yet saved.
  String newId() => _firestore.collection('student_placements').doc().id;

  Stream<List<Placement>> watch(String admissionNumber) =>
      _doc(admissionNumber).snapshots().map((snapshot) {
        final map = snapshot.data()?['placements'] as Map? ?? const {};
        return Placement.sorted([
          for (final e in map.entries)
            Placement.fromMap(e.key as String, e.value as Map),
        ]);
      });

  Future<void> save(String admissionNumber, Placement placement) async {
    // Checked here too, so a request approved later cannot slip through.
    final dates = Placement.dateError(placement.startDate, placement.endDate);
    if (dates != null) throw CourseworkFailure(dates);
    await _gate.hold(
      PendingType.placementSave,
      target: 'student_placements',
      summary: 'Placement at ${placement.hospital} for $admissionNumber',
      payload: () => {
        'admissionNumber': admissionNumber,
        'id': placement.id,
        'placement': placement.toMap(),
      },
    );
    await _set(admissionNumber, placement.id, placement.toMap());
  }

  Future<void> delete(String admissionNumber, String id) async {
    await _gate.hold(
      PendingType.placementDelete,
      target: 'student_placements',
      summary: 'Remove a placement of $admissionNumber',
      payload: () => {'admissionNumber': admissionNumber, 'id': id},
    );
    await _set(admissionNumber, id, FieldValue.delete());
  }

  /// Writes one placement and leaves the others alone.
  Future<void> _set(String admissionNumber, String id, Object value) async {
    await ConnectivityGuard.requireOnline();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    try {
      await _doc(admissionNumber).set(
        {
          'admissionNumber': admissionNumber,
          'placements': {id: value},
          'updatedBy': uid,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(
          mergeFields: [
            'admissionNumber',
            FieldPath(['placements', id]),
            'updatedBy',
            'updatedAt',
          ],
        ),
      );
    } on FirebaseException {
      throw const CourseworkFailure(
        'Could not save. Check your connection and permissions.',
      );
    }
  }
}
