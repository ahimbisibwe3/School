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
  group('what is published', () {
    test('unpublished entries of this sitting only', () {
      final o = evaluatePublish(hStudent(
        y: 1,
        s: 2,
        papers: ['a', 'b'],
        stored: [
          hSat('a', 70, y: 1, s: 2),
          hSat('b', 70, y: 1, s: 2, published: true),
          hSat('c', 70, y: 1, s: 1),
        ],
      ));
      expect(o.toPublish.map((a) => a.subjectId), ['a']);
    });

    test('running it again does nothing more', () {
      final o = evaluatePublish(hStudent(
        y: 1,
        s: 1,
        papers: ['a', 'b'],
        stored: [
          hSat('a', 70, y: 1, s: 1, published: true),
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
}
