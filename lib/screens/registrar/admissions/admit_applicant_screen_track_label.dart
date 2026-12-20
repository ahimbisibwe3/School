// ignore_for_file: invalid_use_of_protected_member
part of 'admit_applicant_screen.dart';

extension _AdmitApplicantScreenStateTrackLabel on _AdmitApplicantScreenState {
  String _trackLabel() {
    for (final track in kAllTracks) {
      if (track.type == _track) return track.label;
    }
    return '';
  }

  /// The Registrar's saved wording, unless a failure: they type it instead.
  Future<void> _loadTemplate() async {
    try {
      final saved = await _api.offerTemplate();
      if (!mounted) return;
      if (_letter.requirements.text.isEmpty) {
        _letter.requirements.text = saved.requirements;
      }
      if (_letter.schoolInfo.text.isEmpty) {
        _letter.schoolInfo.text = saved.schoolInfo;
      }
    } on AppFailure {
      // Left empty.
    }
  }

  Future<void> _load() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      _intake = await IntakeRepository().get(widget.record.intake);
      await _loadTemplate();
      if (mounted) await _suggest();
    } on AppFailure catch (e) {
      _error = e;
    }
    if (mounted) setState(() => _busy = false);
  }

  /// The set and next free number for the intake and programme.
  Future<void> _suggest() async {
    final track = _track;
    final intake = _intake;
    if (track == null || intake == null) return;
    final set = intake.setFor(track);
    _set.text = set == null ? '' : Intake.formatSet(set);
    final prefix =
        StudentNumberSuggester.prefixFor(intake: intake.label, track: track);
    try {
      final existing = await _students.numbersWithPrefix(prefix);
      if (mounted && track == _track) {
        _number.text = StudentNumberSuggester.suggest(prefix, existing);
      }
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  /// Keeps the wording as the starting point for every later letter.
  Future<void> _saveWording() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _api.saveOfferTemplate(
        _letter.requirements.text.trim(),
        _letter.schoolInfo.text.trim(),
      );
      messenger.showSnackBar(
        const SnackBar(content: Text('Saved as the starting wording.')),
      );
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}
