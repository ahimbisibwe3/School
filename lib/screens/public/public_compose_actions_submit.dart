// ignore_for_file: invalid_use_of_protected_member
part of 'public_compose_screen.dart';

extension _PublicComposeActionsSubmit on _PublicComposeScreenState {
  Future<void> _submit(AuthProvider auth) async {
    final valid = _formKey.currentState!.validate();
    if (_category == PublicCategory.event && _eventDate == null) {
      setState(() => _dateError = 'Pick the date of the event');
      return;
    }
    if (_category == PublicCategory.gallery &&
        !_files.any((f) => PublicPost.isPicture(f.name))) {
      setState(() => _fileError = 'Gallery posts need a JPG or PNG picture');
      return;
    }
    if (!valid) return;

    // Must match account records or rules reject.
    final staff = auth.staffAccount;
    final tutor = auth.tutorAccount;
    final String authorName;
    final String authorRole;
    if (staff != null && staff.isActive) {
      authorName = staff.name;
      authorRole = staff.role.name;
    } else if (tutor != null && tutor.isActive) {
      authorName = tutor.name;
      authorRole = 'tutor';
    } else {
      setState(() => _error = const UnauthorizedActionFailure(
            'Please sign in to post.',
          ));
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);

    // The Nurse knows who is ill: nothing she posts to the public may name a
    // student. The names come from the same list she sends notices with.
    if (staff != null &&
        StaffAccess(auth.resolvedRole, roles: staff.roles).isNurse) {
      final problem = await studentNamedBy(
        '${_titleController.text} ${_bodyController.text}',
      );
      if (problem != null) {
        if (mounted) {
          setState(() {
            _error = UnknownFailure(problem);
            _submitting = false;
          });
        }
        return;
      }
    }

    try {
      await _repository.create(
        category: _category,
        title: _titleController.text.trim(),
        body: _bodyController.text.trim(),
        authorName: authorName,
        authorRole: authorRole,
        eventDate: _category == PublicCategory.event ? _eventDate : null,
        mediaUrl: _mediaController.text.trim(),
        files: List.of(_files),
        onUploading: (number) {
          if (mounted) setState(() => _uploading = number);
        },
      );
      messenger.showSnackBar(SnackBar(
        content: const Text('Posted to the public space.'),
      ));
      if (mounted) context.pop(true);
    } on SentForApproval catch (e) {
      // Saved and queued for the Principal, not an error.
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
      if (mounted) context.pop(true);
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
          _uploading = 0;
        });
      }
    }
  }
}
