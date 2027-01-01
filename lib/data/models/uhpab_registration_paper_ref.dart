part of 'uhpab_registration.dart';

/// A paper the student could be registered for.
class PaperRef {
  final String id;
  final String name;
  final int year;
  final int semester;

  const PaperRef({
    required this.id,
    required this.name,
    required this.year,
    required this.semester,
  });
}

/// One paper UHPAB has registered the student for.
class RegisteredPaper {
  final String subjectId;
  final String subjectName;
  final int year;
  final int semester;

  /// A carried retake rather than a paper of the student's own class.
  final bool retake;

  const RegisteredPaper({
    required this.subjectId,
    required this.subjectName,
    required this.year,
    required this.semester,
    required this.retake,
  });

  factory RegisteredPaper.fromMap(String subjectId, Map data) =>
      RegisteredPaper(
        subjectId: subjectId,
        subjectName: data['subjectName'] as String,
        year: (data['year'] as num).toInt(),
        semester: (data['semester'] as num).toInt(),
        retake: data['retake'] == true,
      );

  Map<String, Object> toMap() => {
        'subjectName': subjectName,
        'year': year,
        'semester': semester,
        'retake': retake,
      };
}
