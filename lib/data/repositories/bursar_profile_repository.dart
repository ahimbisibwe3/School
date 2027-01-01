import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/student_contact.dart';
import '../models/student_record.dart';

/// The Bursar's own copy of what the Registrar holds about a student, so the
/// student opens offline. Text only: no photo, and never results, coursework,
/// discipline or placements. Best effort: a failed read or write is ignored,
/// since the Registrar's records stay the source.
class BursarProfileRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  BursarProfileRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  DocumentReference<Map<String, dynamic>> _doc(String key) =>
      _firestore.collection('bursar_student_profiles').doc(key);

  static const bioFields = [
    'dateOfBirth',
    'district',
    'village',
    'primarySchool',
    'secondarySchool',
  ];

  /// Null if no copy has been kept (or it cannot be read).
  Future<Map<String, dynamic>?> load(String key) async {
    try {
      return (await _doc(key).get()).data();
    } on FirebaseException {
      return null;
    }
  }

  /// Keeps [bio], [contact] and the admission details of [student] for [key].
  /// Not awaited by callers: offline, the write waits on the device.
  Future<void> save(
    String key, {
    required StudentRecord? student,
    required Map<String, String> bio,
    required StudentContact contact,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    try {
      await _doc(key).set({
        if (student?.setNumber != null) 'setNumber': student!.setNumber,
        if (student?.intake != null) 'intake': student!.intake,
        if (student != null) 'status': student.status.label,
        for (final f in bioFields) f: bio[f] ?? '',
        'phone': contact.phone,
        'email': contact.email,
        'guardianName': contact.guardianName,
        'guardianPhone': contact.guardianPhone,
        'updatedBy': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException {
      // An assistant waiting for approval cannot write this; that is fine.
    }
  }
}
