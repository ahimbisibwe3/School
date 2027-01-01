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
  group('final semester', () {
    test('everything passed completes the course', () {
      final o = evaluatePublish(hStudent(
        y: 3,
        s: 1,
        papers: ['a'],
        stored: [hSat('a', 70, y: 3, s: 1)],
      ));
      expect(o.change, PublishChange.completed);
    });

    test('any fail is a retake, never a pushback', () {
      final o = evaluatePublish(hStudent(
        y: 3,
        s: 1,
        papers: ['a', 'b', 'c', 'd'],
        stored: [
          hSat('a', 10, y: 3, s: 1),
          hSat('b', 20, y: 3, s: 1),
          hSat('c', 30, y: 3, s: 1),
          hSat('d', 90, y: 3, s: 1),
        ],
      ));
      expect(o.change, PublishChange.retake);
    });

    test('a retake carried from before keeps the course open', () {
      final o = evaluatePublish(hStudent(
        type: ProgramType.diplomaDirectNursing,
        y: 3,
        s: 2,
        papers: ['a'],
        units: [unit('old', 30)],
        stored: [hSat('a', 90, y: 3, s: 2)],
      ));
      expect(o.change, PublishChange.retake);
    });

    test('a student already on retake who passes now completes', () {
      final o = evaluatePublish(hStudent(
        status: StudentStatus.retake,
        y: 3,
        s: 1,
        papers: ['a'],
        units: [unit('a', 30)],
        stored: [hSat('a', 60, y: 3, s: 1, sitting: 1, attempt: 2)],
      ));
      expect(o.change, PublishChange.completed);
    });

    test('a student already on retake who fails again stays as they are', () {
      final o = evaluatePublish(hStudent(
        status: StudentStatus.retake,
        y: 3,
        s: 1,
        papers: ['a'],
        units: [unit('a', 30)],
        stored: [hSat('a', 40, y: 3, s: 1, sitting: 1, attempt: 2)],
      ));
      expect(o.change, PublishChange.none);
    });
  });
}
