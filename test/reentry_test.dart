// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/data/models/intake.dart';
import 'package:school_app/data/models/reentry.dart';
import 'package:school_app/data/models/student_record.dart';
import 'package:school_app/data/models/student_status.dart';

void main() {
  StudentRecord student({
    StudentStatus status = StudentStatus.pushedBack,
    num? set = 15,
    ProgramType track = ProgramType.certificateNursing,
  }) =>
      StudentRecord(
        id: 'rec1',
        admissionNumber: 'ADM-JULY26-CN-009',
        name: 'Mary Achieng',
        programType: track,
        year: 1,
        semester: 2,
        status: status,
        admittedAt: DateTime(2026, 7, 6),
        setNumber: set,
      );
  Intake intake(String label, Map<SetSeries, num> sets) => Intake(
        id: label,
        label: label,
        admissionOpen: false,
        uhpabVerified: true,
        sets: sets,
      );
  group('the set a pushed-back student joins', () {
    test('15 becomes 15.5 and a second pushback gives 16.5', () {
      expect(ReentryRules.nextSet(15), 15.5);
      expect(ReentryRules.nextSet(15.5), 16.5);
    });

    test('the junior set that must exist is the next whole one', () {
      expect(ReentryRules.juniorSetOf(15.5), 16);
      expect(ReentryRules.juniorSetOf(16.5), 17);
      expect(ReentryRules.juniorSetOf(16), 16);
    });
  });
  group('where a held student stands', () {
    final jan = intake('JAN27', {SetSeries.certificate: 16});
    final other = intake('JAN28', {SetSeries.diplomaDirect: 16});

    test('a pushed-back student is ready once the junior set exists', () {
      final status = ReentryRules.statusOf(student(), [jan]);
      expect(status.canReenter, isTrue);
      expect(status.intake?.label, 'JAN27');
    });

    test('is pending while the junior set is missing', () {
      final status = ReentryRules.statusOf(student(), [other]);
      expect(status.state, ReentryState.pending);
      expect(status.missingSet, 16);
      expect(status.canReenter, isFalse);
      expect(status.note, contains('Set 16'));
    });

    test('series are separate: the diploma set does not count', () {
      final status = ReentryRules.statusOf(student(), [other]);
      expect(status.canReenter, isFalse);
    });

    test('needs a set typed first when the record has none', () {
      expect(ReentryRules.statusOf(student(set: null), [jan]).state,
          ReentryState.needsSet);
    });

    test('a student on leave picks the intake, so is always ready', () {
      final status = ReentryRules.statusOf(
          student(status: StudentStatus.onLeave, set: null), const []);
      expect(status.canReenter, isTrue);
      expect(status.kind, ReentryKind.returnFromLeave);
      expect(status.intake, isNull);
    });

    test('an active student is not waiting', () {
      expect(ReentryRules.statusOf(student(status: StudentStatus.active), [jan])
              .state,
          ReentryState.notHeld);
    });
  });
}
