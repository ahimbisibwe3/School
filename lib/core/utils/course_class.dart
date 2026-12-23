import '../constants/academic_structure.dart';
import 'class_catalogue.dart';

/// A programme at one year and semester, with the sets that are in it now.
/// Units, attendance and coursework belong to this, not to a set: two sets in
/// the same year and semester are taught the same units.
class CourseClass {
  final ProgramType programType;
  final int year;
  final int semester;

  /// Newest set first.
  final List<num> sets;
  final int studentCount;

  const CourseClass({
    required this.programType,
    required this.year,
    required this.semester,
    required this.sets,
    required this.studentCount,
  });

  CourseSeries get series => seriesOf(programType);
  String get course => courseOf(programType);

  /// "Certificate · Nursing".
  String get title => '${series.label} · $course';

  /// "Year 1 Semester 1".
  String get when => 'Year $year Semester $semester';

  /// "Set 22" or "Sets 22, 21".
  String get setsTitle => sets.length == 1
      ? 'Set ${setLabel(sets.first)}'
      : 'Sets ${sets.map(setLabel).join(', ')}';

  String get key => '${programType.name}|$year|$semester';
}

/// The classes of [groups] with the sets sharing a year and semester merged,
/// in the order [sort] gives (the order of their first set).
List<CourseClass> courseClasses(
  Iterable<ClassGroup> groups, {
  ClassSort sort = ClassSort.byDefault,
}) {
  final byKey = <String, List<ClassGroup>>{};
  for (final g in sortClasses(groups.toList(), sort)) {
    final key = '${g.programType.name}|${g.year}|${g.semester}';
    byKey.putIfAbsent(key, () => []).add(g);
  }
  return [
    for (final list in byKey.values)
      CourseClass(
        programType: list.first.programType,
        year: list.first.year,
        semester: list.first.semester,
        sets: [
          for (final g in list..sort((a, b) => b.setNumber.compareTo(a.setNumber)))
            g.setNumber,
        ],
        studentCount: list.fold(0, (n, g) => n + g.studentCount),
      ),
  ];
}
