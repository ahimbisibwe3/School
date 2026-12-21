import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/circular.dart';
import 'package:school_app/data/models/circular_class.dart';
import 'package:school_app/data/models/circular_plan.dart';
import 'package:school_app/data/models/circular_publish_check.dart';
import 'package:school_app/data/models/circular_requirement.dart';
import 'package:school_app/data/models/fee_line.dart';

import 'circular_fixtures.dart';

CircularClass _with(
  CircularClass c, {
  List<FeeLine>? lines,
  CircularPlan? plan,
  List<CircularRequirement>? requirements,
  String? label,
}) =>
    CircularClass(
      programType: c.programType,
      year: c.year,
      semester: c.semester,
      label: label ?? c.label,
      lines: lines ?? c.lines,
      plan: plan ?? c.plan,
      requirements: requirements ?? c.requirements,
    );

void main() {
  group('class problems', () {
    test('the three January classes are clean', () {
      for (final c in [dneYear1(), dndYear3(), dndYear2()]) {
        expect(c.problems, isEmpty);
      }
    });

    test('no lines, a blank name or a negative amount are refused', () {
      expect(_with(dndYear2(), lines: []).problems, isNotEmpty);
      expect(
        _with(dndYear2(), lines: [const FeeLine(name: ' ', amount: 1)]).problems,
        isNotEmpty,
      );
      expect(
        _with(dndYear2(), lines: [const FeeLine(name: 'x', amount: -1)]).problems,
        isNotEmpty,
      );
    });

    test('more than 30 lines is refused', () {
      final many = [for (var i = 0; i < 31; i++) FeeLine(name: 'L$i', amount: 1)];
      expect(_with(dndYear2(), lines: many).problems, isNotEmpty);
    });

    test('a heading must be 1 to 40 letters', () {
      expect(_with(dndYear2(), label: '').problems, isNotEmpty);
      expect(_with(dndYear2(), label: 'x' * 41).problems, isNotEmpty);
    });

    test('the plan cannot ask for more than the total', () {
      final over = januaryPlan(1755000); // plus a 500,000 instalment
      expect(_with(dndYear2(), plan: over).problems, isNotEmpty);
      const start = CircularPlan(startMinimum: 2000000);
      expect(_with(dndYear2(), plan: start).problems, isNotEmpty);
    });

    test('an instalment needs an amount and a real date', () {
      const plan = CircularPlan(
        startMinimum: 1000000,
        instalments: [Instalment(amount: 100, due: '2027-02-30')],
      );
      expect(_with(dndYear2(), plan: plan).problems, isNotEmpty);
    });

    test('requirements need a name and their own id', () {
      const twice = [
        CircularRequirement(id: 'a', name: 'Vim', quantity: '1'),
        CircularRequirement(id: 'a', name: 'Broom', quantity: '2'),
      ];
      expect(_with(dndYear2(), requirements: twice).problems, isNotEmpty);
      const blank = [CircularRequirement(id: 'a', name: '', quantity: '1')];
      expect(_with(dndYear2(), requirements: blank).problems, isNotEmpty);
    });
  });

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
      final bad = _with(dndYear2(), lines: []);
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
