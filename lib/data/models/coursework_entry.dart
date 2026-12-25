part of 'coursework.dart';

/// One student's coursework in one course unit, as the Registrar holds it.
class CourseworkEntry {
  final String admissionNumber;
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

  /// The grade the app worked out from the Registrar's bands when the marks
  /// were saved; null until every part is marked.
  final String? grade;

  const CourseworkEntry({
    required this.admissionNumber,
    required this.subjectId,
    required this.subjectName,
    required this.programType,
    required this.year,
    required this.semester,
    required this.marks,
    this.published = false,
    this.pendingChanges = false,
    this.grade,
  });

  factory CourseworkEntry.fromMap(Map<String, dynamic> data) =>
      CourseworkEntry(
        admissionNumber: data['admissionNumber'] as String,
        subjectId: data['subjectId'] as String,
        subjectName: data['subjectName'] as String,
        programType: data['programType'] as String,
        year: data['year'] as int,
        semester: data['semester'] as int,
        marks: CourseworkMarks.fromMap(
          data['marks'],
          parts: _partsOf(data['components']),
          passPercent:
              (data['passPercent'] as num?)?.toDouble() ?? kLegacyPassPercent,
        ),
        published: data['published'] == true,
        pendingChanges: data['pendingChanges'] == true,
        grade: data['grade'] as String?,
      );

  /// The parts stored with an entry; none means the original five.
  static List<CourseworkComponent> _partsOf(Object? raw) {
    final parts = [
      if (raw is List)
        for (final p in raw)
          if (p is Map) CourseworkComponent.fromMap(p),
    ];
    return parts.isEmpty ? kCourseworkParts : parts;
  }

  /// The reverse of [CourseworkEntry.fromMap].
  Map<String, Object> toMap() => {
        'admissionNumber': admissionNumber,
        'subjectId': subjectId,
        'subjectName': subjectName,
        'programType': programType,
        'year': year,
        'semester': semester,
        'marks': marks.values,
        'published': published,
        'pendingChanges': pendingChanges,
        'components': [for (final c in marks.parts) c.toMap()],
        'passPercent': marks.passPercent,
        'percent': marks.percent,
        if (grade != null) 'grade': grade!,
      };

  CourseworkEntry copyWith({
    CourseworkMarks? marks,
    bool? published,
    bool? pendingChanges,
    String? grade,
  }) =>
      CourseworkEntry(
        admissionNumber: admissionNumber,
        subjectId: subjectId,
        subjectName: subjectName,
        programType: programType,
        year: year,
        semester: semester,
        marks: marks ?? this.marks,
        published: published ?? this.published,
        pendingChanges: pendingChanges ?? this.pendingChanges,
        grade: grade ?? this.grade,
      );

  String get statusLabel => !published
      ? 'Draft'
      : pendingChanges
          ? 'Published, changes not yet published'
          : 'Published';
}
