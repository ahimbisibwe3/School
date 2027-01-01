// ignore_for_file: invalid_use_of_protected_member
part of 'admit_applicant_screen.dart';

extension _AdmitApplicantScreenStateTrackLabel on _AdmitApplicantScreenState {
  String _trackLabel() {
    for (final track in kAllTracks) {
      if (track.type == _track) return track.label;
    }
    return '';
  }

  /// The starting date begins as the next semester start on the Registrar's
  /// calendar; the Registrar may pick another.
  Future<void> _suggestStartDate() async {
    try {
      final calendar = await SemesterCalendarRepository()
          .watch()
          .first
          .timeout(const Duration(seconds: 4));
      final start = upcomingSemesterStart(calendar, DateTime.now());
      if (start != null && mounted && _letter.startDate.text.trim().isEmpty) {
        setState(() => _letter.startDate.text = SemesterEnd.format(start));
      }
    } catch (_) {
      // No calendar yet: the date is chosen by hand.
    }
  }

  /// The programme's year 1 semester 1 course units from Academic Structure,
  /// one on each line. The Registrar may add, remove or retype any of them.
  Future<void> _suggestSubjects() async {
    final track = _track;
    if (track == null) return;
    try {
      final units =
          await StructureRepository().subjectsFor(track, year: 1, semester: 1);
      if (!mounted || track != _track) return;
      final current = _letter.subjects.text.trim();
      if (current.isNotEmpty && current != _suggestedSubjects.trim()) return;
      final text = units.map((u) => u.name).join('\n');
      _suggestedSubjects = text;
      setState(() => _letter.subjects.text = text);
    } catch (_) {
      // Not readable now: the subjects are typed.
    }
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
      await _suggestStartDate();
      await _suggestSubjects();
      if (mounted) await _suggest();
    } on AppFailure catch (e) {
      _error = e;
    }
    if (mounted) setState(() => _busy = false);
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
