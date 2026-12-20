part of 'bursar_bulk_tuition_screen.dart';

extension _BursarBulkTuitionActionsConfirm on _BursarBulkTuitionScreenState {
  Future<bool> _confirm(
    int total,
    List<StudentFee> changing,
    int tuition,
  ) async {
    final owing = changing.where((r) => tuition > r.paid).length;
    final answer = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change class tuition?'),
        content: Text(
          '${changing.length} of $total records will change to '
          '${formatUgx(tuition)}. Afterwards $owing of them will have a '
          'balance to pay.\n\nThis replaces any different amount set for a '
          'single student.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Change'),
          ),
        ],
      ),
    );
    return answer ?? false;
  }
}
