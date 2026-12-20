import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/data/models/coursework.dart';
import 'package:configsch_mobile_app/data/models/pending_action.dart';
import 'package:configsch_mobile_app/data/models/uhpab_attempt.dart';
import 'package:configsch_mobile_app/data/models/uhpab_registration.dart';

void main() {
  bool needs(
    Senior senior,
    String role,
    List<String> roles,
    Map<String, dynamic>? switches,
  ) =>
      needsVerification(
        senior: senior,
        role: role,
        roles: roles,
        switches: switches,
      );

  test('a missing switch means on', () {
    for (final senior in [Senior.registrar, Senior.bursar]) {
      final roles = [senior.assistantRole];
      expect(needs(senior, 'staffMember', roles, null), isFalse);
      expect(needs(senior, 'staffMember', roles, {}), isFalse);
      expect(
        needs(senior, 'staffMember', roles, {senior.name: true}),
        isFalse,
      );
      expect(
        needs(senior, 'staffMember', roles, {senior.name: false}),
        isTrue,
      );
    }
  });

  test('only the matching assistant waits', () {
    const off = {'registrar': false};
    expect(needs(Senior.registrar, 'registrar', [], off), isFalse);
    expect(needs(Senior.registrar, 'principal', [], off), isFalse);
    expect(
      needs(Senior.bursar, 'staffMember', ['bursarAssistant'], off),
      isFalse,
    );
  });

  test('the Deputy waits only while the Principal\'s switch is off', () {
    const off = {'principal': false};
    expect(needs(Senior.principal, 'deputyPrincipal', [], null), isFalse);
    expect(needs(Senior.principal, 'deputyPrincipal', [], off), isTrue);
    expect(needs(Senior.principal, 'principal', [], off), isFalse);
    expect(needs(Senior.principal, 'director', [], off), isFalse);
  });

  test('every value of a proposal is shown', () {
    expect(
      describePayload({
        'b': [
          {'x': null},
        ],
        'a': 1,
      }),
      ['a: 1', 'b:', '    1:', '        x: (removed)'],
    );
  });

  test('a type of the other senior cannot be approved', () {
    PendingAction action(String type) => PendingAction.fromMap('p', {
          'senior': 'registrar',
          'type': type,
          'target': 't',
          'summary': 's',
          'payload': <String, dynamic>{},
          'requestedBy': 'u',
          'requestedByName': 'U',
          'status': 'pending',
        });
    expect(action('attendance.save').canApprove, isTrue);
    expect(action('fee.payment').canApprove, isFalse);
    expect(action('something.else').canApprove, isFalse);
  });

  test('coursework survives the queue', () {
    const entry = CourseworkEntry(
      studentNumber: 'A/1',
      subjectId: 's',
      subjectName: 'Anatomy',
      programType: 'p',
      year: 1,
      semester: 2,
      marks: CourseworkMarks({'tests': 4.5}),
      published: true,
    );
    expect(CourseworkEntry.fromMap(entry.toMap()).toMap(), entry.toMap());
  });

  group('students: status, bio data and verifying a discipline report', () {
    test('belong to the Registrar, each with its own wire name', () {
      const kinds = [
        PendingType.studentStatus,
        PendingType.studentBio,
        PendingType.disciplineVerify,
      ];
      for (final kind in kinds) {
        expect(kind.senior, Senior.registrar, reason: kind.wire);
        expect(PendingType.fromWire(kind.wire), kind);
      }
    });
  });

  group('tutors: assignment, status, audit and held files', () {
    test('belong to the Registrar, each with its own wire name', () {
      const kinds = [
        PendingType.tutorAssign,
        PendingType.tutorSuspend,
        PendingType.tutorAudit,
        PendingType.heldHandOver,
      ];
      for (final kind in kinds) {
        expect(kind.senior, Senior.registrar, reason: kind.wire);
        expect(PendingType.fromWire(kind.wire), kind);
      }
      // The Deputy's tutor status request stays the Principal's.
      expect(PendingType.tutorStatus.senior, Senior.principal);
      expect(
        {for (final t in PendingType.values) t.wire}.length,
        PendingType.values.length,
      );
    });
  });

  group('students: intakes, admission, re-entry and the number format', () {
    test('belong to the Registrar, each with its own wire name', () {
      const kinds = [
        PendingType.intakeCreate,
        PendingType.intakeAdmission,
        PendingType.intakeVerify,
        PendingType.intakeSets,
        PendingType.studentAdmit,
        PendingType.studentReenter,
        PendingType.studentNumberFormat,
      ];
      for (final kind in kinds) {
        expect(kind.senior, Senior.registrar, reason: kind.wire);
        expect(PendingType.fromWire(kind.wire), kind);
      }
      expect(
        {for (final t in PendingType.values) t.wire}.length,
        PendingType.values.length,
      );
    });

    test('a re-entry request shows every value to the Registrar', () {
      expect(
        describePayload({
          'fromId': 'abc',
          'newNumber': 'ADM-JAN27-CN-004',
          'intake': 'JAN27',
          'setNumber': 15.5,
          'year': 1,
          'semester': 1,
          'reason': 'Papers failed.',
        }),
        [
          'fromId: abc',
          'intake: JAN27',
          'newNumber: ADM-JAN27-CN-004',
          'reason: Papers failed.',
          'semester: 1',
          'setNumber: 15.5',
          'year: 1',
        ],
      );
    });
  });

  group('Trash moves, ignored reports and the Deputy\'s posts', () {
    test('Trash moves and ignoring belong to the Registrar; publishing to the Principal', () {
      for (final kind in [
        PendingType.subjectDelete,
        PendingType.timetableDelete,
        PendingType.assignmentRemove,
        PendingType.disciplineIgnore,
      ]) {
        expect(kind.senior, Senior.registrar, reason: kind.wire);
        expect(PendingType.fromWire(kind.wire), kind);
      }
      expect(PendingType.postPublish.senior, Senior.principal);
      expect(PendingType.fromWire('post.publish'), PendingType.postPublish);
      expect(
        {for (final t in PendingType.values) t.wire}.length,
        PendingType.values.length,
      );
    });
  });

  group('UHPAB sittings and registration', () {
    test('belong to the Registrar, each with its own wire name', () {
      const kinds = [
        PendingType.uhpabSittingSave,
        PendingType.uhpabSittingCorrect,
        PendingType.uhpabRegistrationSave,
      ];
      for (final kind in kinds) {
        expect(kind.senior, Senior.registrar);
        expect(PendingType.fromWire(kind.wire), kind);
      }
      expect(
        {for (final t in PendingType.values) t.wire}.length,
        PendingType.values.length,
      );
    });

    test('a sitting survives the queue and shows its values', () {
      final sat = UhpabAttempt.sat(
        subjectId: 'anatomy',
        subjectName: 'Anatomy',
        year: 1,
        semester: 2,
        sitting: 2,
        sittingYear: 2,
        sittingSemester: 1,
        mark: 62.5,
        attempt: 2,
      );
      final payload = {
        'personId': 'pers1',
        'studentNumber': 'ADM-JULY26-DNE-024',
        'attempt': sat.toMap(),
        'latest': true,
        'published': false,
        'flagged': false,
      };
      final back = UhpabAttempt.fromMap(payload['attempt']! as Map);
      expect(back.id, 'anatomy_2');
      expect(back.attempt, 2);
      expect(back.mark, 62.5);
      expect(back.outcome, SittingOutcome.pass);
      final shown = describePayload(payload);
      expect(shown, contains('    mark: 62.5'));
      expect(shown, contains('    attempt: 2'));
      expect(shown, contains('    outcome: pass'));
    });

    test('a missed paper survives the queue without a mark or attempt', () {
      final missed = UhpabAttempt.missed(
        subjectId: 'physio',
        subjectName: 'Physiology',
        year: 1,
        semester: 1,
        sitting: 1,
        sittingYear: 1,
        sittingSemester: 2,
      );
      final back = UhpabAttempt.fromMap(missed.toMap());
      expect(back.outcome, SittingOutcome.missed);
      expect(back.mark, isNull);
      expect(back.attempt, isNull);
    });

    test('a registration survives the queue', () {
      final registration = UhpabRegistration(
        semesterKey: '2026-07-06',
        sittingYear: 2,
        sittingSemester: 1,
        papers: const [
          RegisteredPaper(
            subjectId: 'anatomy',
            subjectName: 'Anatomy',
            year: 1,
            semester: 1,
            retake: true,
          ),
        ],
      );
      final payload = {
        'studentNumber': 'ADM-JULY26-DNE-024',
        'registration': registration.toMap(),
      };
      final back = UhpabRegistration.fromRecord(
        Map<String, dynamic>.from(payload['registration']! as Map),
      )!;
      expect(back.semesterKey, '2026-07-06');
      expect(back.has('anatomy'), isTrue);
      expect(back.papers.single.retake, isTrue);
      expect(describePayload(payload), contains('            retake: true'));
    });
  });
}
