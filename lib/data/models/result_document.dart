import '../../core/constants/academic_structure.dart';
import 'coursework.dart';
import 'school_bio.dart';
import 'student_record.dart';
import 'uhpab.dart';

part 'result_document_template.dart';

/// Printable result, editable without changing records.
class ResultDocument {
  final Map<String, String> wording;
  String title;
  final List<ResultDetail> details;
  final List<ResultSection> sections;

  ResultDocument({
    required this.wording,
    required this.title,
    required this.details,
    required this.sections,
  });

  /// The classes that have a published result, oldest first.
  static List<(int, int)> classes(
    List<CourseworkEntry> coursework,
    List<UhpabUnit> uhpab,
  ) {
    final found = <(int, int)>{
      for (final c in coursework)
        if (c.published) (c.year, c.semester),
      for (final u in uhpab)
        if (u.published) (u.year, u.semester),
    }.toList()
      ..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
    return found;
  }

  /// Unweighted average grade points, or blank.
  static String average(Iterable<UhpabUnit> units) {
    if (units.isEmpty) return '';
    final total = units.fold<double>(0, (sum, u) => sum + u.grade.points);
    return (total / units.length).toStringAsFixed(2);
  }

  /// Transcript, or one semester with [only]; drafts excluded.
  factory ResultDocument.build({
    required StudentRecord student,
    required DocumentTemplate template,
    required List<CourseworkEntry> coursework,
    required List<UhpabUnit> uhpab,
    required String issued,
    (int, int)? only,
    SchoolBio school = const SchoolBio(),
    List<String> history = const [],
  }) {
    final sections = <ResultSection>[];
    final counted = <UhpabUnit>[];
    for (final (year, semester) in classes(coursework, uhpab)) {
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
      final gpa = average(board.values);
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
          ResultDetail('CGPA', average(counted)),
          ResultDetail('Award class', ''),
        ],
        ResultDetail('Date issued', issued),
      ],
      sections: sections,
    );
  }
}
