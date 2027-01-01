// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/data/models/balance_suggestion.dart';
import 'package:school_app/data/models/circular_class.dart';
import 'package:school_app/data/models/carried_balance.dart';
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
              semester: id, paymentNumber: 'PN12345', items: {
                for (final e in brought.entries)
                  e.key: e.value ? CircularReceipt.all : 0,
              }),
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
