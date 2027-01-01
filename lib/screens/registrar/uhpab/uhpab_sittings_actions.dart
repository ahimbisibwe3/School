// ignore_for_file: invalid_use_of_protected_member

part of 'uhpab_sittings_screen.dart';

extension _SittingsActions on _UhpabSittingsScreenState {
  Future<void> _saveRegistration(List<RegisteredPaper> papers) {
    final key = _semesterKey;
    if (key == null) {
      _say("Set this semester's dates in the semester calendar first.");
      return Future<void>.value();
    }
    return _run(
      () => _repository.saveRegistration(
        _number,
        UhpabRegistration(
          semesterKey: key,
          sittingYear: _year,
          sittingSemester: _semester,
          papers: papers,
        ),
      ),
      'Registration saved.',
    );
  }

  Future<void> _record(RegisteredPaper paper, AttemptsLedger ledger) async {
    if (ledger.exhausted(paper.subjectId)) {
      _say('${paper.subjectName} has been failed $kFailedAttemptsLimit times.');
      return;
    }
    final attempt = ledger.nextAttempt(paper.subjectId);
    final entry = await showDialog<SittingEntry>(
      context: context,
      builder: (_) =>
          SittingDialog(paperName: paper.subjectName, attempt: attempt),
    );
    if (entry == null || !mounted) return;
    final sitting = ledger.nextSitting(paper.subjectId);
    final mark = entry.mark;
    final recorded = entry.missed || mark == null
        ? UhpabAttempt.missed(
            subjectId: paper.subjectId,
            subjectName: paper.subjectName,
            year: paper.year,
            semester: paper.semester,
            sitting: sitting,
            sittingYear: _year,
            sittingSemester: _semester,
          )
        : UhpabAttempt.sat(
            subjectId: paper.subjectId,
            subjectName: paper.subjectName,
            year: paper.year,
            semester: paper.semester,
            sitting: sitting,
            sittingYear: _year,
            sittingSemester: _semester,
            mark: mark,
            attempt: attempt,
          );
    await _run(
      () => _repository.recordSitting(
        personId: _person,
        admissionNumber: _number,
        attempt: recorded,
      ),
      entry.missed ? 'Recorded as missed.' : 'Saved as a draft mark.',
    );
  }
}
