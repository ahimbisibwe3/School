part of 'student_repository.dart';

extension StudentAdmit on StudentRepository {
  /// The Registrar's, or an assistant's (it waits for approval while the
  /// Registrar's Auto-verify is off). [admissionNumber] stored as typed.
  Future<StudentRecord> createStudentRecord({
    required String admissionNumber,
    required String name,
    required ProgramType programType,
    required int year,
    required int semester,
    required String intake,
    num? setNumber,
  }) async {
    await ConnectivityGuard.requireOnline();
    final normalized = AdmissionNumber.normalize(admissionNumber);

    // No duplicate numbers.
    final existing = await findByAdmissionNumber(normalized);
    if (existing != null) {
      throw UnknownFailure(
        'A student record already exists for number $normalized.',
      );
    }

    await StudentRepository._gate.hold(
      PendingType.studentAdmit,
      target: 'students',
      summary: 'Register $name as $normalized (intake $intake)',
      payload: () => {
        'admissionNumber': normalized,
        'name': name,
        'programType': programType.name,
        'year': year,
        'semester': semester,
        'intake': intake,
        'setNumber': setNumber,
      },
    );

    final record = StudentRecord(
      id: '',
      admissionNumber: normalized,
      name: name,
      programType: programType,
      year: year,
      semester: semester,
      status: StudentStatus.active,
      admittedAt: DateTime.now(),
      intake: intake,
      setNumber: setNumber,
    );

    try {
      // A new person's ID is the ID of their first record. The record and the
      // reservation of its number are written together: if the number was
      // taken a moment ago, the whole batch is refused and nothing is saved.
      final docRef = _students.doc();
      final batch = _firestore.batch();
      batch.set(docRef, {...record.toFirestore(), 'personId': docRef.id});
      batch.set(numberRef(normalized), {
        'admissionNumber': normalized,
        'studentId': docRef.id,
      });
      await batch.commit();
      final snapshot = await docRef.get();
      return StudentRecord.fromFirestore(snapshot);
    } on FirebaseException {
      throw const UnknownFailure(
        'Could not admit the student. The number may be taken or the '
        'intake closed. Check it and your connection.',
      );
    }
  }
}
