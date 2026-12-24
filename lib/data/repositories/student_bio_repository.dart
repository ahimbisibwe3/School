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

  static const _labels = {
    'dateOfBirth': 'Date of birth',
    'district': 'Home district',
    'village': 'Village',
    'primarySchool': 'Primary school',
    'secondarySchool': 'Secondary school',
  };

  /// The Bursar's edit: written at once, and the Registrar is told what
  /// changed (the same way contact details are shared).
  Future<void> _saveAsBursar(
    String key,
    Map<String, String> values,
    String uid,
  ) async {
    try {
      final before = await load(key);
      final changes = [
        for (final f in fields)
          if (before[f] != values[f]!.trim())
            '${_labels[f]}: ${before[f]!.isEmpty ? 'empty' : before[f]} -> '
                '${values[f]!.trim().isEmpty ? 'empty' : values[f]!.trim()}',
      ];
      if (changes.isEmpty) return;
      final summary = 'Bio data. ${changes.join('; ')}';
      final staff = (await _firestore.collection('staff').doc(uid).get()).data();
      final name = staff?['name'];
      final batch = _firestore.batch()
        ..set(
          _doc(key),
          {
            for (final f in fields) f: values[f]!.trim(),
            'updatedBy': uid,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        )
        ..set(_firestore.collection('office_alerts').doc(), {
          'fromOffice': Office.bursar.name,
          'toOffice': Office.registrar.name,
          'key': key,
          'summary':
              summary.length > 300 ? summary.substring(0, 300) : summary,
          'by': uid,
          'byName': name is String && name.isNotEmpty ? name : 'Staff',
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
    try {
      await _doc(key).set({
        for (final f in fields) f: values[f]!.trim(),
        if (photo != null) 'officialPhoto': Blob(photo),
        if (photo == null && removePhoto) 'officialPhoto': FieldValue.delete(),
        'updatedBy': uid,
        'updatedAt': FieldValue.serverTimestamp(),
        // Merged: without a photo change, the photo stays.
      }, SetOptions(merge: true));
    } on FirebaseException catch (e) {
      throw FeeFailure(
        e.code == 'permission-denied'
            ? 'Not saved. Check the date of birth, and that you may edit bio data.'
            : 'Could not save. Check your connection and permissions.',
      );
    }
  }
}
