// ignore_for_file: invalid_use_of_protected_member
part of 'bulk_placement_dialog.dart';

extension _BulkPlacementDialogStateSend on _BulkPlacementDialogState {
  void _send() {
    if (!_form.currentState!.validate()) return;
    final dates = Placement.dateError(_start.text, _end.text);
    final calendar = _calendar;
    final window = dates == null && calendar != null
        ? Placement.windowProblem(_start.text, _end.text, calendar)
        : null;
    if (dates != null || window != null) {
      setState(() => _error = dates ?? window);
      return;
    }
    Navigator.pop<Map<String, Object>>(context, {
      'hospital': _hospital.text.trim(),
      'activities': _activities.text.trim(),
      'experience': _experience.text.trim(),
      'startDate': _start.text,
      'endDate': _end.text,
    });
  }

  Widget _text(TextEditingController c, String label, String missing) =>
      TextFormField(
        controller: c,
        decoration: InputDecoration(labelText: label),
        textCapitalization: TextCapitalization.sentences,
        maxLength: Placement.maxText,
        minLines: 3,
        maxLines: 8,
        validator: (v) => (v ?? '').trim().isEmpty ? missing : null,
      );

  Widget _date(TextEditingController c, String label, {bool isEnd = false}) {
    final now = DateTime.now();
    final windows =
        _calendar == null ? <PlacementWindow>[] : Placement.windowsOf(_calendar!);
    return DateField(
      controller: c,
      label: label,
      initialDate: now,
      firstDate: windows.isEmpty
          ? DateTime(now.year - 5)
          : DateTime.parse(windows.first.start),
      lastDate: windows.isEmpty
          ? DateTime(now.year + 5, 12, 31)
          : DateTime.parse(windows.last.end),
      // The end cannot be chosen before the start.
      notBefore: isEnd ? () => DateTime.tryParse(_start.text) : null,
      checker: isEnd ? (v) => Placement.dateError(_start.text, v) : null,
      onPicked: () => setState(() {
        if (!isEnd && Placement.dateError(_start.text, _end.text) != null) {
          _end.clear();
        }
      }),
    );
  }
}
