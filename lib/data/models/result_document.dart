import '../../core/constants/academic_structure.dart';
import 'coursework.dart';
import 'school_bio.dart';
import 'student_record.dart';
import 'uhpab.dart';

part 'result_document_template.dart';
part 'result_document_build.dart';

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
  }) =>
      _buildResult(student, template, coursework, uhpab, issued, only,
          school, history);
}
