part of 'circular_issue_screen.dart';

extension _CircularIssueActionsBuilt on _CircularIssueScreenState {
  /// A frozen copy of the circular for this student as it stands now.
  Future<CircularIssue> _built(
    StudentFee fee,
    CircularClass block, {
    CarriedBalance? balance,
  }) async {
    final circular = await _repository.watchCircular(widget.semester).first;
    final dates = await _repository.watchDates(widget.semester).first;
    final balances = await _repository.watchBalances(widget.semester).first;
    return CircularIssue.built(
      circular!,
      block,
      fee.paymentNumber,
      dates: dates[block.classKey],
      balance: balance ?? balances[fee.paymentNumber],
      bio: await _bioRows(circular, fee),
    );
  }

  /// The details a student's own circular shows, read from the Registrar's
  /// records (or what this phone kept of them when offline). Empty for a
  /// class or set circular.
  Future<List<Map<String, String>>> _bioRows(
    Circular circular,
    StudentFee fee,
  ) async {
    if (circular.scope != CircularScope.student) return const [];
    final values = await loadStudentBioValues(fee);
    return [
      for (final e in Circular.bioFields.entries)
        if (circular.bio[e.key] == true && (values[e.key] ?? '').isNotEmpty)
          {'label': e.value, 'value': values[e.key]!},
    ];
  }

  /// The draft the Bursar edits: what the student already holds when
  /// correcting in the same class, else a new one from the circular, his
  /// class, his dates, and his balance from before (saved, or suggested from
  /// the records for him to confirm).
  Future<(StudentDraft, BalanceSuggestion?)> _draftFor(
    StudentFee fee,
    CircularClass block,
    CircularIssue? issue,
  ) async {
    final snap = issue?.snapshot;
    final circular = (await _repository.watchCircular(widget.semester).first)!;
    final dates = await _repository.watchDates(widget.semester).first;
    final saved = await _repository.watchBalances(widget.semester).first;
    var earlier = <String, List<EarlierCircular>>{};
    var records = <StudentFee>[];
    try {
      earlier = await loadEarlierCirculars(_repository, widget.semester);
      records = await FeeRepository().recordsFor(fee.paymentNumber);
    } on AppFailure {
      // The suggestion simply has less to go on.
    }
    final hint = BalanceSuggestion.from(
      semester: widget.semester,
      paymentNumber: fee.paymentNumber,
      block: block,
      fees: records,
      earlier: earlier[fee.paymentNumber] ?? const [],
    );
    if (snap != null &&
        issue!.kind == IssueKind.built &&
        issue.classKey == block.classKey) {
      return (StudentDraft.fromSnapshot(snap), null);
    }
    final start = StudentDraft.start(
      circular,
      block,
      dates: dates[block.classKey],
      balance:
          saved[fee.paymentNumber] ??
          (hint.hasRecords
              ? hint.toBalance(widget.semester, fee.paymentNumber)
              : null),
      bioValues: await loadStudentBioValues(fee),
    );
    final alone = circular.scope == CircularScope.student;
    return (
      alone
          ? start
          : start.copyWith(
              bio: [for (final r in start.bio) r.copyWith(on: false)],
            ),
      saved[fee.paymentNumber] == null && hint.hasRecords ? hint : null,
    );
  }
}
