import '../constants/academic_structure.dart';
import '../../data/models/tutor_assignment.dart';

part 'class_catalogue_class_group_row.dart';
part 'class_catalogue_sort_classes.dart';
part 'class_catalogue_functions.dart';
part 'class_catalogue_student.dart';

/// The three series a school runs, in the order the Registrar reads them.
enum CourseSeries {
  extension('Diploma Extension'),
  direct('Direct Entry'),
  certificate('Certificate');

  final String label;
  const CourseSeries(this.label);
}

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

enum ClassSort { byDefault, bySet, byCourse }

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
