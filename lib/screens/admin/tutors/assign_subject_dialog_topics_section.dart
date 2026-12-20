// ignore_for_file: invalid_use_of_protected_member
part of 'assign_subject_dialog.dart';

extension _AssignSubjectDialogStateTopicsSection on _AssignSubjectDialogState {
  /// Topics let tutors share a subject.
  List<Widget> _topicsSection() {
    final subject = _selectedSubject!;
    return [
      const SizedBox(height: 12),
      Text('Topics', style: Theme.of(context).textTheme.titleSmall),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Whole subject'),
        subtitle: const Text(
          'Turn off to give this tutor only some topics, so other tutors '
          'can share the subject.',
        ),
        value: _wholeSubject,
        onChanged: (whole) => setState(() {
          _wholeSubject = whole;
          if (whole) _topics.clear();
        }),
      ),
      if (!_wholeSubject)
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final t in subject.topics)
              FilterChip(
                label: Text(t),
                selected: _topics.contains(t),
                onSelected: (on) => setState(() {
                  if (on) {
                    _topics.add(t);
                  } else {
                    _topics.remove(t);
                  }
                }),
              ),
          ],
        ),
    ];
  }

  Future<void> _assign() async {
    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    try {
      await widget.tutorProvider.assignTutorToSubject(
        tutorId: widget.tutorId,
        subjectId: _selectedSubject!.id,
        topics: _wholeSubject
            ? const []
            : [
                for (final t in _selectedSubject!.topics)
                  if (_topics.contains(t)) t,
              ],
      );
      if (mounted) Navigator.pop(context);
    } on SentForApproval catch (e) {
      // Queued, not an error: close so it cannot be sent twice.
      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.pop(context);
        messenger.showSnackBar(SnackBar(content: Text(e.message)));
      }
    } on AppFailure catch (e) {
      setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }
}
