import '../models/pending_action.dart';
import '../services/verification_gate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/constants/staff_roles.dart';
import '../models/staff_account.dart';
import '../models/tutor_account.dart';
import '../models/trash_item.dart';
import '../models/tutor_assignment.dart';
import '../models/subject.dart';
import 'account_exit_repository.dart';
import 'trash_repository.dart';
import '../services/connectivity_guard.dart';
import '../services/suspension_rank.dart';

part 'tutor_repository_assignments.dart';
part 'tutor_repository_assignments_watch_for_subject.dart';
part 'tutor_repository_status.dart';

/// Tutor accounts and assignments. Tutors cannot self-assign (rules enforce).
class TutorRepository {
  final FirebaseFirestore _firestore;

  TutorRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _assignments =>
      _firestore.collection('tutor_assignments');

  CollectionReference<Map<String, dynamic>> get _staff =>
      _firestore.collection('staff');

  /// A tutor is a staff member holding the Tutor role. [cacheFirst]: a
  /// restored session reads the saved copy, so it opens offline. Null when
  /// there is no such record or the person does not hold the Tutor role.
  Future<TutorAccount?> getTutorById(String tutorId,
      {bool cacheFirst = false}) async {
    final ref = _staff.doc(tutorId);
    DocumentSnapshot<Map<String, dynamic>>? doc;
    if (cacheFirst) {
      try {
        final cached = await ref.get(const GetOptions(source: Source.cache));
        if (cached.exists) doc = cached;
      } on FirebaseException {
        // Nothing saved: ask the server.
      }
    }
    doc ??= await ref.get();
    if (!doc.exists) return null;
    final staff = StaffAccount.fromFirestore(doc);
    return staff.hasRole(StaffRole.tutor) ? TutorAccount.fromStaff(staff) : null;
  }

  /// Every tutor: the staff who hold the Tutor role. The rules prove this
  /// query from `array-contains`, so it works for the Registrar side, the
  /// Principal and the Directors.
  Stream<List<TutorAccount>> watchAllTutors() {
    return _staff.where('roles', arrayContains: StaffRole.tutor.id).snapshots().map(
          (snap) => [
            for (final d in snap.docs)
              if (StaffAccount.fromFirestore(d).hasRole(StaffRole.tutor))
                TutorAccount.fromStaff(StaffAccount.fromFirestore(d)),
          ],
        );
  }
}
