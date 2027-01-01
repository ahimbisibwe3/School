part of 'public_result_stats_repository.dart';

extension PublicResultStatsRepositoryStats on PublicResultStatsRepository {
  CollectionReference<Map<String, dynamic>> get _stats =>
      _firestore.collection('public_result_stats');

  /// `staff_result_stats/{semesterKey}`: readable by active staff only.
  CollectionReference<Map<String, dynamic>> get _staffStats =>
      _firestore.collection('staff_result_stats');

  Future<void> _add(
    StudentRecord s,
    String semesterKey,
    Map<(String, String), List<int>> groups,
  ) async {
    final registration = UhpabRegistration.fromRecord((await _firestore
            .collection('uhpab_registration')
            .doc(AdmissionNumber.bioKey(s.admissionNumber))
            .collection('semesters')
            .doc(semesterKey)
            .get())
        .data());
    if (registration == null) return;
    final stored = await _firestore
        .collection('uhpab_attempts')
        .doc(s.personKey)
        .collection('sittings')
        .get();
    final sat = [
      for (final d in stored.docs) UhpabAttempt.fromMap(d.data()),
    ].where((a) =>
        a.published &&
        registration.has(a.subjectId) &&
        registration.isFor(a.sittingYear, a.sittingSemester)).toList();
    if (sat.isEmpty) return;
    // 0 passed every paper, 1 failed one, 2 missed one but failed none.
    final result = sat.any((a) => a.outcome == SittingOutcome.fail)
        ? 1
        : sat.any((a) => a.outcome == SittingOutcome.missed)
            ? 2
            : 0;
    final track =
        kTrackDefinitions[s.programType]?.label ?? s.programType.name;
    final klass = '$track, Year ${registration.sittingYear} '
        'Semester ${registration.sittingSemester}';
    final number = s.setNumber;
    final set = number == null
        ? null
        : '${SetSeries.of(s.programType).label} set ${Intake.formatSet(number)}';
    for (final key in [
      ('school', 'Whole school'),
      ('class', klass),
      if (set != null) ('set', set),
      if (set != null) ('setClass', '$set: $klass'),
    ]) {
      (groups[key] ??= [0, 0, 0])[result]++;
    }
  }

  /// Replaces what the public sees for the semester.
  Future<void> publish(String semesterKey, List<ResultFigure> figures) =>
      _write(_stats, semesterKey, figures);

  /// Replaces what staff see for the semester. Only active staff can read it.
  Future<void> publishStaffOnly(
    String semesterKey,
    List<ResultFigure> figures,
  ) =>
      _write(_staffStats, semesterKey, figures);

  Future<void> _write(
    CollectionReference<Map<String, dynamic>> collection,
    String semesterKey,
    List<ResultFigure> figures,
  ) async {
    await ConnectivityGuard.requireOnline();
    await collection.doc(semesterKey).set({
      'semesterKey': semesterKey,
      'figures': [
        for (final f in figures)
          {
            'kind': f.kind,
            'label': f.label,
            'passed': f.passed,
            'failed': f.failed,
            'missed': f.missed,
          },
      ],
      'publishedAt': FieldValue.serverTimestamp(),
    });
  }
}
