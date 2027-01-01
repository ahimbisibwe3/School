import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/errors/app_failure.dart';
import '../models/staff_termination.dart';
import '../models/termination.dart';
import '../services/connectivity_guard.dart';
import 'principal_action_repository.dart';

part 'staff_termination_repository_propose.dart';
part 'staff_termination_repository_decide.dart';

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
}
