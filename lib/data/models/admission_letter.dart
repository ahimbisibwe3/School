part of 'admission.dart';

/// The admission letter: what the Registrar entered when admitting.
class AdmissionLetter {
  final String admissionNumber;
  final String semester;
  final String className;
  final String startDate;
  final List<String> subjects;
  final String requirements;
  final String schoolInfo;

  const AdmissionLetter({
    required this.admissionNumber,
    required this.semester,
    required this.className,
    required this.startDate,
    required this.subjects,
    required this.requirements,
    required this.schoolInfo,
  });

  factory AdmissionLetter.fromJson(Map<String, dynamic> data) =>
      AdmissionLetter(
        admissionNumber: data['admissionNumber'] as String? ?? '',
        semester: data['semester'] as String? ?? '',
        className: data['className'] as String? ?? '',
        startDate: data['startDate'] as String? ?? '',
        subjects: ((data['subjects'] as List?) ?? const []).cast<String>(),
        requirements: data['requirements'] as String? ?? '',
        schoolInfo: data['schoolInfo'] as String? ?? '',
      );
}
