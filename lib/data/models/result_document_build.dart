part of 'result_document.dart';

ResultDocument _buildResult(
  StudentRecord student,
  DocumentTemplate template,
  List<CourseworkEntry> coursework,
  List<UhpabUnit> uhpab,
  String issued,
  (int, int)? only,
  SchoolBio school,
  List<String> history,
) {
    final sections = <ResultSection>[];
    final counted = <UhpabUnit>[];
    for (final (year, semester) in ResultDocument.classes(coursework, uhpab)) {
      if (only != null && only != (year, semester)) continue;
      bool here(int y, int s) => y == year && s == semester;
      final marks = {
        for (final c in coursework)
          if (c.published && here(c.year, c.semester)) c.subjectId: c,
      };
      final board = {
        for (final u in uhpab)
          if (u.published && here(u.year, u.semester)) u.subjectId: u,
      };
      counted.addAll(board.values);
      final rows = [
        for (final id in {...marks.keys, ...board.keys})
          ResultRow(
            unit: marks[id]?.subjectName ?? board[id]!.subjectName,
            coursework: marks[id] == null
                ? ''
                : CourseworkMarks.format(marks[id]!.marks.total),
            uhpab: board[id]?.markLabel ?? '',
            grade: board[id]?.grade.letter ?? '',
            points: board[id]?.grade.points.toStringAsFixed(1) ?? '',
          ),
      ]..sort((a, b) => a.unit.compareTo(b.unit));
      final gpa = ResultDocument.average(board.values);
      sections.add(ResultSection(
        heading: 'Year $year, Semester $semester',
        rows: rows,
        summary: gpa.isEmpty ? '' : 'GPA: $gpa',
      ));
    }
    return ResultDocument(
      wording: {
        ...template.values,
        'accreditation': school.accreditationLine,
      },
      title: template[only == null ? 'transcriptTitle' : 'slipTitle'],
      details: [
        ResultDetail('Name', student.name),
        ResultDetail('Admission number', student.admissionNumber),
        ResultDetail(
          'Programme',
          kTrackDefinitions[student.programType]?.label ??
              student.programType.name,
        ),
        // A transcript lists the person's earlier numbers, one line each.
        if (only == null)
          for (final line in history) ResultDetail('History', line),
        if (only == null) ...[
          ResultDetail('CGPA', ResultDocument.average(counted)),
          ResultDetail('Award class', ''),
        ],
        ResultDetail('Date issued', issued),
      ],
      sections: sections,
    );
}
