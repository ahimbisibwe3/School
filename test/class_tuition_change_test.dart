import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/circular_requirement.dart';
import 'package:school_app/data/models/class_setup.dart';
import 'package:school_app/data/models/class_tuition_change.dart';
import 'package:school_app/data/models/fee_line.dart';

void main() {
  const gloves = CircularRequirement(id: 'r1', name: 'Gloves', quantity: '2 boxes');
  const base = ClassSetup(
    tuition: 1500000,
    lines: [
      FeeLine(name: 'Tuition', amount: 1200000),
      FeeLine(name: 'Functional fees', amount: 300000),
    ],
    requirements: [gloves],
  );

  test('a first save says so', () {
    expect(ClassTuitionChange.describe(null, base),
        ['Class set up for the first time.']);
  });

  test('nothing changed gives no lines', () {
    expect(ClassTuitionChange.describe(base, base), isEmpty);
  });

  test('says what changed in fee lines, items and auto-confirm', () {
    const next = ClassSetup(
      tuition: 1600000,
      lines: [
        FeeLine(name: 'Tuition', amount: 1300000),
        FeeLine(name: 'Library', amount: 300000),
      ],
      requirements: [
        CircularRequirement(id: 'r1', name: 'Gloves', quantity: '3 boxes'),
        CircularRequirement(id: 'r2', name: 'Apron', quantity: '1'),
      ],
      autoConfirm: true,
    );
    final lines = ClassTuitionChange.describe(base, next);
    expect(lines, contains('Tuition changed from 1500000 to 1600000 UGX.'));
    expect(lines, contains('Fee line Tuition changed from 1200000 to 1300000 UGX.'));
    expect(lines, contains('Fee line added: Library, 300000 UGX.'));
    expect(lines, contains('Fee line removed: Functional fees.'));
    expect(lines, contains('Item changed from Gloves, 2 boxes to Gloves, 3 boxes.'));
    expect(lines, contains('Item added: Apron, 1.'));
    expect(lines, contains('Auto-confirm turned on.'));
  });

  test('a snapshot reads back as the same setup', () {
    final change = ClassTuitionChange.fromMap({
      'before': ClassTuitionChange.snapshot(base),
      'after': ClassTuitionChange.snapshot(base),
      'changedBy': 'bur',
    });
    expect(change.before!.tuition, 1500000);
    expect(change.after.requirements.single.id, 'r1');
    expect(change.changedAt, isNull);
    expect(change.changedByName, isEmpty, reason: 'older entries carry no name');
  });

  test('the signer name is read when the entry has one', () {
    final change = ClassTuitionChange.fromMap({
      'before': null,
      'after': ClassTuitionChange.snapshot(base),
      'changedBy': 'bur',
      'changedByName': 'A Bursar',
    });
    expect(change.changedByName, 'A Bursar');
  });
}
