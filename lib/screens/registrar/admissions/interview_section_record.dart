// ignore_for_file: invalid_use_of_protected_member
part of 'interview_section.dart';

extension _InterviewSectionStateRecord on _InterviewSectionState {
  Future<void> _record(String result) async {
    var note = '';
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
      await widget.api.recordInterview(widget.record.id, result, note: note);
      if (!mounted) return;
      setState(() {
        _result = result;
        _note = note;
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
