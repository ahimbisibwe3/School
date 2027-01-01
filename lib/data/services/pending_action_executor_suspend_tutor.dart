part of 'pending_action_executor.dart';

extension PendingActionExecutorSuspendTutor on PendingActionExecutor {
  /// Suspends or reactivates as the Registrar; a suspended tutor is signed out.
  Future<void> _suspendTutor(String tutorId, String statusName) async {
    final status = AccountStatus.values.byName(statusName);
    await TutorRepository().updateTutorStatus(tutorId: tutorId, status: status);
    if (status != AccountStatus.active) {
      unawaited(AccessCleanup.cancel(tutorId));
    }
  }

  /// Runs [action] on the intake as it is now, so a change approved later
  /// meets the intake's current state (a verified intake cannot be reopened).
  Future<void> _withIntake(
    String id,
    Future<void> Function(IntakeRepository repository, Intake intake) action,
  ) async {
    final repository = IntakeRepository();
    final intake = await repository.get(id);
    if (intake == null) {
      throw const UnknownFailure('This intake no longer exists.');
    }
    await action(repository, intake);
  }

  /// Re-enters the student as they are now: if they were already re-entered or
  /// are no longer held, the repository refuses.
  Future<void> _reenter(Map<String, dynamic> p) async {
    final from = await StudentRepository().getById(p['fromId'] as String);
    if (from == null) {
      throw const UnknownFailure('This student record no longer exists.');
    }
    await StudentReentryRepository().reenter(
      from: from,
      newNumber: p['newNumber'] as String,
      intake: p['intake'] as String,
      setNumber: p['setNumber'] as num,
      year: (p['year'] as num).toInt(),
      semester: (p['semester'] as num).toInt(),
      reason: p['reason'] as String,
    );
  }

  /// Opens the record. If this request was already carried out (approving
  /// again after the decision failed to save), the same record is accepted.
  Future<void> _createFee({
    required String paymentNumber,
    required String admissionNumber,
    required String name,
    required ProgramType programType,
    required int year,
    required int semester,
    required int tuition,
    int broughtForward = 0,
  }) async {
    final repository = FeeRepository();
    try {
      await repository.create(
        paymentNumber: paymentNumber,
        admissionNumber: admissionNumber,
        name: name,
        programType: programType,
        year: year,
        semester: semester,
        tuition: tuition,
        broughtForward: broughtForward,
      );
    } on FeeRecordExists {
      final found = await repository
          .watch(StudentFee.idFor(paymentNumber, year, semester))
          .first;
      final same = found != null &&
          found.name == name &&
          found.admissionNumber == admissionNumber &&
          found.programType == programType &&
          found.tuition == tuition &&
          found.broughtForward == broughtForward;
      if (!same) rethrow;
    }
  }
}
