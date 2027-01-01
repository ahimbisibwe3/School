import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/coursework_settings.dart';
import '../services/connectivity_guard.dart';

/// The pass mark, the grade bands and the coursework parts, kept in
/// `settings/coursework`. The Registrar edits; tutors and records staff read.
class CourseworkSettingsRepository {
  final FirebaseFirestore _firestore;
  CourseworkSettingsRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> get _doc =>
      _firestore.collection('settings').doc('coursework');

  /// The saved settings, or the defaults until the Registrar saves some.
  Future<CourseworkSettings> load() async =>
      CourseworkSettings.fromMap((await _doc.get()).data());

  Stream<CourseworkSettings> watch() =>
      _doc.snapshots().map((s) => CourseworkSettings.fromMap(s.data()));

  Future<void> save(CourseworkSettings settings) async {
    final error = settings.validate();
    if (error != null) throw StateError(error);
    await ConnectivityGuard.requireOnline();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    await _doc.set({
      ...settings.toMap(),
      'updatedBy': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
