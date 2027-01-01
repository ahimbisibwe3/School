part of 'public_result_stats_repository.dart';

extension PublicResultStatsRepositoryCompute on PublicResultStatsRepository {
  /// Figures from the published sittings of one semester.
  Future<List<ResultFigure>> compute(String semesterKey) async {
    final snap = await _firestore.collection('students').get();
    final students = [
      for (final d in snap.docs)
        if (!UhpabPublishRepository.unpublishable
            .contains(StudentRecord.fromFirestore(d).status))
          StudentRecord.fromFirestore(d),
    ];
    final groups = <(String, String), List<int>>{};
    for (var i = 0; i < students.length; i += 25) {
      await Future.wait([
        for (final s in students.skip(i).take(25))
          _add(s, semesterKey, groups),
      ]);
    }
    final kinds = kResultBreakdowns.keys.toList();
    final keys = groups.keys.toList()
      ..sort((a, b) {
        final byKind = kinds.indexOf(a.$1) - kinds.indexOf(b.$1);
        return byKind != 0 ? byKind : a.$2.compareTo(b.$2);
      });
    return [
      for (final key in keys)
        if (PublicResultStatsRepository._total(groups[key]!) >= kMinPublicGroup)
          (
            kind: key.$1,
            label: key.$2,
            passed: PublicResultStatsRepository._percent(groups[key]!, 0),
            failed: PublicResultStatsRepository._percent(groups[key]!, 1),
            missed: PublicResultStatsRepository._percent(groups[key]!, 2),
          ),
    ];
  }
}
