// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/uhpab.dart';
import 'package:school_app/data/models/uhpab_attempt.dart';
import 'package:school_app/data/models/uhpab_registration.dart';
import 'uhpab_attempts_helpers.dart';

void main() {
  group('AttemptsLedger', () {
    test('an existing mark becomes attempt 1', () {
      final l = AttemptsLedger.merge(
        stored: [],
        units: [unit('a', 45), unit('b', 70)],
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
        stored: [hSat('a', 1, 1, 45)],
        units: [unit('a', 45)],
      );
      expect(l.attemptsUsed('a'), 1);
    });

    test('a passed retake is no longer carried', () {
      final l = AttemptsLedger.merge(
        stored: [hSat('a', 1, 2, 62, sy: 2)],
        units: [unit('a', 45)],
      );
      expect(l.attemptsUsed('a'), 2);
      expect(l.passed('a'), isTrue);
      expect(l.carried(), isEmpty);
    });

    test('a missed paper uses no attempt but is carried', () {
      final l = AttemptsLedger.merge(stored: [hMissed('a', 1)]);
      expect(l.attemptsUsed('a'), 0);
      expect(l.failedAttempts('a'), 0);
      expect(l.carried(), hasLength(1));
      expect(l.nextAttempt('a'), 1);
    });

    test('three failed attempts end the paper; a missed one does not count',
        () {
      final l = AttemptsLedger.merge(stored: [
        hSat('a', 1, 1, 30),
        hMissed('a', 2),
        hSat('a', 3, 2, 40),
        hSat('a', 4, 3, 20),
      ]);
      expect(l.failedAttempts('a'), 3);
      expect(l.exhausted('a'), isTrue);
      expect(l.carried(), isEmpty);
      expect(l.nextSitting('a'), 5);
    });

    test('two failed attempts and a missed paper are not yet exhausted', () {
      final l = AttemptsLedger.merge(stored: [
        hSat('a', 1, 1, 30),
        hMissed('a', 2),
        hSat('a', 3, 2, 40),
      ]);
      expect(l.exhausted('a'), isFalse);
      expect(l.carried(), hasLength(1));
      expect(l.nextAttempt('a'), 3);
    });

    test('a sitting is recorded for a class; an old mark never is', () {
      final l = AttemptsLedger.merge(
        stored: [hSat('a', 1, 1, 30, sy: 2, ss: 1)],
        units: [unit('b', 40)],
      );
      expect(l.recordedFor('a', 2, 1), isTrue);
      expect(l.recordedFor('a', 2, 2), isFalse);
      expect(l.recordedFor('b', 1, 1), isFalse);
    });
  });
}
