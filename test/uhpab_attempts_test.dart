// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/uhpab.dart';
import 'package:school_app/data/models/uhpab_attempt.dart';
import 'package:school_app/data/models/uhpab_registration.dart';
import 'uhpab_attempts_helpers.dart';

void main() {
  group('UhpabAttempt', () {
    test('the outcome follows the mark', () {
      expect(hSat('a', 1, 1, 49.9).outcome, SittingOutcome.fail);
      expect(hSat('a', 1, 1, 50).outcome, SittingOutcome.pass);
    });

    test('the ID is the subject and the sitting', () {
      expect(hSat('a', 3, 2, 60).id, 'a_3');
    });

    test('a missed paper has no mark and no attempt', () {
      final missed = hMissed('a', 1);
      expect(missed.mark, isNull);
      expect(missed.attempt, isNull);
      expect(missed.outcome.usesAttempt, isFalse);
      expect(missed.toMap().containsKey('mark'), isFalse);
      expect(missed.toMap().containsKey('attempt'), isFalse);
      expect(missed.summary, 'Missed');
    });

    test('a sat paper survives a round trip through its map', () {
      final a = hSat('a', 2, 2, 55.5, y: 1, s: 2, sy: 2, ss: 1);
      final back = UhpabAttempt.fromMap(a.toMap());
      expect(back.id, a.id);
      expect(back.mark, 55.5);
      expect(back.attempt, 2);
      expect(back.outcome, SittingOutcome.pass);
      expect(back.sittingYear, 2);
      expect(back.summary, '55.5 · Pass');
    });
  });
}
