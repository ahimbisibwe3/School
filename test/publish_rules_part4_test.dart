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
  group('carried papers and practicals', () {
    test('papers carried from earlier semesters count toward the three', () {
      final o = evaluatePublish(hStudent(
        y: 1,
        s: 2,
        papers: ['a', 'b'],
        units: [unit('old1', 30), unit('old2', 20)],
        stored: [hSat('a', 80, y: 1, s: 2), hSat('b', 40, y: 1, s: 2)],
      ));
      expect(o.change, PublishChange.pushback);
      expect(o.reason, contains('3 papers'));
    });

    test('a single practical retake is a pushback', () {
      final o = evaluatePublish(hStudent(
        y: 1,
        s: 1,
        papers: ['a', 'prac'],
        practical: {'prac'},
        stored: [hSat('a', 80, y: 1, s: 1), hSat('prac', 30, y: 1, s: 1)],
      ));
      expect(o.change, PublishChange.pushback);
      expect(o.reason, contains('practical'));
    });

    test('a retake in a theory paper alone is not', () {
      final o = evaluatePublish(hStudent(
        y: 1,
        s: 1,
        papers: ['a', 'prac'],
        practical: {'prac'},
        stored: [hSat('a', 30, y: 1, s: 1), hSat('prac', 80, y: 1, s: 1)],
      ));
      expect(o.change, PublishChange.none);
      expect(o.retakesCarried, 1);
    });

    test('a practical retake in the final semester stays a retake', () {
      final o = evaluatePublish(hStudent(
        y: 3,
        s: 1,
        papers: ['a', 'prac'],
        practical: {'prac'},
        stored: [hSat('a', 80, y: 3, s: 1), hSat('prac', 30, y: 3, s: 1)],
      ));
      expect(o.change, PublishChange.retake);
    });
  });
}
