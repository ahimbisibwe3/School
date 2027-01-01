// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/circular.dart';
import 'package:school_app/data/models/circular_class.dart';
import 'package:school_app/data/models/circular_plan.dart';
import 'package:school_app/data/models/circular_publish_check.dart';
import 'package:school_app/data/models/circular_requirement.dart';
import 'package:school_app/data/models/fee_line.dart';

import 'circular_fixtures.dart';
import 'circular_check_helpers.dart';

void main() {
  group('publish problems', () {
    const draft = Circular(
      semester: '20270105-0900-class-DNE-Y1',
      target: 'DNE-Y1',
      title: 'January 2027',
    );

    test('a draft with valid classes can go out', () {
      expect(circularPublishProblems(draft, [dneYear1(), dndYear3()]), isEmpty);
    });

    test('a published circular cannot be published again', () {
      const done = Circular(
        semester: '20270105-0900-class-DNE-Y1',
        target: 'DNE-Y1',
        title: 'January 2027',
        status: CircularStatus.published,
      );
      expect(circularPublishProblems(done, [dneYear1()]), isNotEmpty);
    });

    test('a circular with no classes cannot go out', () {
      expect(circularPublishProblems(draft, []), isNotEmpty);
    });

    test('a bad class names itself', () {
      final bad = hWith(dndYear2(), lines: []);
      final found = circularPublishProblems(draft, [dneYear1(), bad]);
      expect(found, isNotEmpty);
      expect(found.every((p) => p.startsWith('DND (2:2): ')), isTrue);
    });

    test('a saved total that differs from the lines blocks it', () {
      final stale = CircularClass.fromMap(dneYear1().toMap()..['total'] = 5);
      expect(circularPublishProblems(draft, [stale]), isNotEmpty);
    });
  });
}
