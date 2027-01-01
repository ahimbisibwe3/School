// ignore_for_file: invalid_use_of_protected_member
part of 'circular_issue_screen.dart';

extension _CircularIssueActionsGiveAll on _CircularIssueScreenState {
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
}
