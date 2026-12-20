import '../../core/constants/academic_structure.dart';

/// The numbered series a set belongs to. Nursing and midwifery share one
/// certificate series; Diploma Direct and Diploma Extension each have their
/// own.
enum SetSeries {
  certificate('Certificate'),
  diplomaDirect('Diploma Direct Entry'),
  diplomaExtension('Diploma Extension');

  final String label;
  const SetSeries(this.label);

  static SetSeries of(ProgramType track) {
    switch (track) {
      case ProgramType.certificateMidwifery:
      case ProgramType.certificateNursing:
        return SetSeries.certificate;
      case ProgramType.diplomaDirectMidwifery:
      case ProgramType.diplomaDirectNursing:
        return SetSeries.diplomaDirect;
      case ProgramType.diplomaExtensionMidwifery:
      case ProgramType.diplomaExtensionNursing:
        return SetSeries.diplomaExtension;
    }
  }
}

/// One admission intake (`intakes/{label}`), e.g. `JULY26`. Admission can be
/// closed and reopened by the Registrar, until UHPAB has verified the intake;
/// after that it stays closed (the rules enforce this too).
class Intake {
  final String id;
  final String label;
  final bool admissionOpen;
  final bool uhpabVerified;

  /// The set number each series gives this intake, as typed by the Registrar.
  final Map<SetSeries, num> sets;

  const Intake({
    required this.id,
    required this.label,
    required this.admissionOpen,
    required this.uhpabVerified,
    this.sets = const {},
  });

  /// A verified intake cannot be reopened.
  bool get canReopen => !uhpabVerified;

  /// Students may be admitted only while admission is open.
  bool get isAdmitting => admissionOpen && !uhpabVerified;

  /// This intake's set for [track]'s series; null if not typed yet.
  num? setFor(ProgramType track) => sets[SetSeries.of(track)];

  /// A set number as shown: `15`, or `15.5` after a pushback.
  static String formatSet(num value) =>
      value == value.roundToDouble() ? value.toInt().toString() : '$value';

  /// The label as stored: upper case, no spaces. Null if it is not usable as
  /// an intake ID (the rules want 2 to 20 letters, digits or dashes).
  static String? normalizeLabel(String input) {
    final value = input.trim().toUpperCase().replaceAll(' ', '');
    return RegExp(r'^[A-Z0-9][A-Z0-9-]{1,19}$').hasMatch(value) ? value : null;
  }

  factory Intake.fromMap(String id, Map<String, dynamic> data) {
    final raw = data['sets'];
    final sets = <SetSeries, num>{};
    if (raw is Map) {
      for (final series in SetSeries.values) {
        final value = raw[series.name];
        if (value is num) sets[series] = value;
      }
    }
    return Intake(
      id: id,
      label: data['label'] as String? ?? id,
      admissionOpen: data['admissionOpen'] as bool? ?? false,
      uhpabVerified: data['uhpabVerified'] as bool? ?? false,
      sets: sets,
    );
  }
}
