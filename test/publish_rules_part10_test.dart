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
  group('the log and the summary', () {
    test('every automatic change is logged with its reason', () {
      final o = evaluatePublish(hStudent(
        y: 1,
        s: 1,
        papers: ['a', 'b', 'c'],
        stored: [hSat('a', 10, y: 1, s: 1), hSat('b', 10, y: 1, s: 1)],
      ));
      final log = o.logEntries(key);
      expect(log.map((e) => e.kind), [LogKind.missed, LogKind.pushback]);
      expect(log.first.reason, contains('C'));
      expect(log.last.reason, contains('3 papers'));
      expect(log.every((e) => e.semesterKey == key), isTrue);
      expect(log.every((e) => e.personId == 'pers1'), isTrue);
    });

    test('a student with nothing changing is not logged', () {
      final o = evaluatePublish(hStudent(
        y: 1,
        s: 1,
        papers: ['a'],
        stored: [hSat('a', 70, y: 1, s: 1, published: true)],
      ));
      expect(o.logEntries(key), isEmpty);
    });

    test('the headline counts changes and retakes', () {
      PublishStudent named(String id, String name, ProgramType type) {
        final base = hStudent(
          type: type,
          y: 1,
          s: 1,
          papers: ['a', 'b', 'c'],
          stored: [
            hSat('a', 10, y: 1, s: 1),
            hSat('b', 10, y: 1, s: 1),
            hSat('c', 10, y: 1, s: 1),
          ],
        );
        return PublishStudent(
          id: id,
          personId: id,
          admissionNumber: id,
          name: name,
          programType: base.programType,
          status: base.status,
          registration: base.registration,
          ledger: base.ledger,
        );
      }

      final plan = PublishPlan([
        evaluatePublish(named('s1', 'Ann', ProgramType.certificateNursing)),
        evaluatePublish(named('s2', 'Ben', ProgramType.certificateMidwifery)),
        evaluatePublish(hStudent(
          y: 1,
          s: 1,
          papers: ['a'],
          stored: [hSat('a', 70, y: 1, s: 1)],
        )),
      ]);
      expect(plan.withChange(PublishChange.pushback).map((o) => o.student.name),
          ['Ann', 'Ben']);
      expect(plan.headline, '2 pushbacks, 6 retakes');
      expect(plan.work, hasLength(3));
    });

    test('nothing to do reads plainly', () {
      expect(const PublishPlan([]).headline, 'No automatic changes');
    });
  });
}
