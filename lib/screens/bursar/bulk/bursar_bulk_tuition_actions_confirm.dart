part of 'bursar_bulk_tuition_screen.dart';

extension _BursarBulkTuitionActionsConfirm on _BursarBulkTuitionScreenState {
  /// The reason the Bursar typed (possibly empty) if they confirm, else null.
  Future<String?> _confirm(
    int total,
    List<StudentFee> changing,
    int tuition,
  ) async {
    final owing = changing.where((r) => tuition > r.paid).length;
    final overpaid = changing.where((r) => r.paid > tuition).length;
    final reason = TextEditingController();
    final answer = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change class tuition?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${changing.length} of $total records will change to '
              '${formatUgx(tuition)}. Afterwards $owing of them will have a '
              'balance to pay.'
              '${overpaid == 0 ? '' : ' $overpaid will have paid more than the '
                  'new tuition.'}\n\nThis replaces any different amount set '
              'for a single student.',
            ),
            const SizedBox(height: 12),
            AppTextField(
              controller: reason,
              label: 'Reason (kept in each student\u2019s tuition history)',
            ),
          ],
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
    final text = reason.text;
    reason.dispose();
    return answer == true ? text : null;
  }
}
