import 'uhpab.dart';

part 'uhpab_attempt_attempts_ledger.dart';
part 'uhpab_attempt_as_published.dart';
part 'uhpab_attempt_outcome.dart';
part 'uhpab_attempt_make.dart';

/// One entry of the attempts ledger: one UHPAB sitting of one paper. UHPAB
/// sittings only, never coursework or school exams.
class UhpabAttempt {
  final String subjectId;
  final String subjectName;

  /// The paper's place in the programme.
  final int year;
  final int semester;

  /// Counts this paper's stored entries from 1; part of the entry's ID. 0 for
  /// a [legacy] entry, which is never stored.
  final int sitting;

  /// The student's class when the paper was sat.
  final int sittingYear;
  final int sittingSemester;

  final SittingOutcome outcome;

  /// Null for a missed paper.
  final double? mark;

  /// 1, 2, 3...; null for a missed paper, which uses none.
  final int? attempt;

  /// A mark typed before the ledger existed, counted as attempt 1.
  final bool legacy;

  /// The Registrar has published this sitting. Final: a later correction is
  /// flagged by [corrected], never undone silently.
  final bool published;

  /// The mark was corrected after it was published.
  final bool corrected;

  const UhpabAttempt._({
    required this.subjectId,
    required this.subjectName,
    required this.year,
    required this.semester,
    required this.sitting,
    required this.sittingYear,
    required this.sittingSemester,
    required this.outcome,
    required this.mark,
    required this.attempt,
    required this.legacy,
    this.published = false,
    this.corrected = false,
  });

  /// A paper that was sat. The outcome follows the mark ([kUhpabPass]).
  factory UhpabAttempt.sat({
    required String subjectId,
    required String subjectName,
    required int year,
    required int semester,
    required int sitting,
    required int sittingYear,
    required int sittingSemester,
    required double mark,
    required int attempt,
  }) =>
      _attemptSat(subjectId, subjectName, year, semester, sitting,
          sittingYear, sittingSemester, mark, attempt);

  /// A registered paper the student did not sit.
  factory UhpabAttempt.missed({
    required String subjectId,
    required String subjectName,
    required int year,
    required int semester,
    required int sitting,
    required int sittingYear,
    required int sittingSemester,
  }) =>
      _attemptMissed(subjectId, subjectName, year, semester, sitting,
          sittingYear, sittingSemester);

  /// An existing mark becomes attempt 1.
  factory UhpabAttempt.fromLegacyUnit(UhpabUnit unit) => _attemptFromLegacyUnit(unit);

  factory UhpabAttempt.fromMap(Map data) => _attemptFromMap(data);
}

