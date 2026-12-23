import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/data/models/balance_suggestion.dart';
import 'package:school_app/data/models/circular_class.dart';
import 'package:school_app/data/models/circular_issue.dart';
import 'package:school_app/data/models/circular_plan.dart';
import 'package:school_app/data/models/circular_receipt.dart';
import 'package:school_app/data/models/student_fee.dart';
import 'package:school_app/screens/bursar/circular/balance_rows.dart';

const now = '20270905-0900-student-PN12345';
const before = '20270105-0900-class-DNE-Y1';

StudentFee fee(int year, int semester, int owed, {String code = 'PN12345'}) =>
    StudentFee(
      id: StudentFee.idFor(code, year, semester),
      paymentNumber: code,
      admissionNumber: '',
      name: 'Mary',
      programType: ProgramType.diplomaExtensionNursing,
      year: year,
      semester: semester,
      tuition: 1000000,
      paid: 1000000 - owed,
    );

CircularClass target(int year, int semester) => CircularClass(
      programType: ProgramType.diplomaExtensionNursing,
      year: year,
      semester: semester,
      label: 'DNE',
      lines: const [],
      plan: const CircularPlan(startMinimum: 0),
      requirements: const [],
    );

EarlierCircular given(String id, List<Map<String, String>> reqs,
        {Map<String, bool>? brought}) =>
    EarlierCircular(
      CircularIssue(
        semester: id,
        paymentNumber: 'PN12345',
        kind: IssueKind.built,
        classKey: 'k',
        snapshot: {'class': {'requirements': reqs}},
      ),
      brought == null
          ? null
          : CircularReceipt(
              semester: id, paymentNumber: 'PN12345', items: brought),
    );

BalanceSuggestion suggest(
  List<StudentFee> fees, {
  int year = 1,
  int semester = 2,
  List<EarlierCircular> earlier = const [],
}) =>
    BalanceSuggestion.from(
      semester: now,
      paymentNumber: 'PN12345',
      block: target(year, semester),
      fees: fees,
      earlier: earlier,
    );

void main() {
  rowsTest();
  group('tuition', () {
    test('is what was left on the newest record before this class', () {
      final s = suggest([fee(1, 1, 300000), fee(1, 2, 900000)]);
      expect(s.tuitionBehind, 300000);
      expect(s.tuitionFrom, 'Year 1, semester 1');
    });

    test('is nothing for a student who paid up, or has no earlier record', () {
      expect(suggest([fee(1, 1, 0)]).tuitionBehind, 0);
      expect(suggest([fee(1, 1, -50000)]).tuitionBehind, 0);
      final none = suggest([fee(1, 2, 400000)]);
      expect(none.tuitionBehind, 0);
      expect(none.tuitionFrom, isNull);
    });

    test('ignores other students', () {
      expect(suggest([fee(1, 1, 300000, code: 'OTHER1')]).tuitionBehind, 0);
    });

    test('a later year counts as later than an earlier year', () {
      final s = suggest([fee(1, 2, 200000), fee(2, 1, 0)], year: 2, semester: 2);
      expect(s.tuitionBehind, 0);
      expect(s.tuitionFrom, 'Year 2, semester 1');
    });
  });

  group('requirements', () {
    const reqs = [
      {'id': 'r1', 'name': 'Gloves', 'quantity': '2 boxes'},
      {'id': 'r2', 'name': 'Brooms', 'quantity': 'two'},
    ];

    test('are those an earlier circular listed and he has not brought', () {
      final s = suggest([], earlier: [given(before, reqs, brought: {'r1': true})]);
      expect(s.requirementsBehind.single.name, 'Brooms');
      expect(s.requirementsBehind.single.quantity, 1);
    });

    test('with no receipt, everything listed is still behind', () {
      final s = suggest([], earlier: [given(before, reqs)]);
      expect(s.requirementsBehind.map((i) => i.name), ['Gloves', 'Brooms']);
      expect(s.requirementsBehind.first.quantity, 2);
    });

    test('add up by name across circulars; later or uploaded ones are skipped', () {
      final s = suggest([], earlier: [
        given(before, reqs),
        given('20270301-0900-class-DNE-Y1', reqs),
        given('20271001-0900-class-DNE-Y1', reqs),
      ]);
      expect(s.requirementsBehind.first.quantity, 4);
      const file = CircularIssue(
        semester: before, paymentNumber: 'PN12345',
        kind: IssueKind.file, classKey: 'k',
      );
      expect(suggest([], earlier: [const EarlierCircular(file)]).requirementsBehind,
          isEmpty);
    });
  });

  test('becomes a balance the Bursar can save', () {
    final clear = suggest([fee(1, 1, 0)]).toBalance(now, 'PN12345');
    expect(clear.isClear, isTrue);
    final owing = suggest([fee(1, 1, 300000)],
        earlier: [given(before, [{'id': 'r1', 'name': 'Gloves', 'quantity': '2'}])])
        .toBalance(now, 'PN12345');
    expect(owing.tuitionClear, isFalse);
    expect(owing.tuitionBehind, 300000);
    expect(owing.requirementsClear, isFalse);
  });
}

void rowsTest() {
  test('balance rows carry a suggestion for each student', () {
    final rows = balanceRows(
      [fee(1, 1, 300000), fee(1, 1, 0, code: 'OTHER1')],
      const {},
      semester: now,
      earlier: {
        'PN12345': [
          given(before, [
            {'id': 'r1', 'name': 'Gloves', 'quantity': '2'},
          ]),
        ],
      },
    );
    final mine = rows.firstWhere((r) => r.paymentNumber == 'PN12345');
    expect(mine.suggestion!.tuitionBehind, 300000);
    expect(mine.suggestion!.requirementsBehind.single.name, 'Gloves');
    final other = rows.firstWhere((r) => r.paymentNumber == 'OTHER1');
    expect(other.suggestion!.tuitionBehind, 0);
    expect(other.suggestion!.requirementsKnown, isFalse);
  });
}
