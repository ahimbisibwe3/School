import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/core/constants/academic_structure.dart';
import 'package:configsch_mobile_app/data/models/intake.dart';
import 'package:configsch_mobile_app/data/models/reentry.dart';
import 'package:configsch_mobile_app/data/models/student_record.dart';
import 'package:configsch_mobile_app/data/models/student_status.dart';

void main() {
  StudentRecord student({
    StudentStatus status = StudentStatus.pushedBack,
    num? set = 15,
    ProgramType track = ProgramType.certificateNursing,
  }) =>
      StudentRecord(
        id: 'rec1',
        studentNumber: 'ADM-JULY26-CN-009',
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

  group('the movement history', () {
    const entry = MovementEntry(
      kind: MovementKind.pushback,
      personId: 'rec1',
      studentName: 'Mary Achieng',
      fromNumber: 'ADM-JULY26-CN-009',
      toNumber: 'ADM-JAN27-CN-004',
      fromSet: 15,
      toSet: 15.5,
      toYear: 1,
      toSemester: 1,
      reason: '3 papers failed.',
    );

    test('survives being stored and read back', () {
      final back = MovementEntry.fromMap(entry.toMap());
      expect(back?.kind, MovementKind.pushback);
      expect(back?.toNumber, 'ADM-JAN27-CN-004');
      expect(back?.toSet, 15.5);
      expect(back?.reason, '3 papers failed.');
    });

    test('reads one line for a transcript', () {
      expect(
        entry.historyLine,
        'Pushed back and re-entered: ADM-JULY26-CN-009 to ADM-JAN27-CN-004, '
        'Set 15.5 (3 papers failed.)',
      );
    });

    test('a transfer out has no new number', () {
      const out = MovementEntry(
        kind: MovementKind.transferOut,
        personId: 'rec1',
        studentName: 'Mary Achieng',
        fromNumber: 'ADM-JULY26-CN-009',
        reason: 'UHPAB letter U/12/2027',
      );
      expect(out.toMap().containsKey('toNumber'), isFalse);
      expect(out.summary, 'Transferred out: ADM-JULY26-CN-009');
    });

    test('an unknown kind is dropped, not guessed', () {
      expect(MovementEntry.fromMap({'kind': 'promotion'}), isNull);
    });
  });

  group('the links on a re-entered record', () {
    test('are stored when set and left out when not', () {
      final base = student();
      expect(base.toFirestore().containsKey('reentryOf'), isFalse);
      final moved = StudentRecord(
        id: 'rec1',
        studentNumber: base.studentNumber,
        name: base.name,
        programType: base.programType,
        year: 1,
        semester: 1,
        status: StudentStatus.archived,
        admittedAt: base.admittedAt,
        movedTo: 'ADM-JAN27-CN-004',
        movedToId: 'rec2',
        reentryOf: 'rec0',
      );
      expect(moved.toFirestore()['movedTo'], 'ADM-JAN27-CN-004');
      expect(moved.toFirestore()['movedToId'], 'rec2');
      expect(base.toFirestore().containsKey('movedToId'), isFalse);
      expect(moved.toFirestore()['reentryOf'], 'rec0');
    });
  });

  group('the class suggested for a re-entry', () {
    StudentRecord peer(int year, int semester,
            {StudentStatus status = StudentStatus.active,
            ProgramType track = ProgramType.certificateNursing}) =>
        StudentRecord(
          id: 'p$year$semester${status.name}${track.name}',
          studentNumber: 'X-$year-$semester',
          name: 'Peer',
          programType: track,
          year: year,
          semester: semester,
          status: status,
          admittedAt: DateTime(2026, 7, 6),
          setNumber: 16,
        );

    test('is the class most of the junior set is in', () {
      final pick = ReentryRules.suggestClass(
        from: student(),
        peers: [peer(1, 1), peer(1, 2), peer(1, 2), peer(1, 2)],
      );
      expect((pick.year, pick.semester, pick.fromPeers), (1, 2, true));
    });

    test('is the earlier class on a tie', () {
      final pick = ReentryRules.suggestClass(
        from: student(),
        peers: [peer(1, 2), peer(1, 1)],
      );
      expect((pick.year, pick.semester), (1, 1));
    });

    test('ignores students who are not active or are in another track', () {
      final pick = ReentryRules.suggestClass(
        from: student(),
        peers: [
          peer(1, 1),
          peer(1, 2, status: StudentStatus.pushedBack),
          peer(1, 2, status: StudentStatus.archived),
          peer(1, 2, track: ProgramType.certificateMidwifery),
        ],
      );
      expect((pick.year, pick.semester), (1, 1));
    });

    test('falls back to the class the record was held at', () {
      final pick = ReentryRules.suggestClass(from: student(), peers: const []);
      expect((pick.year, pick.semester, pick.fromPeers), (1, 2, false));
    });

    test('falls back to Year 1, Semester 1 when that class does not exist', () {
      final bad = StudentRecord(
        id: 'r',
        studentNumber: 'X-9',
        name: 'Odd',
        programType: ProgramType.certificateNursing,
        year: 9,
        semester: 9,
        status: StudentStatus.pushedBack,
        admittedAt: DateTime(2026, 7, 6),
      );
      final pick = ReentryRules.suggestClass(from: bad, peers: const []);
      expect((pick.year, pick.semester), (1, 1));
    });
  });

  group('the history line of a student leaving', () {
    MovementEntry? leaving(StudentStatus status, {String? letter}) =>
        MovementEntry.leaving(
          status: status,
          personId: 'rec1',
          studentName: 'Mary Achieng',
          fromNumber: 'ADM-JULY26-CN-009',
          fromSet: 15,
          transferLetter: letter,
        );

    test('a transfer out gives the UHPAB letter as its reason', () {
      final entry = leaving(StudentStatus.transferredOut, letter: 'U/12/2027')!;
      expect(entry.kind, MovementKind.transferOut);
      expect(entry.reason, 'UHPAB letter U/12/2027');
      expect(entry.toNumber, isNull);
      expect(entry.toMap().containsKey('toNumber'), isFalse);
    });

    test('a termination is by the Registrar', () {
      final entry = leaving(StudentStatus.courseTerminated)!;
      expect(entry.kind, MovementKind.termination);
      expect(entry.reason, isNotEmpty);
    });

    test('no other status has a line', () {
      for (final s in StudentStatus.values) {
        final has = s == StudentStatus.transferredOut ||
            s == StudentStatus.courseTerminated;
        expect(leaving(s) != null, has);
      }
    });
  });
}
