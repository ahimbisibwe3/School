// ignore_for_file: invalid_use_of_protected_member
part of 'admin_students_screen.dart';

extension _StudentAdmissionFieldsSuggestNumber on _AdminStudentsScreenState {
  /// Puts the next free number under the prefix in the number field.
  Future<void> _suggestNumber() async {
    final prefix = _prefixController.text.trim();
    if (prefix.isEmpty) return;
    try {
      final existing = await _repository.numbersWithPrefix(prefix);
      // The prefix may have changed while waiting.
      if (!mounted || prefix != _prefixController.text.trim()) return;
      setState(() {
        _admissionNumberController.text =
            AdmissionNumberSuggester.suggest(prefix, existing);
      });
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  /// The set as typed: null if blank; throws if it is not a number from 1.
  num? _parseSet() {
    final text = _setController.text.trim();
    if (text.isEmpty) return null;
    final value = num.tryParse(text);
    if (value == null || value < 1 || value > 999) {
      throw const UnknownFailure('The set must be a number from 1 to 999.');
    }
    return value;
  }
}
