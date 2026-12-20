part of 'pending_action_executor.dart';

extension PendingActionExecutorIntakeStudent on PendingActionExecutor {
  Future<void>? _applyIntakeStudent(
    PendingType type,
    Map<String, dynamic> p,
  ) {
    String text(String key) => p[key] as String;
    int number(String key) => (p[key] as num).toInt();

    switch (type) {
      case PendingType.intakeCreate:
        return IntakeRepository().create(text('label'));
      case PendingType.intakeAdmission:
        return _withIntake(
          text('intakeId'),
          (repository, intake) =>
              repository.setAdmissionOpen(intake, p['open'] == true),
        );
      case PendingType.intakeVerify:
        return _withIntake(
          text('intakeId'),
          (repository, intake) => repository.markVerified(intake),
        );
      case PendingType.intakeSets:
        return _withIntake(
          text('intakeId'),
          (repository, intake) => repository.setSets(intake, {
            for (final e in (p['sets'] as Map).entries)
              SetSeries.values.byName(e.key as String): e.value as num,
          }),
        );
      case PendingType.studentAdmit:
        return StudentRepository().createStudentRecord(
          studentNumber: text('studentNumber'),
          name: text('name'),
          programType: ProgramType.values.byName(text('programType')),
          year: number('year'),
          semester: number('semester'),
          intake: text('intake'),
          setNumber: p['setNumber'] as num?,
        );
      case PendingType.studentReenter:
        return _reenter(p);
      case PendingType.studentNumberFormat:
        return StudentNumberRepository()
            .save(List<String>.from(p['formats'] as List));
      default:
        return null;
    }
  }
}
