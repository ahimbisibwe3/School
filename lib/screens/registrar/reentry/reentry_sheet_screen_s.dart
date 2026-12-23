// ignore_for_file: invalid_use_of_protected_member
part of 'reentry_sheet_screen.dart';

extension _ReentrySheetScreenStateS on _ReentrySheetScreenState {
  StudentRecord get _s => widget.student;

  ReentryKind get _kind => ReentryKind.forStatus(_s.status)!;

  Future<void> _load() async {
    try {
      final intakes = await IntakeRepository().watchAll().first;
      String? reason;
      if (_kind == ReentryKind.pushback) {
        reason = await _repository.latestLoggedReason(_s.personKey, 'pushback');
      }
      if (!mounted) return;
      final status = ReentryRules.statusOf(_s, intakes);
      setState(() {
        _intakes = intakes;
        _intake = status.intake?.id;
        final held = ReentryRules.suggestClass(from: _s, peers: const []);
        _year = held.year;
        _semester = held.semester;
        _classNote = 'Suggested from where this record was held.';
        _reason.text = reason ??
            (_kind == ReentryKind.pushback
                ? 'Pushed back.'
                : _s.leaveReason ?? 'Returned from leave.');
        final current = _s.setNumber;
        if (_kind == ReentryKind.pushback && current != null) {
          _set.text = Intake.formatSet(ReentryRules.nextSet(current));
        }
      });
      await _suggestNumber();
    } on Object {
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  /// A moment after the set changes, suggests the class the junior set's
  /// students are in now, unless the Registrar has already chosen one.
  void _scheduleClassSuggestion() {
    if (_classTouched) return;
    _classTimer?.cancel();
    _classTimer = Timer(const Duration(milliseconds: 400), _suggestClass);
  }

  Future<void> _suggestClass() async {
    final typed = num.tryParse(_set.text.trim());
    if (typed == null || typed < 1 || _classTouched) return;
    final junior = ReentryRules.juniorSetOf(typed);
    try {
      final peers = await StudentRepository().inSet(junior);
      if (!mounted || _classTouched) return;
      final now = num.tryParse(_set.text.trim());
      if (now == null || ReentryRules.juniorSetOf(now) != junior) return;
      final pick = ReentryRules.suggestClass(from: _s, peers: peers);
      setState(() {
        _year = pick.year;
        _semester = pick.semester;
        _classNote = pick.fromPeers
            ? 'Suggested from the active students of Set $junior.'
            : 'Suggested from where this record was held.';
      });
    } on AppFailure {
      // The class stays as it is; the Registrar can still choose it.
    }
  }

  /// The next free number for the chosen intake and track.
  Future<void> _suggestNumber() async {
    final intake = _intake;
    if (intake == null) return;
    final prefix = AdmissionNumberSuggester.prefixFor(
      intake: intake,
      track: _s.programType,
    );
    try {
      final existing = await StudentRepository().numbersWithPrefix(prefix);
      if (mounted && _intake == intake) {
        setState(() => _number.text =
            AdmissionNumberSuggester.suggest(prefix, existing));
      }
    } on AppFailure {
      // The Registrar can still type the number.
    }
  }
}
