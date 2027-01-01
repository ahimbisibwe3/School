part of 'admit_applicant_screen.dart';

// ignore_for_file: invalid_use_of_protected_member

extension _AdmitApplicantScreenStateTrackLabelMore on _AdmitApplicantScreenState {
  /// The set and next free number for the intake and programme.
  Future<void> _suggest() async {
    final track = _track;
    final intake = _intake;
    if (track == null || intake == null) return;
    final set = intake.setFor(track);
    _set.text = set == null ? '' : Intake.formatSet(set);
    try {
      // The class's own prefix first (from the students already in it); the
      // intake and track only start a class that has no students yet.
      final inClass = await _students.numbersInClass(intake.id, track);
      final prefix = AdmissionNumberSuggester.classPrefix(inClass) ??
          AdmissionNumberSuggester.prefixFor(intake: intake.label, track: track);
      final existing = inClass.isNotEmpty
          ? inClass
          : await _students.numbersWithPrefix(prefix);
      if (mounted && track == _track) {
        _number.text = AdmissionNumberSuggester.suggest(prefix, existing);
      }
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }
}
