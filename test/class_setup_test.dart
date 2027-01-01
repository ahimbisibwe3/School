import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/circular_requirement.dart';
import 'package:school_app/data/models/class_setup.dart';
import 'package:school_app/data/models/fee_line.dart';

void main() {
  matchingTests();
  const tuition = FeeLine(name: 'Tuition', amount: 1000000);
  const medical = FeeLine(name: 'Medical', amount: 25000);
  const reams = CircularRequirement(id: 'a', name: 'Reams', quantity: '3');

  test('the tuition is the sum of the lines', () {
    expect(ClassSetup.sum([tuition, medical]), 1025000);
  });

  test('a class saved before lines existed shows one Tuition line', () {
    final old = ClassSetup.fromMap({'tuition': 1450000});
    expect(old.shownLines.single.name, 'Tuition');
    expect(old.shownLines.single.amount, 1450000);
    expect(old.autoConfirm, isFalse);
    expect(old.requirements, isEmpty);
  });

  test('reads lines, requirements and auto-confirm', () {
    final setup = ClassSetup.fromMap({
      'tuition': 1025000,
      'lines': [tuition.toMap(), medical.toMap()],
      'requirements': [reams.toMap()],
      'autoConfirm': true,
    });
    expect(setup.lines.length, 2);
    expect(setup.requirements.single.name, 'Reams');
    expect(setup.autoConfirm, isTrue);
  });

  test('says what is wrong', () {
    expect(ClassSetup.problem([tuition, medical], [reams]), isNull);
    expect(ClassSetup.problem([], []), isNotNull);
    expect(
      ClassSetup.problem([const FeeLine(name: 'Tuition', amount: 0)], []),
      isNotNull,
    );
    expect(ClassSetup.problem([tuition, tuition], []), isNotNull);
    expect(
      ClassSetup.problem(
        [tuition],
        [const CircularRequirement(id: 'b', name: 'Vim', quantity: '')],
      ),
      isNotNull,
    );
  });
}

void matchingTests() {
  group('one item across semesters', () {
    test('plurals, case and units do not make a new item', () {
      expect(CircularRequirement.matchKey('Reams'),
          CircularRequirement.matchKey('ream (white moon)'));
      expect(CircularRequirement.matchKey('Surgical gloves'),
          CircularRequirement.matchKey('surgical  Glove'));
      expect(CircularRequirement.matchKey('Brooms'),
          isNot(CircularRequirement.matchKey('Vim')));
    });

    test('a class cannot list the same item twice', () {
      const tuition = FeeLine(name: 'Tuition', amount: 1000000);
      expect(
        ClassSetup.problem([tuition], const [
          CircularRequirement(id: 'a', name: 'Reams', quantity: '2'),
          CircularRequirement(id: 'b', name: 'ream', quantity: '1'),
        ]),
        contains('listed twice'),
      );
    });
  });
}
