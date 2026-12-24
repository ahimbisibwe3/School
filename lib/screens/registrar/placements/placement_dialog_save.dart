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
    return DateField(
      controller: controller,
      label: label,
      initialDate: now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 5, 12, 31),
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
}
