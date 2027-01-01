part of 'bursar_students_screen.dart';

// ignore_for_file: invalid_use_of_protected_member

extension _BursarControlsMore on _BursarStudentsScreenState {
  /// Minimum and maximum balance; a negative balance is an overpayment.
  Future<void> _askRange(BuildContext context) async {
    final low = TextEditingController(text: _range.min?.toString() ?? '');
    final high = TextEditingController(text: _range.max?.toString() ?? '');
    final result = await showDialog<BalanceRange>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Balance range'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: low,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              decoration: const InputDecoration(
                labelText: 'From (UGX, leave empty for any)',
              ),
            ),
            TextField(
              controller: high,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              decoration: const InputDecoration(
                labelText: 'To (UGX, leave empty for any)',
                helperText: 'Below 0 means paid more than the tuition.',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, BalanceRange.any),
            child: const Text('Clear'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              dialog,
              BalanceRange(
                min: parseUgx(low.text, allowNegative: true),
                max: parseUgx(high.text, allowNegative: true),
              ),
            ),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    low.dispose();
    high.dispose();
    if (result != null && mounted) setState(() => _range = result);
  }
}
