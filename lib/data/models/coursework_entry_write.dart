part of 'coursework.dart';

Map<String, Object> _entryToMap(CourseworkEntry e) => {
        'admissionNumber': e.admissionNumber,
        'subjectId': e.subjectId,
        'subjectName': e.subjectName,
        'programType': e.programType,
        'year': e.year,
        'semester': e.semester,
        'marks': e.marks.values,
        'published': e.published,
        'pendingChanges': e.pendingChanges,
        'components': [for (final c in e.marks.parts) c.toMap()],
        'passPercent': e.marks.passPercent,
        'percent': e.marks.percent,
        if (e.grade != null) 'grade': e.grade!,
      };

CourseworkEntry _entryCopy(
  CourseworkEntry e,
  CourseworkMarks? marks,
  bool? published,
  bool? pendingChanges,
  String? grade,
) =>
      CourseworkEntry(
        admissionNumber: e.admissionNumber,
        subjectId: e.subjectId,
        subjectName: e.subjectName,
        programType: e.programType,
        year: e.year,
        semester: e.semester,
        marks: marks ?? e.marks,
        published: published ?? e.published,
        pendingChanges: pendingChanges ?? e.pendingChanges,
        grade: grade ?? e.grade,
      );
