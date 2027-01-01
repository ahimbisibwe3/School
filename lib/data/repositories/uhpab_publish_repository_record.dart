part of 'uhpab_publish_repository.dart';

extension UhpabPublishRepositoryRecord on UhpabPublishRepository {
  DocumentReference<Map<String, dynamic>> _record(String semesterKey) =>
      _firestore.collection('uhpab_publishes').doc(semesterKey);

  CollectionReference<Map<String, dynamic>> _sittings(String personId) =>
      _firestore
          .collection('uhpab_attempts')
          .doc(personId)
          .collection('sittings');

  DocumentReference<Map<String, dynamic>> _results(String admissionNumber) =>
      _firestore
          .collection('uhpab_results')
          .doc(AdmissionNumber.bioKey(admissionNumber));

  /// Whether the publish record for the semester exists.
  Future<bool> isRecorded(String semesterKey) async {
    try {
      return (await _record(semesterKey).get()).exists;
    } on FirebaseException {
      throw const CourseworkFailure(
        'Could not check earlier publishes. Check your connection and '
        'permissions.',
      );
    }
  }

  /// Null when the student has no registration for the semester.
  Future<PublishOutcome?> _evaluate(
    StudentRecord student,
    String semesterKey,
    Set<String> practicalIds,
  ) async {
    final registrationDoc = await _firestore
        .collection('uhpab_registration')
        .doc(AdmissionNumber.bioKey(student.admissionNumber))
        .collection('semesters')
        .doc(semesterKey)
        .get();
    final registration = UhpabRegistration.fromRecord(registrationDoc.data());
    if (registration == null) return null;
    final sittings = await _sittings(student.personKey).get();
    final results = await _results(student.admissionNumber).get();
    final ledger = AttemptsLedger.merge(
      stored: [for (final d in sittings.docs) UhpabAttempt.fromMap(d.data())],
      units: UhpabResults.fromRecord(results.data()).units,
    );
    return evaluatePublish(PublishStudent(
      id: student.id,
      personId: student.personKey,
      admissionNumber: student.admissionNumber,
      name: student.name,
      programType: student.programType,
      status: student.status,
      registration: registration,
      ledger: ledger,
      practicalIds: practicalIds,
    ));
  }
}
