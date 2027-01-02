// ignore_for_file: invalid_use_of_protected_member
part of 'bulk_students_screen.dart';

extension _BulkStudentsScreenStateInScope on _BulkStudentsScreenState {
  int _rank(FeeStatus? s) => switch (s) {
        FeeStatus.cleared => 0,
        FeeStatus.partlyPaid => 1,
        FeeStatus.notPaid => 2,
        null => 3,
      };

  String _classOf(StudentRecord s) => '${courseOf(s.programType)} '
      'Set ${setLabel(s.setNumber ?? 0)} Y${s.year} S${s.semester}';

  /// The heading a student falls under, or null where the list is not grouped.
  String? _heading(StudentEntry e) {
    final s = e.student!;
    return switch (_sort) {
      _Sort.tuition => e.currentFeeStatus?.label ?? 'No fee record',
      _Sort.set => s.setNumber == null ? 'No set' : 'Set ${setLabel(s.setNumber!)}',
      _Sort.course => '${seriesOf(s.programType).label} · ${courseOf(s.programType)}',
      _Sort.name || _Sort.performance => null,
    };
  }

  /// Everyone studying, narrowed and sorted as chosen.
  List<StudentEntry> _shown(
    List<StudentRecord> students,
    Map<String, FeeSummary> tuition,
  ) {
    _everyone = StudentEntry.build(
      students: students,
      fees: const [],
      contacts: const {},
      feeStatuses: tuition,
    ).where((e) => e.student != null && e.student!.isEnrolled).toList();
    // Cleared students start marked; done once, so unmarking them sticks.
    if (!_premarked && _everyone.isNotEmpty && tuition.isNotEmpty) {
      _premarked = true;
      _selected.addAll([
        for (final e in _everyone)
          if (e.currentFeeStatus == FeeStatus.cleared) e.student!.id,
      ]);
      // The button below was built before these marks were made.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    }
    final query = _query.trim().toLowerCase();
    final narrowed = [
      for (final e in _everyone)
        if ((_only == null || e.currentFeeStatus == _only) &&
            '${e.name} ${e.admissionNumber} ${_classOf(e.student!)}'
                .toLowerCase()
                .contains(query))
          e,
    ];
    int byName(StudentEntry a, StudentEntry b) =>
        a.name.toLowerCase().compareTo(b.name.toLowerCase());
    narrowed.sort((a, b) {
      final x = a.student!;
      final y = b.student!;
      var r = 0;
      switch (_sort) {
        case _Sort.name:
          break;
        case _Sort.tuition:
          r = _rank(a.currentFeeStatus).compareTo(_rank(b.currentFeeStatus));
        case _Sort.set:
          // Newest set first.
          r = (y.setNumber ?? 0).compareTo(x.setNumber ?? 0);
        case _Sort.course:
          r = seriesOf(x.programType).index - seriesOf(y.programType).index;
          if (r == 0) {
            r = courseOf(x.programType).compareTo(courseOf(y.programType));
          }
        case _Sort.performance:
          // Highest first; students with no marks go last.
          r = (_markOf(b) ?? -1).compareTo(_markOf(a) ?? -1);
      }
      return r != 0 ? r : byName(a, b);
    });
    return narrowed;
  }
}
