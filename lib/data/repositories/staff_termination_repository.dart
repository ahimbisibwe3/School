import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/errors/app_failure.dart';
import '../models/staff_termination.dart';
import '../models/termination.dart';
import '../services/connectivity_guard.dart';
import 'principal_action_repository.dart';

/// Terminating the Registrar, the Bursar or a Director: only all the Directors
/// together. The Leading Director proposes and completes it. The rules
/// re-check every write.
class StaffTerminationRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  StaffTerminationRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _staff =>
      _firestore.collection('staff');

  CollectionReference<Map<String, dynamic>> get _proposals =>
      _firestore.collection('staff_terminations');

  DocumentReference<Map<String, dynamic>> get _roster =>
      _firestore.collection('director_roster').doc('current');

  String get _uid {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    return uid;
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    await ConnectivityGuard.requireOnline();
    try {
      return await action();
    } on AppFailure {
      rethrow;
    } on FirebaseException catch (e) {
      throw StaffManagementFailure(
        e.code == 'permission-denied'
            ? 'You are not allowed to do that.'
            : 'Could not reach the school server. Please try again.',
      );
    }
  }

  Stream<List<StaffTermination>> watchOpen() => _proposals
      .where('state', isEqualTo: 'open')
      .snapshots()
      .map((s) => [
            for (final d in s.docs) StaffTermination.fromMap(d.id, d.data()),
          ]);

  /// Leading Director only. [role] is 'registrar', 'bursar' or 'director'.
  Future<String> propose({
    required String staffUid,
    required String role,
    required Termination termination,
  }) =>
      _guard(() async {
        final me = _uid;
        // Every Director must be on the roster so approvals count them.
        await PrincipalActionRepository(firestore: _firestore, auth: _auth)
            .syncRoster();
        final open = await _proposals
            .where('state', isEqualTo: 'open')
            .where('staffUid', isEqualTo: staffUid)
            .get();
        if (open.docs.isNotEmpty) {
          throw const StaffManagementFailure(
            'A termination of this person is already waiting for approval.',
          );
        }
        final ref = await _proposals.add({
          'staffUid': staffUid,
          'role': role,
          'reason': termination.reason.name,
          'note': termination.note,
          'approvals': [me],
          'state': 'open',
          'createdBy': me,
          'createdAt': FieldValue.serverTimestamp(),
        });
        return ref.id;
      });

  Future<void> approve(String proposalId) => _guard(() => _proposals
      .doc(proposalId)
      .update({
        'approvals': FieldValue.arrayUnion([_uid]),
      }));

  Future<void> cancel(String proposalId) =>
      _guard(() => _proposals.doc(proposalId).update({
            'state': 'cancelled',
            'closedAt': FieldValue.serverTimestamp(),
          }));

  /// Terminates the person and closes the proposal in one batch. A Director
  /// also leaves the roster.
  Future<void> execute(StaffTermination proposal) => _guard(() async {
        final me = _uid;
        await PrincipalActionRepository(firestore: _firestore, auth: _auth)
            .syncRoster();
        final batch = _firestore.batch()
          ..update(_staff.doc(proposal.staffUid), {
            'status': 'terminated',
            'terminatedAt': FieldValue.serverTimestamp(),
            'terminatedBy': me,
            'terminationReason': proposal.reason.name,
            if (proposal.note.isNotEmpty) 'terminationNote': proposal.note,
            'terminationProposal': proposal.id,
            'updatedAt': FieldValue.serverTimestamp(),
            'updatedBy': me,
          })
          ..update(_proposals.doc(proposal.id), {
            'state': 'executed',
            'closedAt': FieldValue.serverTimestamp(),
          });
        if (proposal.isDirector) {
          batch.update(_roster, {
            'uids': FieldValue.arrayRemove([proposal.staffUid]),
          });
        }
        await batch.commit();
      });
}
