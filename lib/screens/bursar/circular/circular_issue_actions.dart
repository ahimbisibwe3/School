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
    final reason = act == IssueAct.correct || act == IssueAct.correctFile
        ? await askCorrectionReason(context)
        : null;
    final correcting = act == IssueAct.correct || act == IssueAct.correctFile;
    if (correcting && (reason == null || !mounted)) return;
    final next = act == IssueAct.upload || act == IssueAct.correctFile
        ? await _pickAndSend(fee, block)
        : await _built(fee, block);
    if (next == null || !mounted) return;
    setState(() => _busy = true);
    await circularAction(
      context,
      () => correcting
          ? _repository.correct(next, reason!)
          : _repository.issue(next),
      done: correcting ? 'Corrected.' : 'Given to ${fee.name}.',
    );
    if (mounted) setState(() => _busy = false);
  }

  /// A frozen copy of the circular for this student as it stands now.
  Future<CircularIssue> _built(StudentFee fee, CircularClass block) async {
    final circular = await _repository.watchCircular(widget.semester).first;
    final dates = await _repository.watchDates(widget.semester).first;
    final balances = await _repository.watchBalances(widget.semester).first;
    return CircularIssue.built(
      circular!,
      block,
      fee.paymentNumber,
      dates: dates[block.classKey],
      balance: balances[fee.paymentNumber],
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
    final key = fee.studentNumber.isNotEmpty
        ? StudentNumber.bioKey(fee.studentNumber)
        : fee.paymentNumber;
    var bio = <String, String>{};
    String parent = '';
    String phone = '';
    try {
      bio = await StudentBioRepository().load(key);
      final contact = await StudentContactRepository().load(key);
      parent = contact.guardianName;
      phone = contact.phone;
    } on AppFailure {
      // Not readable now: those rows are left out.
    }
    final values = <String, String>{
      'name': fee.name,
      'studentNumber': fee.studentNumber,
      'paymentCode': fee.paymentNumber,
      'parent': parent,
      'district': bio['district'] ?? '',
      'dateOfBirth': bio['dateOfBirth'] ?? '',
      'phone': phone,
      'schools': [bio['primarySchool'] ?? '', bio['secondarySchool'] ?? '']
          .where((s) => s.isNotEmpty)
          .join('; '),
    };
    return [
      for (final e in Circular.bioFields.entries)
        if (circular.bio[e.key] == true && (values[e.key] ?? '').isNotEmpty)
          {'label': e.value, 'value': values[e.key]!},
    ];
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
  ) async {
    setState(() => _busy = true);
    var given = 0;
    var failed = 0;
    for (final fee in waiting) {
      final block = _blockFor(fee, classes);
      if (block == null) continue;
      try {
        await _repository.issue(await _built(fee, block));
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
