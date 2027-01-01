part of 'student_listing.dart';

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
