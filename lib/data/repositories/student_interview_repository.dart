import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/errors/app_failure.dart';
import '../models/student_interview.dart';
import '../services/connectivity_guard.dart';

/// The interview result of a student the Registrar registered first. The
/// Registrar and the Registrar's assistants record it directly.
class StudentInterviewRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  StudentInterviewRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _interviews =>
      _firestore.collection('student_interviews');

  /// Null if no result has been recorded.
  Future<StudentInterview?> load(String key) async {
    try {
      return StudentInterview.fromMap((await _interviews.doc(key).get()).data());
    } on FirebaseException {
      throw const UnknownFailure(
        'Could not load the interview result. Check your connection and try again.',
      );
    }
  }

  /// Records a pass with [score] (0 to 100, one decimal at most).
  Future<void> savePassed(String key, num score, {String date = ''}) async {
    await ConnectivityGuard.requireOnline();
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    if (!StudentInterview.validScore(score)) {
      throw const UnknownFailure('The score must be from 0 to 100, with one decimal at most.');
    }
    try {
      await _interviews.doc(key).set({
        'result': 'passed',
        'score': score,
        if (date.isNotEmpty) 'date': date,
        'updatedBy': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException {
      throw const UnknownFailure(
        'Could not save the interview result. Check your connection and try again.',
      );
    }
  }
}
