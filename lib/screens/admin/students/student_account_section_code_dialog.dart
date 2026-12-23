part of 'student_account_section.dart';

/// The activation code (shown once) and the ways to send the admission-form
/// link: the phone's own SMS app with the student's number and the message
/// filled in (the Registrar taps Send), or on a PC a QR that opens the same
/// message on the Registrar's phone. The code is not in the message: it is on
/// the form behind the single-use link.
class _ActivationCodeDialog extends StatefulWidget {
  final String admissionNumber;
  final ActivationIssued issued;
  const _ActivationCodeDialog(this.admissionNumber, this.issued);

  @override
  State<_ActivationCodeDialog> createState() => _ActivationCodeDialogState();
}

class _ActivationCodeDialogState extends State<_ActivationCodeDialog> {
  bool _qr = false;
  late String _phone = widget.issued.phone.trim();
  final _phoneField = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _phoneField.dispose();
    super.dispose();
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

  String get _message =>
      'CONFIGSCH: download your admission form here: ${widget.issued.link} '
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

  @override
  Widget build(BuildContext context) {
    final issued = widget.issued;
    final until = issued.expiresAt.toLocal();
    final time = TimeOfDay.fromDateTime(until).format(context);
    final hasPhone = _phone.isNotEmpty;
    return AlertDialog(
      title: const Text('Activation code'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Admission number: ${widget.admissionNumber}'),
            const SizedBox(height: 12),
            Center(
              child: SelectableText(
                _grouped,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 3,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Shown once. It works once and expires on '
              '${until.day}/${until.month}/${until.year} at $time. The student '
              'gets it on their admission form, through the link sent to their phone.',
            ),
            const SizedBox(height: 12),
            if (!hasPhone) ...[
              const Text(
                'No phone number is on file for this student. Enter it to '
                'save it to their contacts and send the link.',
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _phoneField,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Student phone'),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _saving ? null : _savePhone,
                child: Text(_saving ? 'Saving…' : 'Save phone'),
              ),
            ] else ...[
              Text('Send the link to $_phone'),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _send,
                icon: const Icon(Icons.sms_outlined),
                label: Text(Platform.isWindows ? 'Show QR' : 'Send by SMS'),
              ),
              if (_qr) ...[
                const SizedBox(height: 12),
                Center(
                  child: QrImageView(
                    data: _sms.toString(),
                    size: 220,
                    backgroundColor: Colors.white,
                  ),
                ),
                const Text(
                  'Scan with your phone. The messages app opens with the '
                  'student\u2019s number and the message ready: tap Send.',
                ),
              ],
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Clipboard.setData(ClipboardData(text: issued.code)),
          child: const Text('Copy code'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
