// ignore_for_file: invalid_use_of_protected_member
part of 'student_suspend_dialog.dart';

extension _SuspendDialogStateDaysChanged on _SuspendDialogState {
  /// Until the Registrar picks a date by hand, it follows the days typed.
  void _daysChanged(String value) {
    if (_datePicked) return;
    final n = int.tryParse(value.trim());
    setState(() {
      _returnDate = n == null || n < 1 || n > Suspension.maxDays
          ? null
          : Suspension.returnOn(DateTime.now(), n);
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _returnDate ?? today.add(const Duration(days: 1)),
      firstDate: today.add(const Duration(days: 1)),
      lastDate: today.add(const Duration(days: Suspension.maxDays)),
    );
    if (picked == null) return;
    setState(() {
      _returnDate = picked;
      _datePicked = true;
    });
  }

  void _save() {
    final days = int.tryParse(_days.text.trim());
    final date = _returnDate == null ? '' : Suspension.dateKey(_returnDate!);
    final problem = Suspension.check(
      reason: _reason.text,
      days: days,
      returnDate: date,
      accompaniedBy: _who.text,
      bring: _bring.text,
    );
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    Navigator.of(context).pop(
      Suspension(
        reason: _reason.text.trim(),
        days: days!,
        returnDate: date,
        accompaniedBy: _who.text.trim(),
        bring: _bring.text.trim(),
      ),
    );
  }
}
