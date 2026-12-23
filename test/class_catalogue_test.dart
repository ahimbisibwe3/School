import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/core/utils/class_catalogue.dart';
import 'package:school_app/data/models/tutor_assignment.dart';

ClassStudent _s(ProgramType t, num? set, {int y = 1, int s = 1}) =>
    (programType: t, setNumber: set, year: y, semester: s);

TutorAssignment _a(String tutor, [List<String> topics = const []]) =>
    TutorAssignment(
      id: '${tutor}_x',
      tutorId: tutor,
      subjectId: 'x',
      assignedAt: DateTime(2026),
      topics: topics,
    );

void main() {
  group('classes come from the students', () {
    test('students of one programme, set and place make one class', () {
      final classes = deriveClasses([
        _s(ProgramType.certificateNursing, 34),
        _s(ProgramType.certificateNursing, 34),
        _s(ProgramType.certificateMidwifery, 34),
      ]);
      expect(classes, hasLength(2));
      final nursing =
          classes.firstWhere((c) => c.programType == ProgramType.certificateNursing);
      expect(nursing.studentCount, 2);
      expect(nursing.setTitle, 'Certificate · Set 34 · Year 1 Semester 1');
    });

    test('students without a set make no class', () {
      expect(deriveClasses([_s(ProgramType.certificateNursing, null)]), isEmpty);
    });

    test('a retake set is not a class but is listed', () {
      final students = [
        _s(ProgramType.certificateNursing, 24.5),
        _s(ProgramType.certificateNursing, 24.5),
      ];
      expect(deriveClasses(students), isEmpty);
      final retake = retakeSetsOf(students);
      expect(retake, hasLength(1));
      expect(retake.single.studentCount, 2);
      expect(setLabel(retake.single.setNumber), '24.5');
    });
  });

  group('sorting', () {
    final classes = [
      for (final (t, set) in [
        (ProgramType.certificateNursing, 34),
        (ProgramType.diplomaExtensionNursing, 20),
        (ProgramType.diplomaDirectMidwifery, 25),
        (ProgramType.certificateMidwifery, 34),
      ])
        ClassGroup(
          programType: t,
          setNumber: set,
          year: 1,
          semester: 1,
          studentCount: 1,
        ),
    ];

    test('default is Extension, then Direct Entry, then Certificate', () {
      final order = sortClasses(classes, ClassSort.byDefault)
          .map((c) => c.series)
          .toList();
      expect(order, [
        CourseSeries.extension,
        CourseSeries.direct,
        CourseSeries.certificate,
        CourseSeries.certificate,
      ]);
    });

    test('by set puts the newest set first', () {
      final sets = sortClasses(classes, ClassSort.bySet)
          .map((c) => c.setNumber)
          .toList();
      expect(sets, [34, 34, 25, 20]);
    });

    test('by course keeps a series together, nursing before midwifery', () {
      final sorted = sortClasses(classes, ClassSort.byCourse);
      expect(sorted.last.course, 'Nursing');
      expect(sorted[2].course, 'Midwifery');
    });
  });

  group('what is left to fix on a subject', () {
    test('no tutor', () {
      expect(checkSubject(topics: [], assignments: []).issues,
          [SubjectIssue.noTutor]);
    });

    test('one tutor with the whole subject is complete', () {
      expect(
          checkSubject(topics: ['a', 'b'], assignments: [_a('t1')]).isComplete,
          isTrue);
    });

    test('a second tutor while one holds the whole subject is flagged', () {
      final check = checkSubject(
          topics: ['a', 'b'], assignments: [_a('t1'), _a('t2', ['b'])]);
      expect(check.issues, [SubjectIssue.wholeSubjectShared]);
    });

    test('topics nobody holds are listed', () {
      final check = checkSubject(
          topics: ['a', 'b', 'c'],
          assignments: [_a('t1', ['a']), _a('t2', ['b'])]);
      expect(check.issues, [SubjectIssue.topicsWithoutTutor]);
      expect(check.topicsWithoutTutor, ['c']);
    });

    test('topics shared out between tutors are complete', () {
      expect(
          checkSubject(
              topics: ['a', 'b'],
              assignments: [_a('t1', ['a']), _a('t2', ['b'])]).isComplete,
          isTrue);
    });
  });
}
