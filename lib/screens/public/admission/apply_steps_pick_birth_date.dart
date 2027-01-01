// ignore_for_file: invalid_use_of_protected_member
part of 'apply_screen.dart';

extension _ApplyFirstStepsPickBirthDate on _ApplyScreenState {
  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final latest = DateTime(now.year - kApplicantMinAge, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _form.dateOfBirth ?? latest,
      firstDate: DateTime(now.year - kApplicantMaxAge, now.month, now.day),
      lastDate: latest,
      initialDatePickerMode: DatePickerMode.year,
    );
    if (picked != null && mounted) {
      setState(() => _form.dateOfBirth = picked);
    }
  }
}
