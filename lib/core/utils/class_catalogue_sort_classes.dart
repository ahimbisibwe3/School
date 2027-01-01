part of 'class_catalogue.dart';

/// A class's rows in the order [sort] shows them.
List<ClassGroup> sortClasses(List<ClassGroup> classes, ClassSort sort) {
  final sorted = [...classes];
  switch (sort) {
    case ClassSort.byDefault:
      sorted.sort(compareClasses);
    case ClassSort.bySet:
      sorted.sort((a, b) {
        final set = b.setNumber.compareTo(a.setNumber);
        return set != 0 ? set : compareClasses(a, b);
      });
    case ClassSort.byCourse:
      sorted.sort((a, b) {
        final series = a.series.index - b.series.index;
        if (series != 0) return series;
        final course = a.course.compareTo(b.course);
        return course != 0 ? course : compareClasses(a, b);
      });
  }
  return sorted;
}

SubjectCheck checkSubject({
  required List<String> topics,
  required List<TutorAssignment> assignments,
}) {
  if (assignments.isEmpty) {
    return const SubjectCheck([SubjectIssue.noTutor], []);
  }
  final issues = <SubjectIssue>[];
  final holdsAll = assignments.where((a) => a.coversWholeSubject).toList();
  if (holdsAll.isNotEmpty && assignments.length > 1) {
    issues.add(SubjectIssue.wholeSubjectShared);
  }
  final uncovered = holdsAll.isNotEmpty
      ? <String>[]
      : [
          for (final t in topics)
            if (!assignments.any((a) => a.topics.contains(t))) t,
        ];
  if (uncovered.isNotEmpty) issues.add(SubjectIssue.topicsWithoutTutor);
  return SubjectCheck(issues, uncovered);
}
