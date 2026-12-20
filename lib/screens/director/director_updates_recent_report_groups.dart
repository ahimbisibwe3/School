part of 'director_updates.dart';

/// The newest released report of each period and kind (all its versions,
/// newest first), most recently released first.
List<List<DirectorReport>> recentReportGroups(
  List<DirectorReport> all, {
  int limit = 3,
}) {
  final groups = <String, List<DirectorReport>>{};
  for (final r in all) {
    groups.putIfAbsent('${r.type.name}|${r.period}', () => []).add(r);
  }
  final list = [
    for (final g in groups.values)
      g..sort((a, b) => b.version.compareTo(a.version)),
  ]..sort((a, b) {
      final x = a.first.releasedAt;
      final y = b.first.releasedAt;
      if (x == null && y == null) return 0;
      if (x == null) return 1;
      if (y == null) return -1;
      return y.compareTo(x);
    });
  return list.take(limit).toList();
}
