// ignore_for_file: invalid_use_of_protected_member
part of 'placement_dialog.dart';

extension _PlacementDialogStateSave on _PlacementDialogState {
  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final dates = Placement.dateError(_start.text, _end.text);
    if (dates != null) {
      setState(() => _error = CourseworkFailure(dates));
      return;
    }
    final calendar = _calendar;
    final window = calendar == null
        ? null
        : Placement.windowProblem(_start.text, _end.text, calendar);
    if (window != null) {
      setState(() => _error = CourseworkFailure(window));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.repository.save(
        widget.admissionNumber,
        Placement(
          id: _id,
          hospital: _hospital.text.trim(),
          activities: _activities.text.trim(),
          experience: _experience.text.trim(),
          startDate: _start.text,
          endDate: _end.text,
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } on AppFailure catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e;
        });
      }
    }
  }

  Widget _text(
    TextEditingController controller,
    String label,
    String missing,
  ) =>
      TextFormField(
        controller: controller,
        decoration: InputDecoration(labelText: label),
        textCapitalization: TextCapitalization.sentences,
        maxLength: Placement.maxText,
        minLines: 3,
        maxLines: 8,
        validator: (v) => (v ?? '').trim().isEmpty ? missing : null,
      );

  Widget _dateField(
    TextEditingController controller,
    String label, {
    bool isEnd = false,
  }) {
    final now = DateTime.now();
    // The calendar offers only the semesters, from the first start to the last
    // end; Save says which of the two the placement must be in.
    final windows =
        _calendar == null ? <PlacementWindow>[] : Placement.windowsOf(_calendar!);
    return DateField(
      controller: controller,
      label: label,
      initialDate: now,
      firstDate: windows.isEmpty
          ? DateTime(now.year - 5)
          : DateTime.parse(windows.first.start),
      lastDate: windows.isEmpty
          ? DateTime(now.year + 5, 12, 31)
          : DateTime.parse(windows.last.end),
      // The end date cannot be chosen before the start date.
      notBefore: isEnd ? () => DateTime.tryParse(_start.text) : null,
      checker: isEnd ? (v) => Placement.dateError(_start.text, v) : null,
      onPicked: () => setState(() {
        // A new start after the end leaves the end to be chosen again.
        if (!isEnd && Placement.dateError(_start.text, _end.text) != null) {
          _end.clear();
        }
      }),
    );
  }

  /// Which dates are open, so the Registrar sees the limits before picking.
  Widget _semesterNote() {
    final calendar = _calendar;
    if (calendar == null) return const SizedBox.shrink();
    final windows = Placement.windowsOf(calendar);
    final text = windows.isEmpty
        ? 'The semester dates are not set. Set them in the Semester calendar '
            'before placing students.'
        : 'A placement must lie inside one semester: '
            '${windows.map((w) => '${w.name} ${w.start} to ${w.end}').join(', ')}.';
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(text, style: Theme.of(context).textTheme.bodySmall),
    );
  }
}
