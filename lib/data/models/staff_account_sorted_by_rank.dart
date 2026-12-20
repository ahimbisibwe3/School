part of 'staff_account.dart';

/// Directors first (the Leading Director on top), then the Principal and the
/// other roles by rank. Within a rank the given order is kept.
List<StaffAccount> sortedByRank(List<StaffAccount> staff) {
  int rank(StaffAccount s) => s.isLeadingDirector ? -1 : s.role.index;
  // List.sort is not stable, so the original position breaks ties.
  final indexed = staff.indexed.toList()
    ..sort((a, b) {
      final byRank = rank(a.$2).compareTo(rank(b.$2));
      return byRank != 0 ? byRank : a.$1.compareTo(b.$1);
    });
  return [for (final (_, s) in indexed) s];
}
