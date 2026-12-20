part of 'reentry.dart';

/// The rules for a re-entry.
class ReentryRules {
  ReentryRules._();

  /// The set a pushed-back student joins: the next junior set as x.5, so 15
  /// becomes 15.5 and a second pushback makes it 16.5.
  static num nextSet(num current) =>
      current == current.roundToDouble() ? current + 0.5 : current + 1;

  /// The series' set that has to exist before the student can join: the next
  /// whole set above [set] (16 for 15.5).
  static int juniorSetOf(num set) => set.ceil();

  /// The intake whose set in [track]'s series is [set]; null if no intake has
  /// that set yet.
  static Intake? intakeWithSet(
    Iterable<Intake> intakes,
    ProgramType track,
    num set,
  ) {
    for (final intake in intakes) {
      if (intake.setFor(track) == set) return intake;
    }
    return null;
  }

  /// The class to suggest for a re-entry: the class most of the active
  /// students of [peers] (the junior set, in the same track) are in now, the
  /// earlier class on a tie. With no such students it is the class [from] was
  /// held at, and failing that Year 1, Semester 1.
  static ({int year, int semester, bool fromPeers}) suggestClass({
    required StudentRecord from,
    required Iterable<StudentRecord> peers,
  }) {
    final perYear = kTrackDefinitions[from.programType]!.semestersPerYear;
    bool valid(int year, int semester) =>
        semester >= 1 && semester <= (perYear[year] ?? 0);

    final counts = <(int, int), int>{};
    for (final p in peers) {
      if (p.status != StudentStatus.active ||
          p.programType != from.programType ||
          !valid(p.year, p.semester)) {
        continue;
      }
      counts.update((p.year, p.semester), (n) => n + 1, ifAbsent: () => 1);
    }
    if (counts.isNotEmpty) {
      final best = counts.entries.reduce((a, b) {
        if (a.value != b.value) return a.value > b.value ? a : b;
        final bEarlier = a.key.$1 != b.key.$1
            ? b.key.$1 < a.key.$1
            : b.key.$2 < a.key.$2;
        return bEarlier ? b : a;
      });
      return (year: best.key.$1, semester: best.key.$2, fromPeers: true);
    }
    return valid(from.year, from.semester)
        ? (year: from.year, semester: from.semester, fromPeers: false)
        : (year: 1, semester: 1, fromPeers: false);
  }

  /// Where a held student stands for re-entry.
  static ReentryStatus statusOf(StudentRecord student, Iterable<Intake> intakes) {
    final kind = ReentryKind.forStatus(student.status);
    if (kind == null) return const ReentryStatus.notHeld();
    // A return from leave is not tied to a set: the Registrar picks the
    // intake. A pushback needs the junior set to exist.
    if (kind == ReentryKind.returnFromLeave) {
      return ReentryStatus.ready(kind, null);
    }
    final current = student.setNumber;
    if (current == null) return ReentryStatus.needsSet(kind);
    final target = nextSet(current);
    final junior = juniorSetOf(target);
    final intake = intakeWithSet(intakes, student.programType, junior);
    return intake == null
        ? ReentryStatus.pending(kind, junior)
        : ReentryStatus.ready(kind, intake);
  }
}

enum ReentryState { notHeld, needsSet, pending, ready }
