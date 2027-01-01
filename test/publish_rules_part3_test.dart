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
  group('pushback before the gate', () {
    test('three papers failed in the semester push a student back', () {
      final o = evaluatePublish(hStudent(
        y: 1,
        s: 1,
        papers: ['a', 'b', 'c', 'd'],
        stored: [
          hSat('a', 30, y: 1, s: 1),
          hSat('b', 49, y: 1, s: 1),
          hSat('c', 10, y: 1, s: 1),
          hSat('d', 80, y: 1, s: 1),
        ],
      ));
      expect(o.change, PublishChange.pushback);
      expect(o.reason, contains('3 papers'));
    });

    test('two failed papers are only retakes', () {
      final o = evaluatePublish(hStudent(
        y: 1,
        s: 1,
        papers: ['a', 'b', 'c'],
        stored: [
          hSat('a', 30, y: 1, s: 1),
          hSat('b', 49, y: 1, s: 1),
          hSat('c', 80, y: 1, s: 1),
        ],
      ));
      expect(o.change, PublishChange.none);
      expect(o.retakesCarried, 2);
    });

    test('a missed paper counts toward the three', () {
      final o = evaluatePublish(hStudent(
        y: 1,
        s: 2,
        papers: ['a', 'b', 'c'],
        stored: [
          hSat('a', 30, y: 1, s: 2),
          hSat('b', 20, y: 1, s: 2),
        ],
      ));
      expect(o.missed, hasLength(1));
      expect(o.change, PublishChange.pushback);
    });

    test('a failed retake counts toward the three', () {
      final o = evaluatePublish(hStudent(
        y: 2,
        s: 1,
        papers: ['old', 'b', 'c'],
        units: [unit('old', 40)],
        stored: [
          hSat('old', 30, y: 2, s: 1, sitting: 1, attempt: 2),
          hSat('b', 20, y: 2, s: 1),
          hSat('c', 10, y: 2, s: 1),
        ],
      ));
      expect(o.change, PublishChange.pushback);
    });

    test('a pass takes a retake off the count', () {
      final o = evaluatePublish(hStudent(
        y: 2,
        s: 1,
        papers: ['old', 'b', 'c'],
        units: [unit('old', 40)],
        stored: [
          hSat('old', 65, y: 2, s: 1, sitting: 1, attempt: 2),
          hSat('b', 20, y: 2, s: 1),
          hSat('c', 10, y: 2, s: 1),
        ],
      ));
      expect(o.change, PublishChange.none);
    });
  });
}
