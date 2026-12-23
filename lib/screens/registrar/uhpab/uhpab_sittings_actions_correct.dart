part of 'uhpab_sittings_screen.dart';

extension _SittingsActionsCorrect on _UhpabSittingsScreenState {
  Future<void> _correct(UhpabAttempt sitting, AttemptsLedger ledger) async {
    final entry = await showDialog<SittingEntry>(
      context: context,
      builder: (_) => SittingDialog(
        paperName: sitting.subjectName,
        currentMark: sitting.mark,
      ),
    );
    final mark = entry?.mark;
    if (mark == null || !mounted) return;
    final corrected = UhpabAttempt.sat(
      subjectId: sitting.subjectId,
      subjectName: sitting.subjectName,
      year: sitting.year,
      semester: sitting.semester,
      sitting: sitting.sitting,
      sittingYear: sitting.sittingYear,
      sittingSemester: sitting.sittingSemester,
      mark: mark,
      attempt: sitting.attempt!,
    );
    final latest = ledger
        .forPaper(sitting.subjectId)
        .where((a) => a.outcome.usesAttempt)
        .last;
    await _run(
      () => _repository.correctSitting(
        personId: _person,
        admissionNumber: _number,
        corrected: corrected,
        latest: latest.sitting == sitting.sitting,
        published: sitting.published,
        flagged: sitting.corrected,
      ),
      sitting.published
          ? 'Mark corrected and flagged as corrected after publishing.'
          : 'Mark corrected.',
    );
  }
}
