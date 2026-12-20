import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/data/models/student_status.dart';

void main() {
  group('StudentStatus', () {
    test('reads every stored name', () {
      for (final s in StudentStatus.values) {
        expect(StudentStatus.parse(s.name), s);
      }
    });

    test('the old "terminated" means course terminated', () {
      expect(StudentStatus.parse('terminated'), StudentStatus.courseTerminated);
    });

    test('a missing status is active; an unknown one never grants access', () {
      expect(StudentStatus.parse(null), StudentStatus.active);
      expect(StudentStatus.parse('nonsense').isEnrolled, isFalse);
    });

    test('only active, retake and pushed-back students are enrolled', () {
      final enrolled = {
        for (final s in StudentStatus.values)
          if (s.isEnrolled) s,
      };
      expect(enrolled, {
        StudentStatus.active,
        StudentStatus.retake,
        StudentStatus.pushedBack,
      });
    });

    test('on leave, completed and transferred out students are not enrolled', () {
      expect(StudentStatus.onLeave.isEnrolled, isFalse);
      expect(StudentStatus.completedCourse.isEnrolled, isFalse);
      expect(StudentStatus.transferredOut.isEnrolled, isFalse);
    });

    test('only active students move up at the rollover', () {
      final moving = {
        for (final s in StudentStatus.values)
          if (s.movesUpAtRollover) s,
      };
      expect(moving, {StudentStatus.active});
    });

    test('a transfer out and a leave need details; nothing else does', () {
      final needing = {
        for (final s in StudentStatus.values)
          if (s.needsDetails) s,
      };
      expect(needing, {StudentStatus.transferredOut, StudentStatus.onLeave});
    });

    test('every status has a label and a menu action', () {
      for (final s in StudentStatus.values) {
        expect(s.label, isNotEmpty);
        expect(s.action, isNotEmpty);
      }
    });
  });
}
