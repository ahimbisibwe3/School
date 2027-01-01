/// The HTIN UHPAB gives a student looks like `JUL27/U151/DNE/001`: the intake
/// (month and year), the school's UHPAB code, the programme code, then the
/// serial UHPAB gives. UHPAB issues it; the app only suggests the front so the
/// Registrar types the serial. Nothing here is fixed to one school or
/// programme.
library;

/// `JULY27` becomes `JUL27`; null when the label holds no month and year.
String? htinIntake(String? label) {
  final match = RegExp(r'^([A-Z]{3})[A-Z]*-?(\d{2})$')
      .firstMatch((label ?? '').trim().toUpperCase().replaceAll(' ', ''));
  return match == null ? null : '${match[1]}${match[2]}';
}

/// `JUL27/U151/DNE/`, or null while the intake, the school's UHPAB code or the
/// programme code is not known.
String? htinPrefix({
  required String? intakeLabel,
  required String? schoolCode,
  required String? programmeCode,
}) {
  final intake = htinIntake(intakeLabel);
  final school = (schoolCode ?? '').trim().toUpperCase();
  final programme = (programmeCode ?? '').trim().toUpperCase();
  if (intake == null || school.isEmpty || programme.isEmpty) return null;
  return '$intake/$school/$programme/';
}
