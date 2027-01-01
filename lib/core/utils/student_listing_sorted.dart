part of 'student_listing.dart';

List<StudentEntry> _sortedEntries(
  List<StudentEntry> entries,
  StudentSort sort,
  bool descending,
  FeePicker pick,
) {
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
        final status = StudentListing._statusOf(e, pick);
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
