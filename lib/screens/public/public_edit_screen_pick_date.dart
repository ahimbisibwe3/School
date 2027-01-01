// ignore_for_file: invalid_use_of_protected_member
part of 'public_edit_screen.dart';

extension _PublicEditScreenStatePickDate on _PublicEditScreenState {
  Future<void> _pickDate() async {
    final now = DateTime.now();
    final first = DateTime(now.year - 5);
    final last = DateTime(now.year + 5);
    final current = _eventDate ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate:
          current.isBefore(first) || current.isAfter(last) ? now : current,
      firstDate: first,
      lastDate: last,
    );
    if (picked != null && mounted) setState(() => _eventDate = picked);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_category == PublicCategory.event && _eventDate == null) {
      setState(() => _error =
          const UnknownFailure('Pick the date of the event.'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // The Nurse's posts must not name a student, edits included.
      if (StaffAccess.of(context).isNurse) {
        final problem = await studentNamedBy('${_title.text} ${_body.text}');
        if (problem != null) {
          if (mounted) {
            setState(() {
              _error = UnknownFailure(problem);
              _busy = false;
            });
          }
          return;
        }
      }
      await PublicPostHistoryRepository().edit(
        widget.post,
        title: _title.text.trim(),
        body: _body.text.trim(),
        category: _category,
        eventDate: _category == PublicCategory.event ? _eventDate : null,
        mediaUrl: _media.text.trim(),
      );
      if (mounted) context.pop(true);
    } on AppFailure catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _busy = false;
        });
      }
    }
  }
}
