part of 'student_entry.dart';

/// The series a set belongs to. A set number repeats across series (set 7
/// Certificate is not set 7 Diploma Extension), and a set holds one class per
/// course (Midwifery and Nursing).
enum ProgramSeries {
  certificate('Certificate'),
  diplomaDirect('Diploma Direct Entry'),
  diplomaExtension('Diploma Extension');

  final String label;
  const ProgramSeries(this.label);

  static ProgramSeries of(ProgramType type) {
    switch (type) {
      case ProgramType.certificateMidwifery:
      case ProgramType.certificateNursing:
        return ProgramSeries.certificate;
      case ProgramType.diplomaDirectMidwifery:
      case ProgramType.diplomaDirectNursing:
        return ProgramSeries.diplomaDirect;
      case ProgramType.diplomaExtensionMidwifery:
      case ProgramType.diplomaExtensionNursing:
        return ProgramSeries.diplomaExtension;
    }
  }
}
