// ignore_for_file: invalid_use_of_protected_member
part of 'interview_section.dart';

extension _InterviewSectionStateRecord on _InterviewSectionState {
  /// "72 out of 100", or a plain note for a pass recorded before scores.
  String _scoreText(num? score) => score == null
      ? 'no score recorded'
      : '${score == score.roundToDouble() ? score.toInt() : score} out of 100';

  Future<void> _record(String result) async {
    var note = '';
    num? score;
    if (result == 'passed') {
      score = await _askScore();
      if (score == null) return;
    }
    if (result == 'not_admitted') {
      final given = await _askReason();
      if (given == null) return;
      note = given;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api
          .recordInterview(widget.record.id, result, note: note, score: score);
      if (!mounted) return;
      setState(() {
        _result = result;
        _note = note;
        _score = score;
      });
      widget.onChanged(result);
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _askReason() async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Not admitted'),
        content: TextField(
          controller: controller,
          maxLength: 500,
          decoration: const InputDecoration(
            labelText: 'Reason (the applicant sees it)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    return reason == null || reason.length < 2 ? null : reason;
  }
}
