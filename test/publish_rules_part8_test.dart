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
  group('who changes', () {
    final threeFails = [
      hSat('a', 10, y: 1, s: 1),
      hSat('b', 10, y: 1, s: 1),
      hSat('c', 10, y: 1, s: 1),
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
        final o = evaluatePublish(hStudent(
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
      final o = evaluatePublish(hStudent(
        status: StudentStatus.pushedBack,
        y: 1,
        s: 1,
        papers: ['a', 'b', 'c'],
        stored: threeFails,
      ));
      expect(o.change, PublishChange.none);
    });

    test('a pushed-back student can still be terminated', () {
      final o = evaluatePublish(hStudent(
        status: StudentStatus.pushedBack,
        y: 1,
        s: 2,
        papers: ['a'],
        stored: [
          hSat('a', 30, y: 1, s: 1, sitting: 1, attempt: 1),
          hSat('a', 30, y: 1, s: 1, sitting: 2, attempt: 2),
          hSat('a', 30, y: 1, s: 2, sitting: 3, attempt: 3),
        ],
      ));
      expect(o.change, PublishChange.termination);
    });
  });
}
