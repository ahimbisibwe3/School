import '../constants/academic_structure.dart';
import '../../data/models/tutor_assignment.dart';

/// The three series a school runs, in the order the Registrar reads them.
enum CourseSeries {
  extension('Diploma Extension'),
  direct('Direct Entry'),
  certificate('Certificate');

  final String label;
  const CourseSeries(this.label);
}

CourseSeries seriesOf(ProgramType type) => switch (type) {
      ProgramType.diplomaExtensionMidwifery ||
      ProgramType.diplomaExtensionNursing =>
        CourseSeries.extension,
      ProgramType.diplomaDirectMidwifery ||
      ProgramType.diplomaDirectNursing =>
        CourseSeries.direct,
      ProgramType.certificateMidwifery ||
      ProgramType.certificateNursing =>
        CourseSeries.certificate,
    };

/// "Nursing" or "Midwifery".
String courseOf(ProgramType type) =>
    type.name.endsWith('Midwifery') ? 'Midwifery' : 'Nursing';

String setLabel(num set) =>
    set == set.truncate() ? '${set.truncate()}' : '$set';

/// What the list needs to know about one studying student.
typedef ClassStudent = ({
  ProgramType programType,
  num? setNumber,
  int year,
  int semester,
});

/// One class: a programme, a set and where that set is now. Found from the
/// students, never picked.
class ClassGroup {
  final ProgramType programType;
  final num setNumber;
  final int year;
  final int semester;
  final int studentCount;

  const ClassGroup({
    required this.programType,
    required this.setNumber,
    required this.year,
    required this.semester,
    required this.studentCount,
  });

  CourseSeries get series => seriesOf(programType);
  String get course => courseOf(programType);

  /// "Certificate · Set 34 · Year 1 Semester 1".
  String get setTitle =>
      '${series.label} · Set ${setLabel(setNumber)} · Year $year Semester $semester';

  /// "Certificate · Nursing · Set 34".
  String get title =>
      '${series.label} · $course · Set ${setLabel(setNumber)}';

  String get key => '${programType.name}|${setLabel(setNumber)}|$year|$semester';
}

/// A retake set such as 24.5: it has no class of its own. Its students attend
/// only the failed subject, with the juniors in the class that teaches it.
bool isRetakeSet(num set) => set != set.truncate();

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

enum ClassSort { byDefault, bySet, byCourse }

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

/// Whether a student belongs on the list for the class of [classSet]. A
/// retake set (24.5) has no class of its own: its students attend with the
/// juniors in the class that teaches the failed subject, so they are listed
/// with every set of that class. With no [classSet] everyone is listed.
bool attendsWithSet(num? studentSet, num? classSet) =>
    classSet == null ||
    studentSet == classSet ||
    (studentSet != null && isRetakeSet(studentSet));

/// Series order, then the newest set first, then year and semester.
int compareClasses(ClassGroup a, ClassGroup b) {
  final series = a.series.index - b.series.index;
  if (series != 0) return series;
  final set = b.setNumber.compareTo(a.setNumber);
  if (set != 0) return set;
  if (a.year != b.year) return a.year - b.year;
  if (a.semester != b.semester) return a.semester - b.semester;
  return a.course.compareTo(b.course);
}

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

enum SubjectIssue {
  /// Nobody teaches it.
  noTutor,

  /// Several tutors, and one still holds the whole subject.
  wholeSubjectShared,

  /// Some topics have no tutor.
  topicsWithoutTutor,
}

/// What is left to fix on one subject's tutors and topics.
class SubjectCheck {
  final List<SubjectIssue> issues;
  final List<String> topicsWithoutTutor;
  const SubjectCheck(this.issues, this.topicsWithoutTutor);

  bool get isComplete => issues.isEmpty;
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
