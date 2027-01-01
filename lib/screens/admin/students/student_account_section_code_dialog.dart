part of 'student_account_section.dart';

class _ActivationCodeDialogState extends State<_ActivationCodeDialog> {
  bool _qr = false;
  late String _phone = widget.issued.phone.trim();
  final _phoneField = TextEditingController();
  bool _saving = false;
  late num? _score = widget.interviewScore;

  @override
  void initState() {
    super.initState();
    if (_score == null) _loadScore();
  }

  @override
  void dispose() {
    _phoneField.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final issued = widget.issued;
    final until = issued.expiresAt.toLocal();
    final time = TimeOfDay.fromDateTime(until).format(context);
    final hasPhone = _phone.isNotEmpty;
    return AlertDialog(
      title: const Text('Student link'),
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
              Text('Send to $_phone'),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(color: Theme.of(context).dividerColor),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SelectableText(_message),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _send,
                icon: const AppIcon(AppIcons.sms),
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
