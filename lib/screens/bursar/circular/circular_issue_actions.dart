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
}
