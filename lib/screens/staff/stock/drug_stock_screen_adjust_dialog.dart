part of 'drug_stock_screen.dart';

class _AdjustDialogState extends State<_AdjustDialog> {
  final _amount = TextEditingController();
  final _reason = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  void _save() {
    final amount = int.tryParse(_amount.text.trim());
    final reason = _reason.text.trim();
    if (amount == null || amount < 1) {
      setState(() => _error = 'Enter how many (1 or more).');
      return;
    }
    if (widget.taking && amount > widget.item.quantity) {
      setState(() => _error =
          'Only ${widget.item.quantity} ${widget.item.unit} in stock.');
      return;
    }
    if (reason.isEmpty) {
      setState(() => _error = 'Say why: dispensed, expired, delivery...');
      return;
    }
    Navigator.pop(context, _AdjustForm(amount, reason));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('${widget.taking ? 'Take out' : 'Add'} ${widget.item.name}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _amount,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'How many ${widget.item.unit}',
              helperText: '${widget.item.quantity} in stock now',
            ),
          ),
          TextField(
            controller: _reason,
            maxLength: 200,
            decoration: const InputDecoration(labelText: 'Reason'),
          ),
          if (_error != null)
            Text(_error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
