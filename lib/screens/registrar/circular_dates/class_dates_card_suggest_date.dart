// ignore_for_file: invalid_use_of_protected_member
part of 'class_dates_card.dart';

extension _ClassDatesCardStateSuggestDate on _ClassDatesCardState {
  /// A class with no reporting date yet starts at the next semester start on
  /// the calendar. It is saved only when the Registrar saves, and can be changed.
  Future<void> _suggestDate() async {
    try {
      final calendar = await SemesterCalendarRepository()
          .watch()
          .first
          .timeout(const Duration(seconds: 4));
      final start = upcomingSemesterStart(calendar, DateTime.now());
      if (start != null && mounted && _date.isEmpty) {
        setState(() => _date = SemesterEnd.format(start));
      }
    } catch (_) {
      // No calendar yet: the date is chosen by hand.
    }
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final first = DateTime(now.year - 1);
    final last = DateTime(now.year + 5);
    var initial = DateTime.tryParse(_date) ?? now;
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = last;
    final day = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
    );
    if (day != null) {
      setState(() => _date = '${day.year}-${_two(day.month)}-${_two(day.day)}');
    }
  }

  Future<void> _pickTime() async {
    final parts = _time.split(':');
    final time = await showTimePicker(
      context: context,
      initialTime: parts.length == 2
          ? TimeOfDay(
              hour: int.tryParse(parts[0]) ?? 17,
              minute: int.tryParse(parts[1]) ?? 0,
            )
          : const TimeOfDay(hour: 17, minute: 0),
    );
    if (time != null) {
      setState(() => _time = '${_two(time.hour)}:${_two(time.minute)}');
    }
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    final saved = await circularAction(
      context,
      () => widget.repository.saveDates(
        widget.semester,
        widget.block.classKey,
        CircularDates(
          reportingDate: _date,
          reportingTime: _time,
          note: _note.text,
        ),
      ),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    // Saved, or sent to the Registrar for approval: leave, as other forms do.
    if (saved) Navigator.of(context).maybePop();
  }
}
