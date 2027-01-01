// ignore_for_file: invalid_use_of_protected_member
part of 'student_set_dialog.dart';

extension _SetAndHtinDialogStateSubmit on _SetAndHtinDialogState {
  void _submit() {
    final setText = _set.text.trim();
    final set = setText.isEmpty ? null : num.tryParse(setText);
    if (setText.isNotEmpty && (set == null || set < 1 || set > 999)) {
      setState(() => _error = 'The set must be a number from 1 to 999.');
      return;
    }
    var htin = _htin.text.trim().toUpperCase();
    // Only the suggested front, no serial typed yet: nothing to save.
    if (htin == widget.htinPrefix) htin = '';
    if (htin.isNotEmpty && (htin.length < 3 || htin.length > 30)) {
      setState(() => _error = 'The HTIN is 3 to 30 characters.');
      return;
    }
    final programme = _programme.text.trim().toUpperCase();
    Navigator.of(context).pop((
      setNumber: set,
      htin: htin,
      programmeCode: programme.isEmpty ? null : programme,
    ));
  }
}
