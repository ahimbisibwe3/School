part of 'admission.dart';

/// The admission letter. Letters sent through the letter stages carry the
/// class's fee lines and items to bring as the Bursar had them when it was
/// sent; older letters carry only the Registrar's free-text [requirements].
class AdmissionLetter {
  final String admissionNumber;
  final String semester;
  final String className;
  final String startDate;
  final List<String> subjects;
  final String requirements;
  final String schoolInfo;

  /// The semester tuition in whole UGX, or null on a letter with no fee table.
  final int? tuitionTotal;
  final List<FeeLine> tuitionLines;
  final List<CircularRequirement> requirementItems;

  const AdmissionLetter({
    required this.admissionNumber,
    required this.semester,
    required this.className,
    required this.startDate,
    required this.subjects,
    required this.requirements,
    required this.schoolInfo,
    this.tuitionTotal,
    this.tuitionLines = const [],
    this.requirementItems = const [],
  });

  /// The fee lines to show: those sent, or one "Tuition" line when only the
  /// total was.
  List<FeeLine> get shownTuitionLines => tuitionLines.isNotEmpty
      ? tuitionLines
      : [if (tuitionTotal != null) FeeLine(name: 'Tuition', amount: tuitionTotal!)];

  factory AdmissionLetter.fromJson(Map<String, dynamic> data) {
    final tuition = data['tuition'];
    final lines = tuition is Map ? tuition['lines'] : null;
    final total = tuition is Map ? tuition['total'] : null;
    return AdmissionLetter(
        admissionNumber: data['admissionNumber'] as String? ?? '',
        semester: data['semester'] as String? ?? '',
        className: data['className'] as String? ?? '',
        startDate: data['startDate'] as String? ?? '',
        subjects: ((data['subjects'] as List?) ?? const []).cast<String>(),
        requirements: data['requirements'] as String? ?? '',
        schoolInfo: data['schoolInfo'] as String? ?? '',
        tuitionTotal: total is num ? total.toInt() : null,
        tuitionLines: [
          for (final l in lines as List? ?? const [])
            FeeLine.fromMap(Map<String, dynamic>.from(l as Map)),
        ],
        requirementItems: [
          for (final r in data['requirementItems'] as List? ?? const [])
            CircularRequirement.fromMap(Map<String, dynamic>.from(r as Map)),
        ],
      );
  }
}
