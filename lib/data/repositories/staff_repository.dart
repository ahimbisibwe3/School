import '../models/pending_action.dart';
import '../services/verification_gate.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import '../../core/constants/staff_roles.dart';
import '../../core/constants/user_role.dart';
import '../../core/errors/app_failure.dart';
import '../../core/utils/phone_number.dart';
import '../models/staff_account.dart';
import '../models/staff_application.dart';
import '../services/connectivity_guard.dart';
import '../services/suspension_rank.dart';
import '../services/notification_api.dart';
import '../services/auth_links.dart';
import 'principal_action_repository.dart';

part 'staff_creation.dart';
part 'staff_creation_secondary_app.dart';
part 'staff_creation_steps.dart';
part 'staff_repository_details.dart';
part 'staff_repository_edits.dart';
part 'staff_repository_management.dart';
part 'staff_repository_lists.dart';

/// Staff records; rules are the boundary. A second Firebase app creates logins
/// so the Principal stays signed in. Termination: AccountExitRepository.
class StaffRepository {
  static const _secondaryAppName = 'staff-creator';

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  StaffRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _staff =>
      _firestore.collection('staff');

  /// The signed-in user's own staff record, or null if they are not staff.
  /// [cacheFirst]: a restored session reads the saved copy, so it opens
  /// offline; the live watch then corrects it.
  Future<StaffAccount?> getStaffById(String uid,
      {bool cacheFirst = false}) async {
    final doc = await _read(_staff.doc(uid), cacheFirst);
    if (!doc.exists) return null;
    return StaffAccount.fromFirestore(doc);
  }

  /// Own record, live, so role changes apply.
  Stream<StaffAccount?> watchStaffById(String uid) {
    return _staff.doc(uid).snapshots().map(
          (doc) => doc.exists ? StaffAccount.fromFirestore(doc) : null,
        );
  }

  AppFailure _mapWriteError(Object e) {
    if (e is FirebaseException && e.code == 'permission-denied') {
      return const UnauthorizedActionFailure(
        'Only the Principal or Deputy Principal can do that.',
      );
    }
    if (e is AppFailure) return e;
    return const StaffManagementFailure(
      'Could not complete that action. Please try again.',
    );
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> _read(
    DocumentReference<Map<String, dynamic>> ref,
    bool cacheFirst,
  ) async {
    if (cacheFirst) {
      try {
        final cached = await ref.get(const GetOptions(source: Source.cache));
        if (cached.exists) return cached;
      } on FirebaseException {
        // Nothing saved: ask the server.
      }
    }
    return ref.get();
  }
}
