part of 'intake_dialogs.dart';

class _IntakeLabelDialogState extends State<_IntakeLabelDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final label = Intake.normalizeLabel(_controller.text);
    if (label == null) {
      setState(() => _error = 'Use 2 to 20 letters, digits or dashes, '
          'for example JULY26.');
      return;
    }
    Navigator.of(context).pop(label);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New intake'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.characters,
        decoration: InputDecoration(
          labelText: 'Intake label',
          hintText: 'JULY26',
          errorText: _error,
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Open intake')),
      ],
    );
  }
}
