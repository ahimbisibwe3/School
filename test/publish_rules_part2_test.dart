// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/core/constants/track_rules.dart';
import 'package:school_app/data/models/lifecycle_log.dart';
import 'package:school_app/data/models/publish_rules.dart';
import 'package:school_app/data/models/student_status.dart';
import 'package:school_app/data/models/uhpab.dart';
import 'package:school_app/data/models/uhpab_attempt.dart';
import 'package:school_app/data/models/uhpab_registration.dart';
import 'publish_rules_helpers.dart';

void main() {
  group('papers with no result', () {
    test('become missed, published, and use no attempt', () {
      final o = evaluatePublish(hStudent(
        y: 1,
        s: 1,
        papers: ['a', 'b'],
        stored: [hSat('a', 70, y: 1, s: 1)],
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
      final o = evaluatePublish(hStudent(
        y: 1,
        s: 1,
        papers: ['a'],
        stored: [hSat('a', 30, y: 1, s: 1, published: true)],
      ));
      expect(o.missed, isEmpty);
      expect(o.toPublish, isEmpty);
      expect(o.hasWork, isFalse);
    });

    test('a missed retake gets the next sitting number', () {
      final o = evaluatePublish(hStudent(
        y: 1,
        s: 2,
        papers: ['a'],
        stored: [hSat('a', 30, y: 1, s: 1)],
      ));
      expect(o.missed.single.sitting, 2);
    });

    test('an old mark does not count as this sitting', () {
      final o = evaluatePublish(hStudent(
        y: 1,
        s: 2,
        papers: ['a'],
        units: [unit('a', 30)],
      ));
      expect(o.missed, hasLength(1));
      expect(o.missed.single.sitting, 1);
    });
  });
}
