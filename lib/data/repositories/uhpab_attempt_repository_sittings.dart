part of 'uhpab_attempt_repository.dart';

extension UhpabAttemptRepositorySittings on UhpabAttemptRepository {
  CollectionReference<Map<String, dynamic>> _sittings(String personId) =>
      _firestore
          .collection('uhpab_attempts')
          .doc(personId)
          .collection('sittings');

  CollectionReference<Map<String, dynamic>> _registrations(
    String admissionNumber,
  ) =>
      _firestore
          .collection('uhpab_registration')
          .doc(AdmissionNumber.bioKey(admissionNumber))
          .collection('semesters');

  DocumentReference<Map<String, dynamic>> _results(String admissionNumber) =>
      _firestore
          .collection('uhpab_results')
          .doc(AdmissionNumber.bioKey(admissionNumber));

  /// The stored entries only; [AttemptsLedger.merge] adds the old marks.
  Stream<List<UhpabAttempt>> watchStored(String personId) =>
      _sittings(personId).snapshots().map(
            (s) => [for (final d in s.docs) UhpabAttempt.fromMap(d.data())],
          );

  /// Every semester's registration, so a later semester never hides an
  /// earlier one.
  Stream<List<UhpabRegistration>> watchRegistrations(String admissionNumber) =>
      _registrations(admissionNumber).snapshots().map(
            (s) => [
              for (final d in s.docs)
                if (UhpabRegistration.fromRecord(d.data()) case final r?) r,
            ],
          );

  Future<void> _write(Future<void> Function(String uid) write) async {
    await ConnectivityGuard.requireOnline();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    try {
      await write(uid);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw const CourseworkFailure(
          'Not allowed. Assistants need Auto-verify on to type results or '
          'register papers, and only the Registrar publishes.',
        );
      }
      throw const CourseworkFailure(
        'Could not save. Check your connection and permissions.',
      );
    }
  }
}
