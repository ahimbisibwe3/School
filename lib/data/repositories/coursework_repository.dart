import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/errors/app_failure.dart';
import '../models/pending_action.dart';
import '../services/verification_gate.dart';
import '../../core/utils/admission_number.dart';
import '../models/coursework.dart';
import '../services/connectivity_guard.dart';

part 'coursework_repository_firestore.dart';
part 'coursework_repository_set_result.dart';

/// `coursework`: private working record. `student_results`: published only,
/// readable by number, not listable.
class CourseworkRepository {
  static const _gate = VerificationGate();

  final FirebaseFirestore? _injectedFirestore;
  final FirebaseAuth? _injectedAuth;

  CourseworkRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _injectedFirestore = firestore,
        _injectedAuth = auth;

  /// Students handled per batch: two writes each, under Firestore's 500.
  static const _batchSize = 200;

  Future<List<CourseworkEntry>> forStudent(String admissionNumber) async =>
      _sorted(await _fetch('admissionNumber', admissionNumber));

  /// What the student sees, newest class first.
  Stream<List<CourseworkEntry>> watchPublished(String admissionNumber) =>
      _results(admissionNumber).snapshots().map((snapshot) {
        final subjects = snapshot.data()?['subjects'] as Map? ?? const {};
        return _sorted([
          for (final entry in subjects.entries)
            CourseworkEntry.fromMap({
              ...Map<String, dynamic>.from(entry.value as Map),
              'admissionNumber': admissionNumber,
              'subjectId': entry.key as String,
              'published': true,
            }),
        ]);
      });

  static List<CourseworkEntry> _sorted(List<CourseworkEntry> entries) =>
      entries
        ..sort((a, b) {
          if (a.year != b.year) return b.year - a.year;
          if (a.semester != b.semester) return b.semester - a.semester;
          return a.subjectName.compareTo(b.subjectName);
        });

  Future<void> _write(
    PendingType type,
    List<CourseworkEntry> entries,
    void Function(WriteBatch, CourseworkEntry, String uid) add, {
    bool requireOnline = true,
  }) async {
    // Drafts may wait on the phone; publishing and recalling may not.
    if (requireOnline) await ConnectivityGuard.requireOnline();
    final uid = (_injectedAuth ?? FirebaseAuth.instance).currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    await _gate.hold(
      type,
      target: 'coursework',
      summary: '${type.label}: ${entries.length} result(s)',
      payload: () => {
        'entries': [for (final e in entries) e.toMap()],
      },
    );
    try {
      for (var i = 0; i < entries.length; i += _batchSize) {
        final batch = _firestore.batch();
        for (final entry in entries.skip(i).take(_batchSize)) {
          add(batch, entry, uid);
        }
        await batch.commit();
      }
    } on FirebaseException {
      throw const CourseworkFailure(
        'Could not save. Check your connection and permissions.',
      );
    }
  }
}
