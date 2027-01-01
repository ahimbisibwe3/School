import '../../data/models/student_entry.dart';
import '../../data/models/student_fee.dart';
import '../constants/academic_structure.dart';

part 'student_listing_set_key.dart';
part 'student_listing_options.dart';
part 'student_listing_sorted.dart';

/// Which fee record stands for a student in a list: normally the student's
/// current semester, or the semester the Bursar picked from the drop-down.
typedef FeePicker = StudentFee? Function(StudentEntry entry);

StudentFee? currentFeeOf(StudentEntry entry) => entry.currentFee;

/// A picker for one chosen year and semester; students with no record that
/// semester get null.
FeePicker feeOfSemester(int year, int semester) =>
    (entry) => entry.feeFor(year, semester);



class StudentListing {
  StudentListing._();

  /// Keeps students whose fee record ([pick]) has a balance in [range]. With
  /// no range everyone stays, including students with no fee record.
  static List<StudentEntry> inBalanceRange(
    List<StudentEntry> entries,
    BalanceRange range, {
    FeePicker pick = currentFeeOf,
  }) {
    if (range.isAny) return entries;
    return [
      for (final e in entries)
        if (pick(e) != null && range.contains(pick(e)!.balance)) e,
    ];
  }

  /// Keeps students whose fee status is [status] (null keeps everyone).
  static List<StudentEntry> withFeeStatus(
    List<StudentEntry> entries,
    FeeStatus? status, {
    FeePicker pick = currentFeeOf,
  }) =>
      status == null
          ? entries
          : [for (final e in entries) if (_statusOf(e, pick) == status) e];

  /// The fee record's status, else (for the Registrar, who has no fee
  /// records) the summary status of the student's current semester.
  static FeeStatus? _statusOf(StudentEntry e, FeePicker pick) =>
      pick(e)?.status ?? (identical(pick, currentFeeOf) ? e.currentFeeStatus : null);

  /// Sorted copy. Students with nothing to sort on (no fee record for a fee
  /// sort) always come last, whichever way it runs. Ties fall back to name.
  static List<StudentEntry> sorted(
    List<StudentEntry> entries,
    StudentSort sort, {
    bool descending = false,
    FeePicker pick = currentFeeOf,
  }) =>
      _sortedEntries(entries, sort, descending, pick);

  /// Every year and semester that has a fee record among [entries], newest
  /// first, for the drop-down of previous semesters.
  static List<({int year, int semester})> semestersOf(
    List<StudentEntry> entries,
  ) {
    final seen = <int>{};
    for (final e in entries) {
      for (final fee in e.fees) {
        seen.add(fee.year * 10 + fee.semester);
      }
    }
    final ordered = seen.toList()..sort((a, b) => b.compareTo(a));
    return [for (final v in ordered) (year: v ~/ 10, semester: v % 10)];
  }

  /// The sets, with the students in each. Within a series the newest set
  /// comes first; students with no set are gathered in one "No set" group
  /// per series, and anyone with no series at all in a last group.
  static List<SetGroup> groupBySets(List<StudentEntry> entries) {
    final groups = <SetKey, List<StudentEntry>>{};
    for (final e in entries) {
      (groups[SetKey(e.series, e.setNumber)] ??= []).add(e);
    }
    final keys = groups.keys.toList()
      ..sort((a, b) {
        final sa = a.series?.index ?? 99;
        final sb = b.series?.index ?? 99;
        if (sa != sb) return sa.compareTo(sb);
        if (a.setNumber == null && b.setNumber == null) return 0;
        if (a.setNumber == null) return 1;
        if (b.setNumber == null) return -1;
        return b.setNumber!.compareTo(a.setNumber!);
      });
    return [for (final k in keys) SetGroup(k, groups[k]!)];
  }
}

