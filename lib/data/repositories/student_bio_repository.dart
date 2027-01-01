import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/errors/app_failure.dart';
import '../models/office_alert.dart';
import '../models/pending_action.dart';
import '../services/connectivity_guard.dart';
import '../services/verification_gate.dart';

part 'student_bio_repository_doc.dart';
part 'student_bio_repository_write.dart';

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

  /// What a re-entry copies to the new admission number: the saved text fields,
  /// or null if there is no usable bio record (the rules need a date of
  /// birth in the form 2001-03-27 on every saved record).
  static Map<String, String>? copyable(Map<String, dynamic>? data) =>
      _bioCopyable(data);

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

  /// The most the rules accept for the official photo.
  static const maxPhotoBytes = 204800;

  /// Saves the bio data, and with it the official photo when one is given
  /// ([photo]) or taken off ([removePhoto]), in one write, so a first save
  /// needs no earlier step. The Bursar's save never touches the photo.
  Future<void> save(
    String key,
    Map<String, String> values, {
    Office office = Office.registrar,
    Uint8List? photo,
    bool removePhoto = false,
  }) async {
    await ConnectivityGuard.requireOnline();
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    if (office == Office.bursar) return _saveAsBursar(key, values, uid);
    if (photo != null && photo.length > maxPhotoBytes) {
      throw const FeeFailure(
        'That photo is too large. Choose one under 200 KB.',
      );
    }
    final withPhoto = photo != null || removePhoto;
    // The Registrar's, or an assistant's (it waits for approval while the
    // Registrar's Auto-verify is off, photo included).
    await _gate.hold(
      PendingType.studentBio,
      target: 'student_bio/$key',
      summary: withPhoto ? 'Edit bio data and photo ($key)' : 'Edit bio data ($key)',
      payload: () => {
        'key': key,
        'values': {for (final f in fields) f: values[f]!.trim()},
        if (photo != null) 'photo': base64Encode(photo),
        if (removePhoto) 'removePhoto': true,
      },
    );
    await _writeBio(key, values, uid, photo, removePhoto);
  }
}
