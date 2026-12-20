import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/data/models/uhpab.dart';
import 'package:configsch_mobile_app/data/models/uhpab_attempt.dart';
import 'package:configsch_mobile_app/data/models/uhpab_registration.dart';

UhpabUnit _unit(String id, double mark, {int y = 1, int s = 1}) => UhpabUnit(
      subjectId: id,
      subjectName: id.toUpperCase(),
      year: y,
      semester: s,
      mark: mark,
    );

UhpabAttempt _sat(
  String id,
  int sitting,
  int attempt,
  double mark, {
  int y = 1,
  int s = 1,
  int sy = 1,
  int ss = 1,
}) =>
    UhpabAttempt.sat(
      subjectId: id,
      subjectName: id.toUpperCase(),
      year: y,
      semester: s,
      sitting: sitting,
      sittingYear: sy,
      sittingSemester: ss,
      mark: mark,
      attempt: attempt,
    );

UhpabAttempt _missed(String id, int sitting, {int sy = 1, int ss = 1}) =>
    UhpabAttempt.missed(
      subjectId: id,
      subjectName: id.toUpperCase(),
      year: 1,
      semester: 1,
      sitting: sitting,
      sittingYear: sy,
      sittingSemester: ss,
    );

void main() {
  group('UhpabAttempt', () {
    test('the outcome follows the mark', () {
      expect(_sat('a', 1, 1, 49.9).outcome, SittingOutcome.fail);
      expect(_sat('a', 1, 1, 50).outcome, SittingOutcome.pass);
    });

    test('the ID is the subject and the sitting', () {
      expect(_sat('a', 3, 2, 60).id, 'a_3');
    });

    test('a missed paper has no mark and no attempt', () {
      final missed = _missed('a', 1);
      expect(missed.mark, isNull);
      expect(missed.attempt, isNull);
      expect(missed.outcome.usesAttempt, isFalse);
      expect(missed.toMap().containsKey('mark'), isFalse);
      expect(missed.toMap().containsKey('attempt'), isFalse);
      expect(missed.summary, 'Missed');
    });

    test('a sat paper survives a round trip through its map', () {
      final a = _sat('a', 2, 2, 55.5, y: 1, s: 2, sy: 2, ss: 1);
      final back = UhpabAttempt.fromMap(a.toMap());
      expect(back.id, a.id);
      expect(back.mark, 55.5);
      expect(back.attempt, 2);
      expect(back.outcome, SittingOutcome.pass);
      expect(back.sittingYear, 2);
      expect(back.summary, '55.5 · Pass');
    });
  });

  group('AttemptsLedger', () {
    test('an existing mark becomes attempt 1', () {
      final l = AttemptsLedger.merge(
        stored: [],
        units: [_unit('a', 45), _unit('b', 70)],
      );
      expect(l.attemptsUsed('a'), 1);
      expect(l.failedAttempts('a'), 1);
      expect(l.passed('b'), isTrue);
      expect(l.nextAttempt('a'), 2);
      expect(l.nextSitting('a'), 1);
      expect(l.carried().map((a) => a.subjectId), ['a']);
    });

    test('a stored attempt 1 is not counted twice with the old mark', () {
      final l = AttemptsLedger.merge(
        stored: [_sat('a', 1, 1, 45)],
        units: [_unit('a', 45)],
      );
      expect(l.attemptsUsed('a'), 1);
    });

    test('a passed retake is no longer carried', () {
      final l = AttemptsLedger.merge(
        stored: [_sat('a', 1, 2, 62, sy: 2)],
        units: [_unit('a', 45)],
      );
      expect(l.attemptsUsed('a'), 2);
      expect(l.passed('a'), isTrue);
      expect(l.carried(), isEmpty);
    });

    test('a missed paper uses no attempt but is carried', () {
      final l = AttemptsLedger.merge(stored: [_missed('a', 1)]);
      expect(l.attemptsUsed('a'), 0);
      expect(l.failedAttempts('a'), 0);
      expect(l.carried(), hasLength(1));
      expect(l.nextAttempt('a'), 1);
    });

    test('three failed attempts end the paper; a missed one does not count',
        () {
      final l = AttemptsLedger.merge(stored: [
        _sat('a', 1, 1, 30),
        _missed('a', 2),
        _sat('a', 3, 2, 40),
        _sat('a', 4, 3, 20),
      ]);
      expect(l.failedAttempts('a'), 3);
      expect(l.exhausted('a'), isTrue);
      expect(l.carried(), isEmpty);
      expect(l.nextSitting('a'), 5);
    });

    test('two failed attempts and a missed paper are not yet exhausted', () {
      final l = AttemptsLedger.merge(stored: [
        _sat('a', 1, 1, 30),
        _missed('a', 2),
        _sat('a', 3, 2, 40),
      ]);
      expect(l.exhausted('a'), isFalse);
      expect(l.carried(), hasLength(1));
      expect(l.nextAttempt('a'), 3);
    });

    test('a sitting is recorded for a class; an old mark never is', () {
      final l = AttemptsLedger.merge(
        stored: [_sat('a', 1, 1, 30, sy: 2, ss: 1)],
        units: [_unit('b', 40)],
      );
      expect(l.recordedFor('a', 2, 1), isTrue);
      expect(l.recordedFor('a', 2, 2), isFalse);
      expect(l.recordedFor('b', 1, 1), isFalse);
    });
  });

  group('UhpabRegistration', () {
    final ledger = AttemptsLedger.merge(
      stored: [],
      units: [_unit('old', 40), _unit('done', 80)],
    );
    const current = [
      PaperRef(id: 'c1', name: 'Zeta', year: 2, semester: 1),
      PaperRef(id: 'c2', name: 'Alpha', year: 2, semester: 1),
      PaperRef(id: 'done', name: 'DONE', year: 2, semester: 1),
    ];

    test('pre-fills the class papers, then the carried retakes', () {
      final c = UhpabRegistration.candidates(current: current, ledger: ledger);
      // A paper already passed is left off.
      expect(c.map((p) => p.subjectId), ['c2', 'c1', 'old']);
      expect(c.first.retake, isFalse);
      expect(c.last.retake, isTrue);
    });

    test('a paper out of attempts is not offered', () {
      final spent = AttemptsLedger.merge(stored: [
        _sat('c1', 1, 1, 10),
        _sat('c1', 2, 2, 10),
        _sat('c1', 3, 3, 10),
      ]);
      final c = UhpabRegistration.candidates(current: current, ledger: spent);
      expect(c.map((p) => p.subjectId), ['c2', 'done']);
    });

    test('is for one semester and one class and survives a round trip', () {
      final reg = UhpabRegistration(
        semesterKey: '2027-01-11',
        sittingYear: 2,
        sittingSemester: 1,
        papers: UhpabRegistration.candidates(
          current: current,
          ledger: ledger,
        ),
      );
      final back = UhpabRegistration.fromRecord(
        {'studentNumber': 'X', ...reg.toMap()},
      )!;
      expect(back.semesterKey, '2027-01-11');
      expect(back.isFor(2, 1), isTrue);
      expect(back.isFor(2, 2), isFalse);
      expect(back.has('old'), isTrue);
      expect(back.has('other'), isFalse);
      expect(back.papers, hasLength(3));
    });

    test('nothing stored means no registration', () {
      expect(UhpabRegistration.fromRecord(null), isNull);
    });
  });
}
