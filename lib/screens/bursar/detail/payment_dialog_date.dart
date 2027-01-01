// ignore_for_file: invalid_use_of_protected_member

part of 'payment_dialog.dart';

extension _PaymentDialogDate on _PaymentDialogState {
  /// The day and time the student paid. Never later than now.
  Widget _paidAtTile() => ListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Date and time paid'),
        subtitle: Text(DateFormat('d MMM yyyy, HH:mm').format(_paidAt)),
        trailing: const AppIcon(AppIcons.spiralCalendar),
        onTap: _pickPaidAt,
      );

  Future<void> _pickPaidAt() async {
    final now = DateTime.now();
    final day = await showDatePicker(
      context: context,
      initialDate: _paidAt,
      firstDate: DateTime(now.year - 3),
      lastDate: now,
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_paidAt),
    );
    if (time == null || !mounted) return;
    var picked = DateTime(day.year, day.month, day.day, time.hour, time.minute);
    if (picked.isAfter(now)) picked = now;
    setState(() => _paidAt = picked);
  }
}
