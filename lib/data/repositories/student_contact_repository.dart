import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/errors/app_failure.dart';
import '../models/office_alert.dart';
import '../models/pending_action.dart';
import '../models/student_contact.dart';
import '../services/connectivity_guard.dart';
import '../services/verification_gate.dart';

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

  /// Saves [next] for [key] as [office] and tells the other office what
  /// changed. Does nothing if nothing changed.
  Future<void> save(
    String key,
    StudentContact next, {
    required Office office,
  }) async {
    await ConnectivityGuard.requireOnline();
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    final values = next.trimmed();
    await _gate.hold(
      office == Office.bursar
          ? PendingType.studentContactBursar
          : PendingType.studentContactRegistrar,
      target: 'student_contacts/$key',
      summary: 'Edit contact details ($key)',
      payload: () => {
        'key': key,
        'office': office.name,
        'values': values.toMap(),
      },
    );
    try {
      final before = await load(key);
      final changes = values.changesFrom(before);
      if (changes.isEmpty) return;
      final summary = changes.join('; ');
      final name = await _myName(uid);
      final batch = _firestore.batch()
        ..set(_contacts.doc(key), {
          ...values.toMap(),
          'updatedBy': uid,
          'updatedAt': FieldValue.serverTimestamp(),
        })
        ..set(_alerts.doc(), {
          'fromOffice': office.name,
          'toOffice': office.other.name,
          'key': key,
          'summary': summary.length > 300 ? summary.substring(0, 300) : summary,
          'by': uid,
          'byName': name,
          'at': FieldValue.serverTimestamp(),
          'seen': false,
        });
      await batch.commit();
    } on FirebaseException {
      throw const FeeFailure(
        'Could not save. Check your connection and permissions.',
      );
    }
  }

  Future<String> _myName(String uid) async {
    try {
      final data = (await _firestore.collection('staff').doc(uid).get()).data();
      final name = data?['name'];
      return name is String && name.isNotEmpty ? name : 'Staff';
    } on FirebaseException {
      return 'Staff';
    }
  }

  /// Newest first; what the other office changed for this office to see.
  Stream<List<OfficeAlert>> watchAlertsFor(Office office) => _alerts
      .where('toOffice', isEqualTo: office.name)
      .snapshots()
      .map(
        (snap) => snap.docs.map(OfficeAlert.fromFirestore).toList()
          ..sort((a, b) => b.at.compareTo(a.at)),
      );

  /// How many alerts for [office] have not been opened.
  Stream<int> unreadFor(Office office) => watchAlertsFor(office)
      .map((alerts) => alerts.where((a) => !a.seen).length);

  Future<void> markSeen(String alertId) async {
    await ConnectivityGuard.requireOnline();
    try {
      await _alerts.doc(alertId).update({'seen': true});
    } on FirebaseException {
      throw const FeeFailure('Could not mark it seen. Try again.');
    }
  }
}
