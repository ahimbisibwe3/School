import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/errors/app_failure.dart';
import '../models/office_alert.dart';
import '../models/pending_action.dart';
import '../models/student_contact.dart';
import '../services/connectivity_guard.dart';
import '../services/verification_gate.dart';

part 'student_contact_repository_save.dart';
part 'student_contact_repository_alerts.dart';

/// Contact details shared by the Registrar and the Bursar. Either office may
/// change them (an assistant's change waits for the senior while Auto-verify
/// is off); the other office gets an alert saying what changed.
class StudentContactRepository {
  static const _gate = VerificationGate();

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  StudentContactRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _contacts =>
      _firestore.collection('student_contacts');

  CollectionReference<Map<String, dynamic>> get _alerts =>
      _firestore.collection('office_alerts');

  /// Every saved contact, by key (admission number or payment code). Used by
  /// the shared student search.
  Stream<Map<String, StudentContact>> watchAll() => _contacts.snapshots().map(
        (snap) => {
          for (final doc in snap.docs) doc.id: StudentContact.fromMap(doc.data()),
        },
      );

  Stream<StudentContact> watch(String key) => _contacts
      .doc(key)
      .snapshots()
      .map((doc) => StudentContact.fromMap(doc.data()));

  /// Blank values if nothing has been recorded.
  Future<StudentContact> load(String key) async {
    try {
      return StudentContact.fromMap((await _contacts.doc(key).get()).data());
    } on FirebaseException {
      throw const FeeFailure(
        'Could not load the contact details. Check your connection and try again.',
      );
    }
  }
}
