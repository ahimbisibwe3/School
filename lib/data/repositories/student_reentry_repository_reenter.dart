part of 'student_reentry_repository.dart';

extension StudentReentryRepositoryReenter on StudentReentryRepository {
  /// Creates the new record, copies the bio data to the new number, closes the
  /// old record (archived, pointing at the new number), writes the movement
  /// history, all together. Returns the new record's ID.
  Future<String> reenter({
    required StudentRecord from,
    required String newNumber,
    required String intake,
    required num setNumber,
    required int year,
    required int semester,
    required String reason,
  }) async {
    await ConnectivityGuard.requireOnline();
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    final kind = ReentryKind.forStatus(from.status);
    if (kind == null) {
      throw const UnknownFailure(
        'Only a pushed-back student or one on leave can be re-entered.',
      );
    }
    final number = AdmissionNumber.normalize(newNumber);
    if (number.length < 3) {
      throw const UnknownFailure('Type the new admission number.');
    }
    try {
      final taken = await _numberRef(number).get();
      if (taken.exists) {
        throw UnknownFailure('A student record already exists for $number.');
      }
      await StudentReentryRepository._gate.hold(
        PendingType.studentReenter,
        target: 'students',
        summary: 'Re-enter ${from.name} (${from.admissionNumber}) as $number',
        payload: () => {
          'fromId': from.id,
          'newNumber': number,
          'intake': intake,
          'setNumber': setNumber,
          'year': year,
          'semester': semester,
          'reason': reason,
        },
      );
      final oldBio = (await _bio(from.admissionNumber).get()).data();
      final bio = StudentBioRepository.copyable(oldBio);
      final officialPhoto = oldBio?['officialPhoto'];
      final person = from.personKey;
      final record = StudentRecord(
        id: '',
        admissionNumber: number,
        name: from.name,
        programType: from.programType,
        year: year,
        semester: semester,
        status: StudentStatus.active,
        // The person's admission, not the day they were placed again.
        admittedAt: from.admittedAt,
        intake: intake,
        setNumber: setNumber,
        personId: person,
        reentryOf: from.id,
      );
      return await _commitReentry(
        from: from,
        record: record,
        bio: bio,
        officialPhoto: officialPhoto,
        kind: kind,
        reason: reason,
        uid: uid,
      );
    } on FirebaseException {
      throw const UnknownFailure(
        'Could not re-enter the student. Check your connection and that '
        'they are still waiting for re-entry.',
      );
    }
  }
}
