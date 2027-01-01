// ignore_for_file: invalid_use_of_protected_member
part of 'student_bio_screen.dart';

extension _StudentBioScreenStateRun on _StudentBioScreenState {
  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
      _note = null;
    });
    try {
      await action();
    } on SentForApproval catch (e) {
      // Queued for the Registrar, not an error.
      _note = e.message;
    } on AppFailure catch (e) {
      _error = e;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _open() => _run(() async {
        final values = await _repository.load(widget.bioKey);
        if (!mounted) return;
        for (final entry in values.entries) {
          _fields[entry.key]!.text = entry.value;
        }
        _loaded = true;
      });

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_fields['dateOfBirth']!.text.trim().isEmpty) {
      setState(() => _error = const FeeFailure('Enter the date of birth to save.'));
      return;
    }
    await _run(() async {
      await _repository.save(
        widget.bioKey,
        {for (final entry in _fields.entries) entry.key: entry.value.text},
        office: StaffAccess.of(context).isRegistrarDuty
            ? Office.registrar
            : Office.bursar,
        photo: _photo,
        removePhoto: _photoRemoved,
      );
      _note = 'Saved.';
    });
    if (mounted && _error == null && _note == 'Saved.') {
      Navigator.of(context).maybePop();
    }
  }

  /// The application this student was admitted from, with its photo and
  /// result slips, which stay where the applicant sent them.
  Future<void> _openApplication() async {
    setState(() => _findingApplication = true);
    final api = AdmissionApi();
    final messenger = ScaffoldMessenger.of(context);
    try {
      final all = await api.applications();
      final found = all
          .where((a) =>
              a.admittedNumber.isNotEmpty &&
              AdmissionNumber.bioKey(a.admittedNumber) == widget.bioKey)
          .toList();
      if (!mounted) return;
      if (found.isEmpty) {
        messenger.showSnackBar(const SnackBar(
          content: Text('This student was not admitted from an application.'),
        ));
        return;
      }
      await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => AdmissionDetailScreen(record: found.first),
      ));
    } on AdmissionFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      api.close();
      if (mounted) setState(() => _findingApplication = false);
    }
  }
}
