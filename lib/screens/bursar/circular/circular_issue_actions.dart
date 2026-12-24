// ignore_for_file: invalid_use_of_protected_member
part of 'circular_issue_screen.dart';

extension _CircularIssueActions on _CircularIssueScreenState {
  Future<void> _act(
    IssueAct act,
    StudentFee fee,
    CircularClass? block,
    CircularIssue? issue,
    List<CircularClass> classes,
  ) async {
    if (act == IssueAct.view) return _view(fee, issue!);
    if (act == IssueAct.chooseClass) {
      final pick = await chooseCircularClass(
        context,
        classes,
        studentName: fee.name,
        current: block,
        usual: _usualFor(fee, classes),
      );
      if (pick != null && mounted) {
        setState(() => _chosen[fee.paymentNumber] = pick.classKey);
        if (issue != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Now choose "Correct from the circular" to change what he holds.',
              ),
            ),
          );
        }
      }
      return;
    }
    if (block == null) return;
    final correcting = act == IssueAct.correct || act == IssueAct.correctFile;
    final isFile = act == IssueAct.upload || act == IssueAct.correctFile;
    CircularIssue? next;
    String? reason;
    if (isFile) {
      if (correcting) reason = await askCorrectionReason(context);
      if (correcting && (reason == null || !mounted)) return;
      next = await _pickAndSend(fee, block);
    } else {
      next = await _edited(fee, block, issue);
      if (next == null || !mounted) return;
      if (correcting) reason = await askCorrectionReason(context);
      if (correcting && (reason == null || !mounted)) return;
    }
    if (next == null || !mounted) return;
    final given = next;
    setState(() => _busy = true);
    await circularAction(
      context,
      () => correcting
          ? _repository.correct(given, reason!)
          : _repository.issue(given),
      done: correcting ? 'Corrected.' : 'Given to ${fee.name}.',
    );
    if (mounted) setState(() => _busy = false);
  }

  /// Opens the editable draft; null if the Bursar goes back.
  Future<CircularIssue?> _edited(
    StudentFee fee,
    CircularClass block,
    CircularIssue? issue,
  ) async {
    setState(() => _busy = true);
    final (draft, hint) = await _draftFor(fee, block, issue);
    if (!mounted) return null;
    setState(() => _busy = false);
    final edited = await editStudentDraft(
      context,
      studentName: fee.name,
      semester: widget.semester,
      paymentNumber: fee.paymentNumber,
      draft: draft,
      suggestion: hint,
      correcting: issue != null,
    );
    return edited == null
        ? null
        : CircularIssue.fromDraft(widget.semester, fee.paymentNumber, edited);
  }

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

  /// Picks a picture or file and sends it. A new name each time, because the
  /// bucket never overwrites a file.
  Future<CircularIssue?> _pickAndSend(
    StudentFee fee,
    CircularClass block,
  ) async {
    final picked = await FilePicker.platform.pickFiles(
      withData: true,
      type: FileType.custom,
      allowedExtensions: IssuedFile.extensions,
    );
    final file = picked?.files.single;
    if (file == null || file.bytes == null || !mounted) return null;
    final dot = file.name.lastIndexOf('.');
    final ext = dot < 0 ? '' : file.name.substring(dot + 1).toLowerCase();
    final base = (dot < 0 ? file.name : file.name.substring(0, dot)).replaceAll(
      RegExp(r'[^A-Za-z0-9 _-]'),
      '_',
    );
    final name = '${base}_${DateTime.now().millisecondsSinceEpoch}.$ext';
    setState(() => _busy = true);
    try {
      final sent = await _files.upload(
        widget.semester,
        fee.paymentNumber,
        name,
        file.bytes!,
        IssuedFile.contentTypes[ext] ?? 'application/octet-stream',
      );
      return CircularIssue.uploaded(
        widget.semester,
        fee.paymentNumber,
        block.classKey,
        sent,
      );
    } on AppFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
      return null;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _giveAll(
    List<StudentFee> waiting,
    List<CircularClass> classes,
    List<StudentFee> allFees,
  ) async {
    setState(() => _busy = true);
    GivePreview preview;
    Circular? circular;
    try {
      circular = await _repository.watchCircular(widget.semester).first;
      final saved = await _repository.watchBalances(widget.semester).first;
      var earlier = <String, List<EarlierCircular>>{};
      try {
        earlier = await loadEarlierCirculars(_repository, widget.semester);
      } on AppFailure {
        // The suggestions simply have less to go on.
      }
      preview = GivePreview.build(
        waiting: waiting,
        blockFor: (f) => _blockFor(f, classes),
        semester: widget.semester,
        saved: saved,
        allFees: allFees,
        earlier: earlier,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (circular == null || !mounted) return;
    final go = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            CircularGiveCheckScreen(circular: circular!, preview: preview),
      ),
    );
    if (go != true || !mounted) return;
    setState(() => _busy = true);
    var given = 0;
    var failed = 0;
    for (final row in preview.rows) {
      try {
        await _repository.issue(
          await _built(row.fee, row.block, balance: row.balance),
        );
        given++;
      } on SentForApproval {
        given++; // queued for the senior; the rest are queued the same way
      } on AppFailure {
        failed++;
      }
    }
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          failed == 0
              ? 'Given to $given students.'
              : 'Given to $given students; $failed could not be given.',
        ),
      ),
    );
  }

  /// Opens what the student holds, to read or print.
  Future<void> _view(StudentFee fee, CircularIssue issue) async {
    try {
      final file = issue.file;
      final logo = await rootBundle.load('assets/images/school_logo.jpg');
      final bytes = file != null
          ? await _files.download(file)
          : circularIssuePdf(
              issue,
              fee.name,
              logo: logo.buffer.asUint8List(
                logo.offsetInBytes,
                logo.lengthInBytes,
              ),
            );
      if (!mounted) return;
      await openToPrint(
        context,
        file?.name ?? 'circular_${issue.id}.pdf',
        bytes,
      );
    } on AppFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }
}
