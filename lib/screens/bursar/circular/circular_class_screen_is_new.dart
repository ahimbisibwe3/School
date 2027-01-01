// ignore_for_file: invalid_use_of_protected_member
part of 'circular_class_screen.dart';

extension _CircularClassScreenStateIsNew on _CircularClassScreenState {
  bool get _isNew => widget.args.block == null;

  bool get _canEdit => widget.args.editable && !_busy;

  /// A new block starts at the first class the Registrar has students in
  /// that has no block in this circular yet. The Bursar may pick another.
  Future<void> _suggestClass() async {
    final enrolled = context.read<EnrolledStudentsProvider>();
    try {
      final students =
          await enrolled.watch().first.timeout(const Duration(seconds: 4));
      final next = nextClassWithoutBlock(students, widget.args.all);
      if (next == null || !mounted || _type != null) return;
      setState(() {
        _type = next.type;
        _year = next.year;
        _semester = next.semester;
        _draft.label.text =
            CircularClass.defaultLabel(next.type, next.year, next.semester);
        _pickerGen++;
      });
    } catch (_) {
      // The students cannot be read now: the Bursar picks the class.
    }
  }

  /// A new class block starts with "Clear the rest by" set to the end of the
  /// semester. Both it and the dates stay editable.
  Future<void> _suggestDates() async {
    try {
      final calendar = await SemesterCalendarRepository()
          .watch()
          .first
          .timeout(const Duration(seconds: 4));
      final dates = circularSemesterDates(calendar, DateTime.now());
      if (dates == null || !mounted) return;
      setState(() {
        _semesterStart = dates.start;
        if (_isNew && _draft.clearBy.text.trim().isEmpty) {
          _draft.clearBy.text = circularDay(dates.end);
        }
      });
    } catch (_) {
      // No calendar, or not readable now: the boxes stay as they are.
    }
  }
}
