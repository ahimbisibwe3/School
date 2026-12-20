// ignore_for_file: invalid_use_of_protected_member
part of 'student_number_format_screen.dart';

extension _NumberFormatSave on _StudentNumberFormatScreenState {
  List<Widget> _trialAndSave(BuildContext context) {
    return [
      TextField(
        controller: _sample,
        textCapitalization: TextCapitalization.characters,
        autocorrect: false,
        onChanged: (_) => setState(() {}),
        decoration: const InputDecoration(
          labelText: 'Try a student number (not saved)',
        ),
      ),
      if (_sample.text.trim().isNotEmpty)
        Text(
          StudentNumber.errorFor(_sample.text, _typed) == null
              ? 'Accepted'
              : 'Not accepted',
        ),
      if (_error != null) AppInlineError(failure: _error!),
      if (_note != null) Text(_note!),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: _busy ? null : _save,
        child: const Text('Save'),
      ),
      if (_saved.isNotEmpty &&
          StaffAccess.of(context).canDeleteStudentNumberFormat)
        OutlinedButton(
          onPressed: _busy ? null : _delete,
          child: const Text('Delete format'),
        ),
    ];
  }
}
