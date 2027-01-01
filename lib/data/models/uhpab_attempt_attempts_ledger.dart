part of 'uhpab_attempt.dart';

/// Every sitting of a student's papers, with what is carried forward.
class AttemptsLedger {
  /// Oldest first within each paper, papers in class order.
  final List<UhpabAttempt> attempts;

  const AttemptsLedger._(this.attempts);

  /// [stored] entries, plus each of [units] as attempt 1 where the ledger has
  /// no attempt 1 for that paper yet.
  factory AttemptsLedger.merge({
    required Iterable<UhpabAttempt> stored,
    Iterable<UhpabUnit> units = const [],
  }) {
    final entries = stored.toList();
    final hasFirst = {
      for (final a in entries)
        if (a.attempt == 1) a.subjectId,
    };
    final all = [
      ...entries,
      for (final u in units)
        if (!hasFirst.contains(u.subjectId)) UhpabAttempt.fromLegacyUnit(u),
    ]..sort(_inOrder);
    return AttemptsLedger._(List.unmodifiable(all));
  }

  static int _inOrder(UhpabAttempt a, UhpabAttempt b) {
    if (a.year != b.year) return a.year - b.year;
    if (a.semester != b.semester) return a.semester - b.semester;
    final byName = a.subjectName.compareTo(b.subjectName);
    if (byName != 0) return byName;
    final bySubject = a.subjectId.compareTo(b.subjectId);
    return bySubject != 0 ? bySubject : a.sitting - b.sitting;
  }

  /// This ledger with [added] entries as well (before they are stored).
  AttemptsLedger withAdded(Iterable<UhpabAttempt> added) =>
      AttemptsLedger._(
        List.unmodifiable(<UhpabAttempt>[...attempts, ...added]..sort(_inOrder)),
      );

  static const AttemptsLedger empty = AttemptsLedger._([]);

  List<UhpabAttempt> forPaper(String subjectId) =>
      [for (final a in attempts) if (a.subjectId == subjectId) a];

  /// Passes and fails; a missed paper uses none.
  int attemptsUsed(String subjectId) =>
      forPaper(subjectId).where((a) => a.outcome.usesAttempt).length;

  int failedAttempts(String subjectId) =>
      forPaper(subjectId).where((a) => a.outcome == SittingOutcome.fail).length;

  bool passed(String subjectId) =>
      forPaper(subjectId).any((a) => a.outcome == SittingOutcome.pass);

  /// Failed [kFailedAttemptsLimit] times: no more sittings.
  bool exhausted(String subjectId) =>
      failedAttempts(subjectId) >= kFailedAttemptsLimit;

  /// The number for this paper's next stored entry.
  int nextSitting(String subjectId) =>
      forPaper(subjectId).fold<int>(
        0,
        (most, a) => a.sitting > most ? a.sitting : most,
      ) +
      1;

  /// The attempt a sat paper would be, if it were recorded now.
  int nextAttempt(String subjectId) => attemptsUsed(subjectId) + 1;

  /// Whether [subjectId] was already recorded for the sitting in that class.
  bool recordedFor(String subjectId, int sittingYear, int sittingSemester) =>
      forPaper(subjectId).any((a) =>
          !a.legacy &&
          a.sittingYear == sittingYear &&
          a.sittingSemester == sittingSemester);

  /// One entry (the latest) for each paper still to be passed: failed or
  /// missed, not passed, and not out of attempts. These are carried as
  /// retakes.
  List<UhpabAttempt> carried() {
    final latest = <String, UhpabAttempt>{};
    for (final a in attempts) {
      latest[a.subjectId] = a;
    }
    return [
      for (final a in latest.values)
        if (!passed(a.subjectId) && !exhausted(a.subjectId)) a,
    ];
  }
}
