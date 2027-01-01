// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/core/utils/class_catalogue.dart';
import 'package:school_app/data/models/tutor_assignment.dart';
import 'class_catalogue_helpers.dart';

void main() {
  group('what is left to fix on a subject', () {
    test('no tutor', () {
      expect(checkSubject(topics: [], assignments: []).issues,
          [SubjectIssue.noTutor]);
    });

    test('one tutor with the whole subject is complete', () {
      expect(
          checkSubject(topics: ['a', 'b'], assignments: [hA('t1')]).isComplete,
          isTrue);
    });

    test('a second tutor while one holds the whole subject is flagged', () {
      final check = checkSubject(
          topics: ['a', 'b'], assignments: [hA('t1'), hA('t2', ['b'])]);
      expect(check.issues, [SubjectIssue.wholeSubjectShared]);
    });

    test('topics nobody holds are listed', () {
      final check = checkSubject(
          topics: ['a', 'b', 'c'],
          assignments: [hA('t1', ['a']), hA('t2', ['b'])]);
      expect(check.issues, [SubjectIssue.topicsWithoutTutor]);
      expect(check.topicsWithoutTutor, ['c']);
    });

    test('topics shared out between tutors are complete', () {
      expect(
          checkSubject(
              topics: ['a', 'b'],
              assignments: [hA('t1', ['a']), hA('t2', ['b'])]).isComplete,
          isTrue);
    });
  });
}
