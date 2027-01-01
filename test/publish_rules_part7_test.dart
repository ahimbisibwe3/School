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
  group('termination', () {
    test('a third failed attempt ends the course, even at the gate', () {
      final o = evaluatePublish(hStudent(
        y: 2,
        s: 2,
        papers: ['a'],
        stored: [
          hSat('a', 30, y: 1, s: 1, sitting: 1, attempt: 1),
          hSat('a', 40, y: 1, s: 2, sitting: 2, attempt: 2),
          hSat('a', 20, y: 2, s: 2, sitting: 3, attempt: 3),
        ],
      ));
      expect(o.change, PublishChange.termination);
      expect(o.reason, contains('third time'));
    });

    test('a missed paper is not an attempt', () {
      final o = evaluatePublish(hStudent(
        y: 1,
        s: 2,
        papers: ['a'],
        stored: [
          hSat('a', 30, y: 1, s: 1, sitting: 1, attempt: 1),
          UhpabAttempt.missed(
            subjectId: 'a',
            subjectName: 'A',
            year: 1,
            semester: 1,
            sitting: 2,
            sittingYear: 1,
            sittingSemester: 1,
          ),
          hSat('a', 20, y: 1, s: 2, sitting: 3, attempt: 2),
        ],
      ));
      expect(o.change, PublishChange.none);
    });

    test('a pass on the third attempt does not terminate', () {
      final o = evaluatePublish(hStudent(
        y: 1,
        s: 2,
        papers: ['a'],
        stored: [
          hSat('a', 30, y: 1, s: 1, sitting: 1, attempt: 1),
          hSat('a', 40, y: 1, s: 1, sitting: 2, attempt: 2),
          hSat('a', 55, y: 1, s: 2, sitting: 3, attempt: 3),
        ],
      ));
      expect(o.change, PublishChange.none);
    });
  });
}
