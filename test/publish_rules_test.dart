import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/core/constants/track_rules.dart';
import 'package:school_app/data/models/lifecycle_log.dart';
import 'package:school_app/data/models/publish_rules.dart';
import 'package:school_app/data/models/student_status.dart';
import 'package:school_app/data/models/uhpab.dart';
import 'package:school_app/data/models/uhpab_attempt.dart';
import 'package:school_app/data/models/uhpab_registration.dart';

const _key = '2026-07-06';

/// A sat paper in the sitting of class [y]/[s].
UhpabAttempt _sat(
  String id,
  double mark, {
  required int y,
  required int s,
  int sitting = 1,
  int attempt = 1,
  bool published = false,
}) {
  final a = UhpabAttempt.sat(
    subjectId: id,
    subjectName: id.toUpperCase(),
    year: 1,
    semester: 1,
    sitting: sitting,
    sittingYear: y,
    sittingSemester: s,
    mark: mark,
    attempt: attempt,
  );
  return published ? a.asPublished() : a;
}

RegisteredPaper _paper(String id) => RegisteredPaper(
      subjectId: id,
      subjectName: id.toUpperCase(),
      year: 1,
      semester: 1,
      retake: false,
    );

UhpabUnit _unit(String id, double mark) => UhpabUnit(
      subjectId: id,
      subjectName: id.toUpperCase(),
      year: 1,
      semester: 1,
      mark: mark,
    );

/// A student registered for [papers] in the sitting of class [y]/[s].
PublishStudent _student({
  ProgramType type = ProgramType.certificateNursing,
  StudentStatus status = StudentStatus.active,
  required int y,
  required int s,
  required List<String> papers,
  List<UhpabAttempt> stored = const [],
  List<UhpabUnit> units = const [],
  Set<String> practical = const {},
}) =>
    PublishStudent(
      practicalIds: practical,
      id: 'stu1',
      personId: 'pers1',
      admissionNumber: 'ADM-JULY26-CN-001',
      name: 'Stu One',
      programType: type,
      status: status,
      registration: UhpabRegistration(
        semesterKey: _key,
        sittingYear: y,
        sittingSemester: s,
        papers: [for (final p in papers) _paper(p)],
      ),
      ledger: AttemptsLedger.merge(stored: stored, units: units),
    );

