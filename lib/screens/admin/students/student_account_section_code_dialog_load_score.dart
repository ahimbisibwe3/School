// ignore_for_file: invalid_use_of_protected_member
part of 'student_account_section.dart';

extension _ActivationCodeDialogStateLoadScore on _ActivationCodeDialogState {
  /// The recorded interview result goes in the message whoever opens this.
  Future<void> _loadScore() async {
    try {
      final found = await StudentInterviewRepository()
          .load(AdmissionNumber.bioKey(widget.admissionNumber));
      if (mounted && found != null) setState(() => _score = found.score);
    } on AppFailure {
      // The message goes without the result; the Registrar can still send it.
    }
  }

  /// No phone on file: the Registrar types it here and it is saved to the
  /// student's contacts (recorded like any contact change), so the code does
  /// not have to be thrown away to add it.
  Future<void> _savePhone() async {
    final value = _phoneField.text.trim();
    final messenger = ScaffoldMessenger.of(context);
    if (value.length < 7) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Enter a valid phone number.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final contacts = StudentContactRepository();
      final key = AdmissionNumber.bioKey(widget.admissionNumber);
      final before = await contacts.load(key);
      await contacts.save(
        key,
        StudentContact(
          phone: value,
          email: before.email,
          guardianPhone: before.guardianPhone,
        ),
        office: Office.registrar,
      );
      if (mounted) setState(() => _phone = value);
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String get _grouped =>
      '${widget.issued.code.substring(0, 4)}-${widget.issued.code.substring(4)}';

  String get _intro {
    final score = _score;
    return score == null
        ? 'CONFIGSCH: Your admission is ready.'
        : 'CONFIGSCH: Congratulations! You passed your interview with '
            '${StudentInterview.scoreText(score)}. Thank you for attending.';
  }

  String get _message => '$_intro\n\n'
      'Download your admission form and activate your account here:\n'
      '${widget.issued.link}\n'
      'Valid 24 hours.';

  Uri get _sms =>
      Uri.parse('sms:$_phone?body=${Uri.encodeComponent(_message)}');

  Future<void> _send() async {
    final messenger = ScaffoldMessenger.of(context);
    if (Platform.isWindows) {
      setState(() => _qr = true);
      return;
    }
    final opened = await launchUrl(_sms);
    if (!opened) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not open the messages app.')),
      );
    }
  }
}
