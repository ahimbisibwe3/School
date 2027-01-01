part of 'coursework_sheet.dart';

CourseworkSheet _sheetFromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return CourseworkSheet(
      id: doc.id,
      subjectId: d['subjectId'] as String,
      subjectName: d['subjectName'] as String,
      programType: d['programType'] as String,
      year: d['year'] as int,
      semester: d['semester'] as int,
      setNumber: d['setNumber'] as num,
      roster: [
        for (final r in (d['roster'] as List? ?? const []))
          if (r is Map)
            SheetStudent(r['admissionNumber'] as String, r['name'] as String),
      ],
      components: [
        for (final c in (d['components'] as List? ?? const []))
          if (c is Map) CourseworkComponent.fromMap(c),
      ],
    );
}

enum MarkStatus {
  draft,
  submitted,
  returned,
  accepted;

  static MarkStatus of(Object? value) => MarkStatus.values.firstWhere(
        (s) => s.name == value,
        orElse: () => MarkStatus.draft,
      );

  /// The tutor may still change the marks.
  bool get tutorCanEdit => this == draft || this == returned;
}
