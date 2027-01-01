part of 'application_dialogs.dart';

class _RejectApplicationDialogState extends State<RejectApplicationDialog> {
  final _reason = TextEditingController();
  bool _busy = false;
  AppFailure? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _reject() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.repository.reject(widget.application.id, _reason.text);
      if (mounted) Navigator.of(context).pop(true);
    } on AppFailure catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Reject ${widget.application.name}?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('They will see your reason and can correct and apply '
              'again.'),
          const SizedBox(height: 12),
          AppTextField(controller: _reason, label: 'Reason', error: _error),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.red),
          onPressed: _busy ? null : _reject,
          child: const Text('Reject'),
        ),
      ],
    );
  }
}
