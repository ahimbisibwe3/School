/// Admission numbers: 3 to 30 letters and digits, which may include / . or -.
/// The shape within a class comes from its own numbers (see
/// AdmissionNumberSuggester). Stored as `admissionNumber`.
class AdmissionNumber {
  AdmissionNumber._();

  /// Upper case with no surrounding spaces.
  static String normalize(String input) => input.trim().toUpperCase();

  /// Required of every number; rules match.
  static final RegExp _wellFormed = RegExp(r'^[A-Z0-9][A-Z0-9/.\-]{2,29}$');

  static String? basicError(String input) {
    final value = normalize(input);
    if (value.isEmpty) return 'Please enter the admission number.';
    if (!_wellFormed.hasMatch(value)) {
      return 'An admission number is 3 to 30 letters and digits, which may '
          'include / . or - but no spaces.';
    }
    return null;
  }

  /// Bio doc id; payment codes have no `_`, so no clashes.
  static String bioKey(String number) => number.contains('/')
      ? number.replaceAll('/', '_')
      : 'N_$number';
}
