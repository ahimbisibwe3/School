part of 'class_catalogue.dart';

/// The classes of the studying students; retake sets are left out.
List<ClassGroup> deriveClasses(Iterable<ClassStudent> students) {
  final counts = <String, int>{};
  final first = <String, ClassStudent>{};
  for (final s in students) {
    final set = s.setNumber;
    if (set == null || isRetakeSet(set)) continue;
    final key = '${s.programType.name}|${setLabel(set)}|${s.year}|${s.semester}';
    counts[key] = (counts[key] ?? 0) + 1;
    first.putIfAbsent(key, () => s);
  }
  return [
    for (final e in first.entries)
      ClassGroup(
        programType: e.value.programType,
        setNumber: e.value.setNumber!,
        year: e.value.year,
        semester: e.value.semester,
        studentCount: counts[e.key]!,
      ),
  ];
}

/// Retake sets with the series of their students and how many there are.
List<({CourseSeries series, num setNumber, int studentCount})> retakeSetsOf(
  Iterable<ClassStudent> students,
) {
  final counts = <String, int>{};
  final info = <String, ({CourseSeries series, num setNumber})>{};
  for (final s in students) {
    final set = s.setNumber;
    if (set == null || !isRetakeSet(set)) continue;
    final series = seriesOf(s.programType);
    final key = '${series.name}|$set';
    counts[key] = (counts[key] ?? 0) + 1;
    info[key] = (series: series, setNumber: set);
  }
  return [
    for (final e in info.entries)
      (
        series: e.value.series,
        setNumber: e.value.setNumber,
        studentCount: counts[e.key]!,
      ),
  ];
}

/// How a class reads in every class list, so Academic Structure, Attendance
/// and any later screen show it the same way.
extension ClassGroupRow on ClassGroup {
  String rowTitle(ClassSort sort) => switch (sort) {
        ClassSort.bySet => course,
        ClassSort.byCourse =>
          'Set ${setLabel(setNumber)} · Year $year Semester $semester',
        ClassSort.byDefault => title,
      };

  /// [subjectCount] is the units the class has.
  String rowSubtitle(ClassSort sort, int subjectCount) =>
      '${sort == ClassSort.byDefault ? 'Year $year Semester $semester · ' : ''}'
      'Set ${setLabel(setNumber)} · '
      '$subjectCount subject${subjectCount == 1 ? '' : 's'} · '
      '$studentCount student${studentCount == 1 ? '' : 's'}';

  /// The heading a row sits under, or null when [sort] has none.
  String? headingFor(ClassSort sort) => switch (sort) {
        ClassSort.byDefault => null,
        ClassSort.bySet => setTitle,
        ClassSort.byCourse => series.label,
      };
}
