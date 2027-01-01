part of 'uhpab_attempt.dart';

UhpabAttempt _attemptSat(
  String subjectId,
  String subjectName,
  int year,
  int semester,
  int sitting,
  int sittingYear,
  int sittingSemester,
  double mark,
  int attempt,
) =>
      UhpabAttempt._(
        subjectId: subjectId,
        subjectName: subjectName,
        year: year,
        semester: semester,
        sitting: sitting,
        sittingYear: sittingYear,
        sittingSemester: sittingSemester,
        outcome: mark < kUhpabPass ? SittingOutcome.fail : SittingOutcome.pass,
        mark: mark,
        attempt: attempt,
        legacy: false,
      );

UhpabAttempt _attemptMissed(
  String subjectId,
  String subjectName,
  int year,
  int semester,
  int sitting,
  int sittingYear,
  int sittingSemester,
) =>
      UhpabAttempt._(
        subjectId: subjectId,
        subjectName: subjectName,
        year: year,
        semester: semester,
        sitting: sitting,
        sittingYear: sittingYear,
        sittingSemester: sittingSemester,
        outcome: SittingOutcome.missed,
        mark: null,
        attempt: null,
        legacy: false,
      );

UhpabAttempt _attemptFromLegacyUnit(UhpabUnit unit) =>
      UhpabAttempt._(
        subjectId: unit.subjectId,
        subjectName: unit.subjectName,
        year: unit.year,
        semester: unit.semester,
        sitting: 0,
        sittingYear: unit.year,
        sittingSemester: unit.semester,
        outcome:
            unit.mark < kUhpabPass ? SittingOutcome.fail : SittingOutcome.pass,
        mark: unit.mark,
        attempt: 1,
        legacy: true,
        published: unit.published,
      );

UhpabAttempt _attemptFromMap(Map data) =>
      UhpabAttempt._(
        subjectId: data['subjectId'] as String,
        subjectName: data['subjectName'] as String,
        year: (data['year'] as num).toInt(),
        semester: (data['semester'] as num).toInt(),
        sitting: (data['sitting'] as num).toInt(),
        sittingYear: (data['sittingYear'] as num).toInt(),
        sittingSemester: (data['sittingSemester'] as num).toInt(),
        outcome: SittingOutcome.parse(data['outcome']) ?? SittingOutcome.missed,
        mark: (data['mark'] as num?)?.toDouble(),
        attempt: (data['attempt'] as num?)?.toInt(),
        legacy: false,
        published: data['published'] == true,
        corrected: data['corrected'] == true,
      );

