import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/core/utils/circular_issue_pdf.dart';
import 'package:school_app/core/utils/result_pdf.dart';
import 'package:school_app/data/models/carried_balance.dart';
import 'package:school_app/data/models/circular.dart';
import 'package:school_app/data/models/circular_class.dart';
import 'package:school_app/data/models/circular_dates.dart';
import 'package:school_app/data/models/circular_issue.dart';
import 'package:school_app/data/models/circular_plan.dart';
import 'package:school_app/data/models/circular_requirement.dart';
import 'package:school_app/data/models/fee_line.dart';
import 'package:school_app/data/models/student_draft.dart';

/// The 2026 circular's DNE/DME (1:2) class, from docs/CIRCULAR_BUILD_PLAN.md.
CircularClass dne(int year, int semester) => CircularClass(
  programType: ProgramType.diplomaExtensionNursing,
  year: year,
  semester: semester,
  label: 'DNE/DME ($year:$semester)',
  lines: const [
    FeeLine(name: 'Tuition', amount: 1000000),
    FeeLine(name: 'Clinicals / Domiciliary', amount: 280000),
    FeeLine(name: 'Psychiatric', amount: 250000),
    FeeLine(name: 'Research', amount: 600000),
  ],
  plan: const CircularPlan(
    startMinimum: 1250000,
    instalments: [Instalment(amount: 500000, due: '2027-03-01')],
    clearBy: 'before examinations',
  ),
  requirements: const [
    CircularRequirement(id: 'a', name: 'Surgical gloves', quantity: '2 boxes'),
    CircularRequirement(id: 'b', name: 'Outside brooms', quantity: '2'),
  ],
);

String text(List<int> pdf) => latin1.decode(pdf);

void main() {
  const circular = Circular(
    semester: '2027-01',
    title: 'Semester one 2027',
    status: CircularStatus.published,
    intro: 'Dear parent or guardian,',
    payment: CircularPayment(
      bankName: 'Centenary Bank',
      accountName: 'configsch',
      accountNumber: '3100012345',
    ),
  );

  test('prints the six parts with amounts and the total', () {
    final out = text(
      circularPdf(
        circular,
        [dne(1, 2)],
        dates: const {
          'diplomaExtensionNursing_Y1S2': CircularDates(
            reportingDate: '2027-01-15',
            reportingTime: '17:00',
            note: 'Two weeks at Butabika.',
          ),
        },
      ),
    );
    expect(out.startsWith('%PDF-1.4'), isTrue);
    for (final want in [
      'Communication from the Accounts Office',
      'Semester one 2027',
      '2. School fees: DNE/DME \\(1:2\\)',
      'Clinicals / Domiciliary',
      '2,130,000',
      '1,250,000',
      'By 1 March 2027',
      'Surgical gloves: 2 boxes',
      'Cash is not accepted',
      'Centenary Bank',
      'Report on 15 January 2027 before 5:00 pm.',
      'Two weeks at Butabika.',
    ]) {
      expect(out.contains(want), isTrue, reason: want);
    }
    expect(out.contains('DRAFT'), isFalse);
  });

  test('a draft says so, and a class without dates says it is coming', () {
    final out = text(
      circularPdf(Circular(semester: '2027-01', title: 'Draft'), [dne(1, 2)]),
    );
    expect(out.contains('DRAFT - not yet published'), isTrue);
    expect(out.contains('The reporting date will be announced.'), isTrue);
  });

  test('each class starts a new page', () {
    final out = text(circularPdf(circular, [dne(1, 2), dne(2, 1), dne(3, 1)]));
    expect(RegExp(r'/Count (\d+)').firstMatch(out)![1], '3');
    expect(out.contains('Page 3 of 3'), isTrue);
  });

  test("shows the student's own balance only when given", () {
    final owing = CarriedBalance(
      semester: '2027-01',
      paymentNumber: 'ABCD12',
      tuitionClear: false,
      tuitionBehind: 300000,
      requirementsClear: false,
      requirementsBehind: const [BalanceItem(name: 'Vim', quantity: 1)],
    );
    final withBalance = text(
      circularPdf(
        circular,
        [dne(1, 2)],
        studentName: 'Mary Akello',
        paymentNumber: 'ABCD12',
        balance: owing,
      ),
    );
    expect(withBalance.contains('Mary Akello'), isTrue);
    expect(withBalance.contains('300,000'), isTrue);
    expect(withBalance.contains('Requirement behind: Vim x 1'), isTrue);
    expect(text(circularPdf(circular, [dne(1, 2)])).contains('Mary'), isFalse);
  });

  test('parts taken out and bio rows are honoured', () {
    final out = text(
      circularPdf(
        circular,
        [dne(1, 2)],
        studentName: 'Mary Akello',
        paymentNumber: 'ABCD12',
        bio: const [('District', 'Gulu')],
        removed: const {'fees', 'plan', 'requirements', 'payment'},
        balance: const CarriedBalance.clear('2027-01', 'ABCD12'),
      ),
    );
    expect(out.contains('District: Gulu'), isTrue);
    expect(out.contains('School fees'), isFalse);
    expect(out.contains('Payment guidelines'), isFalse);
    expect(out.contains('Surgical gloves'), isFalse);
    expect(out.contains('Centenary Bank'), isFalse);
    final hidden = text(
      circularPdf(
        circular,
        [dne(1, 2)],
        studentName: 'Mary Akello',
        removed: const {'before'},
        balance: const CarriedBalance.clear('2027-01', 'ABCD12'),
      ),
    );
    expect(hidden.contains('Nothing is behind'), isFalse);
  });

  test('a long requirements list runs onto another page', () {
    final long = CircularClass(
      programType: ProgramType.diplomaDirectNursing,
      year: 1,
      semester: 1,
      label: 'DND (1:1)',
      lines: const [FeeLine(name: 'Tuition', amount: 1000000)],
      plan: const CircularPlan(startMinimum: 1000000),
      requirements: [
        for (var i = 0; i < 60; i++)
          CircularRequirement(id: 'r$i', name: 'Item $i', quantity: '1'),
      ],
    );
    final out = text(circularPdf(circular, [long]));
    expect(RegExp(r'/Count (\d+)').firstMatch(out)![1], '2');
    expect(out.contains('Item 59: 1'), isTrue);
  });

  test('an issued circular from a draft prints its rows and leaves out parts', () {
    final draft = StudentDraft(
      title: 'Semester one 2027',
      block: dne(1, 2),
      payment: circular.payment,
      bio: const [
        DraftBioRow(label: 'District', value: 'Gulu'),
        DraftBioRow(label: 'Phone', value: '0700000000', on: false),
      ],
      removed: const {'fees', 'payment'},
    );
    final issue = CircularIssue.fromDraft(
      '20270105-0900-student-MaryAkello',
      'ABCD12',
      draft,
    );
    final out = text(circularIssuePdf(issue, 'Mary Akello'));
    expect(out.contains('District: Gulu'), isTrue);
    expect(out.contains('0700000000'), isFalse);
    expect(out.contains('School fees'), isFalse);
    expect(out.contains('Centenary Bank'), isFalse);
    expect(out.contains('Surgical gloves'), isTrue);
    // The parts left out leave no gap in the numbering.
    expect(out.contains('2. Payment guidelines'), isTrue);
    expect(out.contains('3. Student requirements'), isTrue);
  });
}
