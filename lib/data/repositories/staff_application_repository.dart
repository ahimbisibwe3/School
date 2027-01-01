import 'dart:async';
import '../models/pending_action.dart';
import '../services/approval_announcer.dart';
import '../services/verification_gate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/constants/staff_roles.dart';
import '../../core/errors/app_failure.dart';
import '../models/staff_application.dart';
import '../services/connectivity_guard.dart';

part 'staff_application_repository_approve.dart';
part 'staff_application_repository_decisions.dart';

/// Staff applications (`staff_applications/{uid}`). The rules decide who may
/// write; Principal level reads them all, an applicant reads their own.
class StaffApplicationRepository {
  final FirebaseFirestore? _injected;
  final FirebaseAuth? _injectedAuth;

  StaffApplicationRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _injected = firestore,
        _injectedAuth = auth;

  FirebaseAuth get _auth => _injectedAuth ?? FirebaseAuth.instance;

  FirebaseFirestore get _firestore => _injected ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _ref(String uid) =>
      _firestore.collection('staff_applications').doc(uid);

  Future<void> create(String uid, Map<String, dynamic> record) =>
      _ref(uid).set(record);

  /// Server copy first, so a person just approved is not shown a stale wait.
  Future<StaffApplication?> getById(String uid) async {
    final doc = await _ref(uid).get();
    return doc.exists ? StaffApplication.fromFirestore(doc) : null;
  }

  /// Own application, live. Null once it is gone (approved).
  Stream<StaffApplication?> watchById(String uid) {
    return _ref(uid)
        .snapshots()
        .where((doc) => doc.exists || !doc.metadata.isFromCache)
        .map((doc) => doc.exists ? StaffApplication.fromFirestore(doc) : null);
  }

  /// Records that the email is confirmed. The rules allow it only when
  /// Firebase's own sign-in token says so.
  Future<void> markVerified(String uid) async {
    await _ref(uid).update({'verified': true});
    unawaited(announceApproval('application', uid));
  }

  /// Waiting applications, oldest first. Principal level only (rules).
  Stream<List<StaffApplication>> watchWaiting() {
    return _firestore
        .collection('staff_applications')
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(StaffApplication.fromFirestore).toList();
      list.sort((a, b) => (a.createdAt ?? DateTime(2100))
          .compareTo(b.createdAt ?? DateTime(2100)));
      return list;
    });
  }

  AppFailure _mapError(Object e) {
    if (e is AppFailure) return e;
    if (e is FirebaseException && e.code == 'permission-denied') {
      return const UnauthorizedActionFailure(
        'You cannot do that. Only the Principal or Deputy Principal approves '
        'applications.',
      );
    }
    return const StaffManagementFailure(
      'Could not complete that action. Please try again.',
    );
  }
}
