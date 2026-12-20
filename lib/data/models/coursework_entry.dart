part of 'coursework.dart';

/// One student's coursework in one course unit, as the Registrar holds it.
class CourseworkEntry {
  final String studentNumber;
  final String subjectId;
  final String subjectName;
  final String programType;
  final int year;
  final int semester;
  final CourseworkMarks marks;

  /// The student can see a version of this result.
  final bool published;

  /// Saved since it was published, so the student still sees the old marks.
  final bool pendingChanges;

  const CourseworkEntry({
    required this.studentNumber,
    required this.subjectId,
    required this.subjectName,
    required this.programType,
    required this.year,
    required this.semester,
    required this.marks,
    this.published = false,
    this.pendingChanges = false,
  });

  factory CourseworkEntry.fromMap(Map<String, dynamic> data) =>
      CourseworkEntry(
        studentNumber: data['studentNumber'] as String,
        subjectId: data['subjectId'] as String,
        subjectName: data['subjectName'] as String,
        programType: data['programType'] as String,
        year: data['year'] as int,
        semester: data['semester'] as int,
        marks: CourseworkMarks.fromMap(data['marks']),
        published: data['published'] == true,
        pendingChanges: data['pendingChanges'] == true,
      );

  /// The reverse of [CourseworkEntry.fromMap].
  Map<String, Object> toMap() => {
        'studentNumber': studentNumber,
        'subjectId': subjectId,
        'subjectName': subjectName,
        'programType': programType,
        'year': year,
        'semester': semester,
        'marks': marks.values,
        'published': published,
        'pendingChanges': pendingChanges,
      };

  CourseworkEntry copyWith({
    CourseworkMarks? marks,
    bool? published,
    bool? pendingChanges,
  }) =>
      CourseworkEntry(
        studentNumber: studentNumber,
        subjectId: subjectId,
        subjectName: subjectName,
        programType: programType,
        year: year,
        semester: semester,
        marks: marks ?? this.marks,
        published: published ?? this.published,
        pendingChanges: pendingChanges ?? this.pendingChanges,
      );

  String get statusLabel => !published
      ? 'Draft'
      : pendingChanges
          ? 'Published, changes not yet published'
          : 'Published';
}
