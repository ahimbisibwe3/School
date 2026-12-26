import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/errors/app_failure.dart';
import '../models/pending_action.dart';
import '../services/verification_gate.dart';
import '../../core/utils/admission_number.dart';
import '../models/placement.dart';
import '../services/connectivity_guard.dart';

/// One document per placement, under the student's key, so the rules can
/// check each one's dates.
class PlacementRepository {
  static const _gate = VerificationGate();

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _doc(String admissionNumber) => _firestore
      .collection('student_placements')
      .doc(AdmissionNumber.bioKey(admissionNumber));

  /// For a placement not yet saved.
  String newId() => _firestore.collection('student_placements').doc().id;

  CollectionReference<Map<String, dynamic>> _items(String admissionNumber) =>
      _doc(admissionNumber).collection('items');

  Stream<List<Placement>> watch(String admissionNumber) =>
      _items(admissionNumber).snapshots().map(
            (snapshot) => Placement.sorted([
              for (final d in snapshot.docs) Placement.fromMap(d.id, d.data()),
            ]),
          );

  Future<void> save(String admissionNumber, Placement placement) async {
    // Checked here too, so a request approved later cannot slip through.
    final dates = Placement.dateError(placement.startDate, placement.endDate);
    if (dates != null) throw CourseworkFailure(dates);
    // The rules check the dates and the semester; only the app can see the
    // student's other placements, so the overlap is checked here (and again by
    // the Worker when many students are placed at once).
    final overlap = Placement.overlapProblem(placement, await _existing(admissionNumber));
    if (overlap != null) throw CourseworkFailure(overlap);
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
    await _write(admissionNumber, placement.id, placement.toMap());
  }

  Future<List<Placement>> _existing(String admissionNumber) async {
    try {
      final snapshot = await _items(admissionNumber).get();
      return [for (final d in snapshot.docs) Placement.fromMap(d.id, d.data())];
    } on FirebaseException {
      throw const CourseworkFailure(
        'Could not check the other placements. Check your connection.',
      );
    }
  }

  Future<void> delete(String admissionNumber, String id) async {
    await _gate.hold(
      PendingType.placementDelete,
      target: 'student_placements',
      summary: 'Remove a placement of $admissionNumber',
      payload: () => {'admissionNumber': admissionNumber, 'id': id},
    );
    await _write(admissionNumber, id, null);
  }

  /// Writes one placement, or removes it when [value] is null.
  Future<void> _write(
    String admissionNumber,
    String id,
    Map<String, Object>? value,
  ) async {
    await ConnectivityGuard.requireOnline();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    final item = _items(admissionNumber).doc(id);
    try {
      if (value == null) {
        await item.delete();
      } else {
        await item.set({
          'admissionNumber': admissionNumber,
          ...value,
          'updatedBy': uid,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } on FirebaseException {
      throw const CourseworkFailure(
        'Could not save. Check your connection and permissions.',
      );
    }
  }
}
