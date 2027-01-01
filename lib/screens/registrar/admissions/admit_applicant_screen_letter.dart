// ignore_for_file: invalid_use_of_protected_member
part of 'admit_applicant_screen.dart';

extension _AdmitApplicantScreenStateLetter on _AdmitApplicantScreenState {
  /// The class the Bursar set up for the programme in year 1 semester 1.
  Future<void> _loadSetup() async {
    final track = _track;
    if (track == null) return;
    try {
      final setup = await FeeRepository().savedClassSetup(track, 1, 1);
      if (mounted && track == _track) {
        setState(() {
          _setup = setup;
          _setupLoaded = true;
        });
      }
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  String _letterStatusText() => switch (_letterStatus) {
        'draft' => 'Letter saved as a draft. Submit it for review.',
        'awaiting_review' => _setup?.autoConfirm == true
            ? 'Letter submitted. This class needs no Bursar confirmation: '
                'you can admit now.'
            : 'Letter submitted. Waiting for the Bursar to confirm it.',
        'confirmed' => 'The Bursar has confirmed the letter. You can admit now.',
        'sent' => 'The letter has been sent.',
        _ => 'The letter has not been submitted yet. The Bursar\u2019s fees and '
            'requirements below go in it.',
      };

  /// Saves the letter's own details and puts the letter up for review. The
  /// tuition and requirements are not sent: the Worker takes them from the
  /// class, so the draft follows the Bursar's latest values.
  Future<void> _submitLetter() async {
    final track = _track;
    final read = _letter.read();
    final details = read.offer;
    if (track == null || details == null) {
      setState(() => _error = UnknownFailure(
            read.problem ?? 'Choose the programme.',
          ));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _api.saveLetter(
        widget.record.id,
        track: track.name,
        details: {...details}..remove('requirements'),
      );
      await _api.submitLetter(widget.record.id);
      if (!mounted) return;
      setState(() => _letterStatus = 'awaiting_review');
      messenger.showSnackBar(
        const SnackBar(content: Text('Letter submitted for review.')),
      );
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
