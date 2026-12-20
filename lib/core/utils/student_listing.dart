import '../../data/models/student_entry.dart';
import '../../data/models/student_fee.dart';
import '../constants/academic_structure.dart';

/// Which fee record stands for a student in a list: normally the student's
/// current semester, or the semester the Bursar picked from the drop-down.
typedef FeePicker = StudentFee? Function(StudentEntry entry);

StudentFee? currentFeeOf(StudentEntry entry) => entry.currentFee;

/// A picker for one chosen year and semester; students with no record that
/// semester get null.
FeePicker feeOfSemester(int year, int semester) =>
    (entry) => entry.feeFor(year, semester);

enum StudentSort {
  name('Name'),
  classOrder('Class'),
  status('Tuition status'),
  balance('Balance');

  final String label;
  const StudentSort(this.label);
}

/// Minimum and maximum balance in UGX; either may be open. Overpayments are
/// negative balances, so `max: 0` also finds everyone who has paid in full.
class BalanceRange {
  final int? min;
  final int? max;
  const BalanceRange({this.min, this.max});

  static const BalanceRange any = BalanceRange();

  bool get isAny => min == null && max == null;

  bool contains(int balance) =>
      (min == null || balance >= min!) && (max == null || balance <= max!);
}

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
  }) {
    int byName(StudentEntry a, StudentEntry b) =>
        a.name.toLowerCase().compareTo(b.name.toLowerCase());

    int? key(StudentEntry e) {
      switch (sort) {
        case StudentSort.name:
          return 0;
        case StudentSort.classOrder:
          final type = e.programType;
          if (type == null) return null;
          return type.index * 1000 + (e.year ?? 0) * 10 + (e.semester ?? 0);
        case StudentSort.status:
          final status = _statusOf(e, pick);
          if (status == null) return null;
          // Those who still owe come first.
          return status == FeeStatus.notPaid
              ? 0
              : status == FeeStatus.partlyPaid
                  ? 1
                  : 2;
        case StudentSort.balance:
          return pick(e)?.balance;
      }
    }

    final copy = [...entries];
    copy.sort((a, b) {
      if (sort == StudentSort.name) {
        final c = byName(a, b);
        return descending ? -c : c;
      }
      final ka = key(a);
      final kb = key(b);
      if (ka == null && kb == null) return byName(a, b);
      if (ka == null) return 1;
      if (kb == null) return -1;
      final c = ka.compareTo(kb);
      if (c != 0) return descending ? -c : c;
      return byName(a, b);
    });
    return copy;
  }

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

class SetKey {
  final ProgramSeries? series;
  final num? setNumber;
  const SetKey(this.series, this.setNumber);

  @override
  bool operator ==(Object other) =>
      other is SetKey &&
      other.series == series &&
      other.setNumber == setNumber;

  @override
  int get hashCode => Object.hash(series, setNumber);

  /// A set number is whole, or ends in .5 after a pushback (15.5).
  static String numberText(num n) =>
      n == n.truncate() ? n.truncate().toString() : n.toString();

  String get label {
    final s = series?.label;
    if (s == null) return 'No set';
    return setNumber == null ? '$s · No set' : '$s · Set ${numberText(setNumber!)}';
  }
}

class SetGroup {
  final SetKey key;
  final List<StudentEntry> entries;
  const SetGroup(this.key, this.entries);

  int get count => entries.length;

  /// The classes in this set (for example Midwifery and Nursing), each with
  /// its students, in the order the tracks are defined.
  Map<ProgramType, List<StudentEntry>> get classes {
    final map = <ProgramType, List<StudentEntry>>{};
    for (final e in entries) {
      final type = e.programType;
      if (type != null) (map[type] ??= []).add(e);
    }
    final types = map.keys.toList()..sort((a, b) => a.index.compareTo(b.index));
    return {for (final t in types) t: map[t]!};
  }

  /// What the set still owes: balances above zero only, so one student's
  /// overpayment does not reduce what the others owe.
  int owed({FeePicker pick = currentFeeOf}) {
    var total = 0;
    for (final e in entries) {
      final fee = pick(e);
      if (fee != null && fee.balance > 0) total += fee.balance;
    }
    return total;
  }

  /// Students who have a fee record and are not cleared.
  int notCleared({FeePicker pick = currentFeeOf}) => entries
      .where((e) => (StudentListing._statusOf(e, pick) ?? FeeStatus.cleared) != FeeStatus.cleared)
      .length;
}
