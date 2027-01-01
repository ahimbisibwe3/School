// ignore_for_file: invalid_use_of_protected_member
part of 'student_interview_section.dart';

extension _StudentInterviewSectionStateLoad on _StudentInterviewSectionState {
  Future<void> _load() async {
    try {
      final found = await _repository.load(_key);
      if (mounted) setState(() => _interview = found);
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _record() async {
    final score = await _askScore();
    if (score == null || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _repository.savePassed(_key, score);
      if (!mounted) return;
      setState(() => _interview = StudentInterview(score: score));
      if (widget.canSendLink) {
        await StudentAccountSection(
          admissionNumber: widget.admissionNumber,
          senior: widget.canReset,
        )
            .sendInterviewResult(context, score);
      }
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// The mark out of 100, or null if the Registrar cancels.
  Future<num?> _askScore() async {
    final controller = TextEditingController(
      text: _interview == null ? '' : '${_interview!.score}',
    );
    String? error;
    final score = await showDialog<num>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setInner) => AlertDialog(
          title: const Text('Interview passed'),
          content: TextField(
            controller: controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Score out of 100',
              errorText: error,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final value = num.tryParse(controller.text.trim());
                if (value == null || !StudentInterview.validScore(value)) {
                  setInner(() => error = 'Enter 0 to 100, one decimal at most.');
                  return;
                }
                Navigator.pop(ctx, value);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    return score;
  }
}
