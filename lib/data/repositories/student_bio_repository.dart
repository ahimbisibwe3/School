import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/errors/app_failure.dart';
import '../models/pending_action.dart';
import '../services/connectivity_guard.dart';
import '../services/verification_gate.dart';

part 'student_bio_repository_doc.dart';

/// Private bio data; the parents' fee check uses it.
class StudentBioRepository {
  static const _gate = VerificationGate();

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  StudentBioRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  static const fields = [
    'dateOfBirth',
    'district',
    'village',
    'primarySchool',
    'secondarySchool',
  ];

  /// What a re-entry copies to the new student number: the saved text fields,
  /// or null if there is no usable bio record (the rules need a date of
  /// birth in the form 2001-03-27 on every saved record).
  static Map<String, String>? copyable(Map<String, dynamic>? data) {
    if (data == null) return null;
    final dateOfBirth = data['dateOfBirth'];
    if (dateOfBirth is! String ||
        !RegExp(r'^[0-9]{4}-[0-9]{2}-[0-9]{2}$').hasMatch(dateOfBirth)) {
      return null;
    }
    return {
      for (final f in fields)
        if (data[f] is String) f: data[f] as String,
    };
  }

  /// Blank values if nothing has been recorded.
  Future<Map<String, String>> load(String key) async {
    try {
      final data = (await _doc(key).get()).data() ?? {};
      return {for (final f in fields) f: data[f] as String? ?? ''};
    } on FirebaseException {
      throw const FeeFailure(
        'Could not load the bio data. Check your connection and try again.',
      );
    }
  }

  Future<void> save(String key, Map<String, String> values) async {
    await ConnectivityGuard.requireOnline();
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    // The Registrar's, or an assistant's (it waits for approval while the
    // Registrar's Auto-verify is off).
    await _gate.hold(
      PendingType.studentBio,
      target: 'student_bio/$key',
      summary: 'Edit bio data ($key)',
      payload: () => {
        'key': key,
        'values': {for (final f in fields) f: values[f]!.trim()},
      },
    );
    try {
      await _doc(key).set({
        for (final f in fields) f: values[f]!.trim(),
        'updatedBy': uid,
        'updatedAt': FieldValue.serverTimestamp(),
        // Merged: the official photo stays.
      }, SetOptions(merge: true));
    } on FirebaseException {
      throw const FeeFailure(
        'Could not save. Check your connection and permissions.',
      );
    }
  }
}
