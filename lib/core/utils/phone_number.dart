/// Shortest and longest phone number the staff record accepts (rules agree).
const int phoneMinLength = 5;
const int phoneMaxLength = 15;

/// Form validator for a staff phone number. Null means it is acceptable.
String? validatePhone(String? value) {
  final v = (value ?? '').trim();
  if (v.length < phoneMinLength) return 'Enter a phone number';
  if (v.length > phoneMaxLength) return 'At most $phoneMaxLength characters';
  return null;
}
