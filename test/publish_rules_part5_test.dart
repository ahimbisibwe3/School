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
  group('gate semester', () {
    test('any retake is a pushback', () {
      final o = evaluatePublish(hStudent(
        y: 2,
        s: 2,
        papers: ['a', 'b'],
        stored: [hSat('a', 80, y: 2, s: 2), hSat('b', 49, y: 2, s: 2)],
      ));
      expect(o.change, PublishChange.pushback);
      expect(o.reason, contains('Gate semester'));
    });

    test('a retake carried from earlier still counts at the gate', () {
      final o = evaluatePublish(hStudent(
        y: 2,
        s: 2,
        papers: ['a'],
        units: [unit('old', 30)],
        stored: [hSat('a', 80, y: 2, s: 2)],
      ));
      expect(o.change, PublishChange.pushback);
    });

    test('everything passed goes through', () {
      final o = evaluatePublish(hStudent(
        y: 2,
        s: 2,
        papers: ['a', 'b'],
        stored: [hSat('a', 80, y: 2, s: 2), hSat('b', 50, y: 2, s: 2)],
      ));
      expect(o.change, PublishChange.none);
    });

    test('each track has its own gate', () {
      PublishChange at(ProgramType type, int y, int s) => evaluatePublish(
            hStudent(
              type: type,
              y: y,
              s: s,
              papers: ['a'],
              stored: [hSat('a', 20, y: y, s: s)],
            ),
          ).change;
      expect(at(ProgramType.diplomaDirectNursing, 3, 1), PublishChange.pushback);
      expect(at(ProgramType.diplomaDirectNursing, 2, 2), PublishChange.none);
      expect(
          at(ProgramType.diplomaExtensionMidwifery, 1, 2), PublishChange.pushback);
      expect(at(ProgramType.diplomaExtensionMidwifery, 1, 1), PublishChange.none);
    });
  });
}
