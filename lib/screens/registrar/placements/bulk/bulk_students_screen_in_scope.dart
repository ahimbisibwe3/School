part of 'bulk_students_screen.dart';

extension _BulkStudentsScreenStateInScope on _BulkStudentsScreenState {
  bool _inScope(StudentRecord s) {
    final g = widget.group;
    return g == null ||
        (s.programType == g.programType &&
            s.setNumber == g.setNumber &&
            s.year == g.year &&
            s.semester == g.semester);
  }

  int _rank(FeeStatus? s) => switch (s) {
        FeeStatus.cleared => 0,
        FeeStatus.partlyPaid => 1,
        FeeStatus.notPaid => 2,
        null => 3,
      };

  /// The students in scope, narrowed and sorted as chosen.
  List<StudentEntry> _shown(
    List<StudentRecord> students,
    Map<String, FeeSummary> tuition,
  ) {
    final entries = StudentEntry.build(
      students: [for (final s in students) if (_inScope(s)) s],
      fees: const [],
      contacts: const {},
      feeStatuses: tuition,
    ).where((e) => e.student != null && e.student!.isEnrolled).toList();
    final narrowed = _only == null
        ? entries
        : entries.where((e) => e.currentFeeStatus == _only).toList();
    int byName(StudentEntry a, StudentEntry b) =>
        a.name.toLowerCase().compareTo(b.name.toLowerCase());
    narrowed.sort((a, b) {
      switch (_sort) {
        case _Sort.name:
          return byName(a, b);
        case _Sort.tuition:
          final r = _rank(a.currentFeeStatus).compareTo(_rank(b.currentFeeStatus));
          return r != 0 ? r : byName(a, b);
        case _Sort.performance:
          final ma = _marks?[a.admissionNumber];
          final mb = _marks?[b.admissionNumber];
          if (ma == null && mb == null) return byName(a, b);
          if (ma == null) return 1;
          if (mb == null) return -1;
          final r = mb.compareTo(ma);
          return r != 0 ? r : byName(a, b);
      }
    });
    return narrowed;
  }
}
