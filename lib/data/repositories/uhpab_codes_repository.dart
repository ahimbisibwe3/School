import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/constants/academic_structure.dart';
import '../services/connectivity_guard.dart';

/// What the Registrar's HTIN suggestion is built from: the school's UHPAB code
/// (the Directors' school profile) and each programme's code
/// (`settings/uhpab`), both typed by people, none fixed in the app.
class UhpabCodesRepository {
  final FirebaseFirestore _firestore;
  UhpabCodesRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> get _doc =>
      _firestore.collection('settings').doc('uhpab');

  /// The school's UHPAB code, e.g. `U151`; empty if not set yet.
  Future<String> schoolCode() async {
    final bio = (await _firestore.collection('school').doc('bio').get()).data();
    final uhpab = (bio?['codes'] as Map?)?['uhpab'];
    return uhpab is Map ? (uhpab['value'] as String? ?? '').trim() : '';
  }

  Future<Map<ProgramType, String>> programmeCodes() async {
    final raw = (await _doc.get()).data()?['programmeCodes'];
    return {
      if (raw is Map)
        for (final type in ProgramType.values)
          if ((raw[type.name] as String? ?? '').trim().isNotEmpty)
            type: (raw[type.name] as String).trim(),
    };
  }

  /// Saves one programme's code; the Registrar only.
  Future<void> saveProgrammeCode(ProgramType type, String code) async {
    await ConnectivityGuard.requireOnline();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final codes = await programmeCodes();
    final next = {...codes, type: code.trim().toUpperCase()};
    await _doc.set({
      'programmeCodes': {for (final e in next.entries) e.key.name: e.value},
      'updatedBy': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