void main() {
  group('track data', () {
    test('every track has a gate before its final semester', () {
      for (final type in ProgramType.values) {
        final gate = kGateSemester[type]!;
        final last = finalSemesterOf(type);
        expect(
          placeNumber(type, gate.year, gate.semester) <
              placeNumber(type, last.year, last.semester),
          isTrue,
        );
      }
    });

    test('gates and final semesters as agreed', () {
      expect(kGateSemester[ProgramType.certificateNursing],
          (year: 2, semester: 2));
      expect(kGateSemester[ProgramType.diplomaDirectMidwifery],
          (year: 3, semester: 1));
      expect(kGateSemester[ProgramType.diplomaExtensionNursing],
          (year: 1, semester: 2));
      expect(finalSemesterOf(ProgramType.certificateMidwifery),
          (year: 3, semester: 1));
      expect(finalSemesterOf(ProgramType.diplomaDirectNursing),
          (year: 3, semester: 2));
      expect(finalSemesterOf(ProgramType.diplomaExtensionMidwifery),
          (year: 2, semester: 1));
    });

    test('places count every semester', () {
      expect(placeNumber(ProgramType.certificateNursing, 1, 1), 1);
      expect(placeNumber(ProgramType.certificateNursing, 2, 2), 4);
      expect(placeNumber(ProgramType.certificateNursing, 3, 1), 5);
      expect(placeNumber(ProgramType.diplomaExtensionNursing, 2, 1), 3);
    });
  });

  group('papers with no result', () {
    test('become missed, published, and use no attempt', () {
      final o = evaluatePublish(_student(
        y: 1,
        s: 1,
        papers: ['a', 'b'],
        stored: [_sat('a', 70, y: 1, s: 1)],
      ));
      expect(o.missed, hasLength(1));
      final m = o.missed.single;
      expect(m.subjectId, 'b');
      expect(m.outcome, SittingOutcome.missed);
      expect(m.attempt, isNull);
      expect(m.published, isTrue);
      expect(m.sittingYear, 1);
      expect(m.sitting, 1);
      expect(o.retakesCarried, 1);
      expect(o.change, PublishChange.none);
    });

    test('a paper already recorded for the sitting is left alone', () {
      final o = evaluatePublish(_student(
        y: 1,
        s: 1,
        papers: ['a'],
        stored: [_sat('a', 30, y: 1, s: 1, published: true)],
      ));
      expect(o.missed, isEmpty);
      expect(o.toPublish, isEmpty);
      expect(o.hasWork, isFalse);
    });

    test('a missed retake gets the next sitting number', () {
      final o = evaluatePublish(_student(
        y: 1,
        s: 2,
        papers: ['a'],
        stored: [_sat('a', 30, y: 1, s: 1)],
      ));
      expect(o.missed.single.sitting, 2);
    });

    test('an old mark does not count as this sitting', () {
      final o = evaluatePublish(_student(
        y: 1,
        s: 2,
        papers: ['a'],
        units: [_unit('a', 30)],
      ));
      expect(o.missed, hasLength(1));
      expect(o.missed.single.sitting, 1);
    });
  });

  group('pushback before the gate', () {
    test('three papers failed in the semester push a student back', () {
      final o = evaluatePublish(_student(
        y: 1,
        s: 1,
        papers: ['a', 'b', 'c', 'd'],
        stored: [
          _sat('a', 30, y: 1, s: 1),
          _sat('b', 49, y: 1, s: 1),
          _sat('c', 10, y: 1, s: 1),
          _sat('d', 80, y: 1, s: 1),
        ],
      ));
      expect(o.change, PublishChange.pushback);
      expect(o.reason, contains('3 papers'));
    });

    test('two failed papers are only retakes', () {
      final o = evaluatePublish(_student(
        y: 1,
        s: 1,
        papers: ['a', 'b', 'c'],
        stored: [
          _sat('a', 30, y: 1, s: 1),
          _sat('b', 49, y: 1, s: 1),
          _sat('c', 80, y: 1, s: 1),
        ],
      ));
      expect(o.change, PublishChange.none);
      expect(o.retakesCarried, 2);
    });

    test('a missed paper counts toward the three', () {
      final o = evaluatePublish(_student(
        y: 1,
        s: 2,
        papers: ['a', 'b', 'c'],
        stored: [
          _sat('a', 30, y: 1, s: 2),
          _sat('b', 20, y: 1, s: 2),
        ],
      ));
      expect(o.missed, hasLength(1));
      expect(o.change, PublishChange.pushback);
    });

    test('a failed retake counts toward the three', () {
      final o = evaluatePublish(_student(
        y: 2,
        s: 1,
        papers: ['old', 'b', 'c'],
        units: [_unit('old', 40)],
        stored: [
          _sat('old', 30, y: 2, s: 1, sitting: 1, attempt: 2),
          _sat('b', 20, y: 2, s: 1),
          _sat('c', 10, y: 2, s: 1),
        ],
      ));
      expect(o.change, PublishChange.pushback);
    });

    test('a pass takes a retake off the count', () {
      final o = evaluatePublish(_student(
        y: 2,
        s: 1,
        papers: ['old', 'b', 'c'],
        units: [_unit('old', 40)],
        stored: [
          _sat('old', 65, y: 2, s: 1, sitting: 1, attempt: 2),
          _sat('b', 20, y: 2, s: 1),
          _sat('c', 10, y: 2, s: 1),
        ],
      ));
      expect(o.change, PublishChange.none);
    });
  });

  group('carried papers and practicals', () {
    test('papers carried from earlier semesters count toward the three', () {
      final o = evaluatePublish(_student(
        y: 1,
        s: 2,
        papers: ['a', 'b'],
        units: [_unit('old1', 30), _unit('old2', 20)],
        stored: [_sat('a', 80, y: 1, s: 2), _sat('b', 40, y: 1, s: 2)],
      ));
      expect(o.change, PublishChange.pushback);
      expect(o.reason, contains('3 papers'));
    });

    test('a single practical retake is a pushback', () {
      final o = evaluatePublish(_student(
        y: 1,
        s: 1,
        papers: ['a', 'prac'],
        practical: {'prac'},
        stored: [_sat('a', 80, y: 1, s: 1), _sat('prac', 30, y: 1, s: 1)],
      ));
      expect(o.change, PublishChange.pushback);
      expect(o.reason, contains('practical'));
    });

    test('a retake in a theory paper alone is not', () {
      final o = evaluatePublish(_student(
        y: 1,
        s: 1,
        papers: ['a', 'prac'],
        practical: {'prac'},
        stored: [_sat('a', 30, y: 1, s: 1), _sat('prac', 80, y: 1, s: 1)],
      ));
      expect(o.change, PublishChange.none);
      expect(o.retakesCarried, 1);
    });

    test('a practical retake in the final semester stays a retake', () {
      final o = evaluatePublish(_student(
        y: 3,
        s: 1,
        papers: ['a', 'prac'],
        practical: {'prac'},
        stored: [_sat('a', 80, y: 3, s: 1), _sat('prac', 30, y: 3, s: 1)],
      ));
      expect(o.change, PublishChange.retake);
    });
  });

  group('gate semester', () {
    test('any retake is a pushback', () {
      final o = evaluatePublish(_student(
        y: 2,
        s: 2,
        papers: ['a', 'b'],
        stored: [_sat('a', 80, y: 2, s: 2), _sat('b', 49, y: 2, s: 2)],
      ));
      expect(o.change, PublishChange.pushback);
      expect(o.reason, contains('Gate semester'));
    });

    test('a retake carried from earlier still counts at the gate', () {
      final o = evaluatePublish(_student(
        y: 2,
        s: 2,
        papers: ['a'],
        units: [_unit('old', 30)],
        stored: [_sat('a', 80, y: 2, s: 2)],
      ));
      expect(o.change, PublishChange.pushback);
    });

    test('everything passed goes through', () {
      final o = evaluatePublish(_student(
        y: 2,
        s: 2,
        papers: ['a', 'b'],
        stored: [_sat('a', 80, y: 2, s: 2), _sat('b', 50, y: 2, s: 2)],
      ));
      expect(o.change, PublishChange.none);
    });

    test('each track has its own gate', () {
      PublishChange at(ProgramType type, int y, int s) => evaluatePublish(
            _student(
              type: type,
              y: y,
              s: s,
              papers: ['a'],
              stored: [_sat('a', 20, y: y, s: s)],
            ),
          ).change;
      expect(at(ProgramType.diplomaDirectNursing, 3, 1), PublishChange.pushback);
      expect(at(ProgramType.diplomaDirectNursing, 2, 2), PublishChange.none);
      expect(
          at(ProgramType.diplomaExtensionMidwifery, 1, 2), PublishChange.pushback);
      expect(at(ProgramType.diplomaExtensionMidwifery, 1, 1), PublishChange.none);
    });
  });

  group('final semester', () {
    test('everything passed completes the course', () {
      final o = evaluatePublish(_student(
        y: 3,
        s: 1,
        papers: ['a'],
        stored: [_sat('a', 70, y: 3, s: 1)],
      ));
      expect(o.change, PublishChange.completed);
    });

    test('any fail is a retake, never a pushback', () {
      final o = evaluatePublish(_student(
        y: 3,
        s: 1,
        papers: ['a', 'b', 'c', 'd'],
        stored: [
          _sat('a', 10, y: 3, s: 1),
          _sat('b', 20, y: 3, s: 1),
          _sat('c', 30, y: 3, s: 1),
          _sat('d', 90, y: 3, s: 1),
        ],
      ));
      expect(o.change, PublishChange.retake);
    });

    test('a retake carried from before keeps the course open', () {
      final o = evaluatePublish(_student(
        type: ProgramType.diplomaDirectNursing,
        y: 3,
        s: 2,
        papers: ['a'],
        units: [_unit('old', 30)],
        stored: [_sat('a', 90, y: 3, s: 2)],
      ));
      expect(o.change, PublishChange.retake);
    });

    test('a student already on retake who passes now completes', () {
      final o = evaluatePublish(_student(
        status: StudentStatus.retake,
        y: 3,
        s: 1,
        papers: ['a'],
        units: [_unit('a', 30)],
        stored: [_sat('a', 60, y: 3, s: 1, sitting: 1, attempt: 2)],
      ));
      expect(o.change, PublishChange.completed);
    });

    test('a student already on retake who fails again stays as they are', () {
      final o = evaluatePublish(_student(
        status: StudentStatus.retake,
        y: 3,
        s: 1,
        papers: ['a'],
        units: [_unit('a', 30)],
        stored: [_sat('a', 40, y: 3, s: 1, sitting: 1, attempt: 2)],
      ));
      expect(o.change, PublishChange.none);
    });
  });

  group('termination', () {
    test('a third failed attempt ends the course, even at the gate', () {
      final o = evaluatePublish(_student(
        y: 2,
        s: 2,
        papers: ['a'],
        stored: [
          _sat('a', 30, y: 1, s: 1, sitting: 1, attempt: 1),
          _sat('a', 40, y: 1, s: 2, sitting: 2, attempt: 2),
          _sat('a', 20, y: 2, s: 2, sitting: 3, attempt: 3),
        ],
      ));
      expect(o.change, PublishChange.termination);
      expect(o.reason, contains('third time'));
    });

    test('a missed paper is not an attempt', () {
      final o = evaluatePublish(_student(
        y: 1,
        s: 2,
        papers: ['a'],
        stored: [
          _sat('a', 30, y: 1, s: 1, sitting: 1, attempt: 1),
          UhpabAttempt.missed(
            subjectId: 'a',
            subjectName: 'A',
            year: 1,
            semester: 1,
            sitting: 2,
            sittingYear: 1,
            sittingSemester: 1,
          ),
          _sat('a', 20, y: 1, s: 2, sitting: 3, attempt: 2),
        ],
      ));
      expect(o.change, PublishChange.none);
    });

    test('a pass on the third attempt does not terminate', () {
      final o = evaluatePublish(_student(
        y: 1,
        s: 2,
        papers: ['a'],
        stored: [
          _sat('a', 30, y: 1, s: 1, sitting: 1, attempt: 1),
          _sat('a', 40, y: 1, s: 1, sitting: 2, attempt: 2),
          _sat('a', 55, y: 1, s: 2, sitting: 3, attempt: 3),
        ],
      ));
      expect(o.change, PublishChange.none);
    });
  });

  group('who changes', () {
    final threeFails = [
      _sat('a', 10, y: 1, s: 1),
      _sat('b', 10, y: 1, s: 1),
      _sat('c', 10, y: 1, s: 1),
    ];

    test('only an enrolled student', () {
      for (final status in [
        StudentStatus.onLeave,
        StudentStatus.completedCourse,
        StudentStatus.transferredOut,
        StudentStatus.courseTerminated,
        StudentStatus.suspended,
        StudentStatus.archived,
        StudentStatus.graduated,
      ]) {
        final o = evaluatePublish(_student(
          status: status,
          y: 1,
          s: 1,
          papers: ['a', 'b', 'c'],
          stored: threeFails,
        ));
        expect(o.change, PublishChange.none);
        // Their results are still published.
        expect(o.toPublish, hasLength(3));
      }
    });

    test('not to the status they already have', () {
      final o = evaluatePublish(_student(
        status: StudentStatus.pushedBack,
        y: 1,
        s: 1,
        papers: ['a', 'b', 'c'],
        stored: threeFails,
      ));
      expect(o.change, PublishChange.none);
    });

    test('a pushed-back student can still be terminated', () {
      final o = evaluatePublish(_student(
        status: StudentStatus.pushedBack,
        y: 1,
        s: 2,
        papers: ['a'],
        stored: [
          _sat('a', 30, y: 1, s: 1, sitting: 1, attempt: 1),
          _sat('a', 30, y: 1, s: 1, sitting: 2, attempt: 2),
          _sat('a', 30, y: 1, s: 2, sitting: 3, attempt: 3),
        ],
      ));
      expect(o.change, PublishChange.termination);
    });
  });

  group('what is published', () {
    test('unpublished entries of this sitting only', () {
      final o = evaluatePublish(_student(
        y: 1,
        s: 2,
        papers: ['a', 'b'],
        stored: [
          _sat('a', 70, y: 1, s: 2),
          _sat('b', 70, y: 1, s: 2, published: true),
          _sat('c', 70, y: 1, s: 1),
        ],
      ));
      expect(o.toPublish.map((a) => a.subjectId), ['a']);
    });

    test('running it again does nothing more', () {
      final o = evaluatePublish(_student(
        y: 1,
        s: 1,
        papers: ['a', 'b'],
        stored: [
          _sat('a', 70, y: 1, s: 1, published: true),
          UhpabAttempt.missed(
            subjectId: 'b',
            subjectName: 'B',
            year: 1,
            semester: 1,
            sitting: 1,
            sittingYear: 1,
            sittingSemester: 1,
          ).asPublished(),
        ],
      ));
      expect(o.hasWork, isFalse);
    });
  });

  group('the log and the summary', () {
    test('every automatic change is logged with its reason', () {
      final o = evaluatePublish(_student(
        y: 1,
        s: 1,
        papers: ['a', 'b', 'c'],
        stored: [_sat('a', 10, y: 1, s: 1), _sat('b', 10, y: 1, s: 1)],
      ));
      final log = o.logEntries(_key);
      expect(log.map((e) => e.kind), [LogKind.missed, LogKind.pushback]);
      expect(log.first.reason, contains('C'));
      expect(log.last.reason, contains('3 papers'));
      expect(log.every((e) => e.semesterKey == _key), isTrue);
      expect(log.every((e) => e.personId == 'pers1'), isTrue);
    });

    test('a student with nothing changing is not logged', () {
      final o = evaluatePublish(_student(
        y: 1,
        s: 1,
        papers: ['a'],
        stored: [_sat('a', 70, y: 1, s: 1, published: true)],
      ));
      expect(o.logEntries(_key), isEmpty);
    });

    test('the headline counts changes and retakes', () {
      PublishStudent named(String id, String name, ProgramType type) {
        final base = _student(
          type: type,
          y: 1,
          s: 1,
          papers: ['a', 'b', 'c'],
          stored: [
            _sat('a', 10, y: 1, s: 1),
            _sat('b', 10, y: 1, s: 1),
            _sat('c', 10, y: 1, s: 1),
          ],
        );
        return PublishStudent(
          id: id,
          personId: id,
          admissionNumber: id,
          name: name,
          programType: base.programType,
          status: base.status,
          registration: base.registration,
          ledger: base.ledger,
        );
      }

      final plan = PublishPlan([
        evaluatePublish(named('s1', 'Ann', ProgramType.certificateNursing)),
        evaluatePublish(named('s2', 'Ben', ProgramType.certificateMidwifery)),
        evaluatePublish(_student(
          y: 1,
          s: 1,
          papers: ['a'],
          stored: [_sat('a', 70, y: 1, s: 1)],
        )),
      ]);
      expect(plan.withChange(PublishChange.pushback).map((o) => o.student.name),
          ['Ann', 'Ben']);
      expect(plan.headline, '2 pushbacks, 6 retakes');
      expect(plan.work, hasLength(3));
    });

    test('nothing to do reads plainly', () {
      expect(const PublishPlan([]).headline, 'No automatic changes');
    });
  });
}
