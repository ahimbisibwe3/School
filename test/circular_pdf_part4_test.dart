// ignore_for_file: unused_import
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
import 'package:school_app/data/models/school_bio.dart';
import 'package:school_app/data/models/student_draft.dart';
import 'circular_pdf_helpers.dart';

void main() {
  const circular = Circular(
    semester: '2027-01',
    title: 'Semester one 2027',
    status: CircularStatus.published,
    intro: 'We thank you for your continued support.',
    payment: CircularPayment(
      bankName: 'Centenary Bank',
      accountName: 'configsch',
      accountNumber: '3100012345',
    ),
  );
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
    expect(out.contains('District:'), isTrue);
    expect(out.contains('Gulu'), isTrue);
    expect(out.contains('SCHOOL FEES STRUCTURE'), isFalse);
    expect(out.contains('PAYMENT GUIDELINES'), isFalse);
    expect(out.contains('Surgical gloves'), isFalse);
    expect(out.contains('Centenary Bank'), isFalse);
    final hidden = text(
      circularPdf(
        circular,
        [dne(1, 2)],
        studentName: 'Mary Akello',
        removed: const {'before'},
        balance: CarriedBalance(
          semester: '2027-01',
          paymentNumber: 'ABCD12',
          tuitionClear: false,
          tuitionBehind: 300000,
          requirementsClear: true,
        ),
      ),
    );
    expect(hidden.contains('300,000'), isFalse);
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
    expect(
      int.parse(RegExp(r'/Count (\d+)').firstMatch(out)![1]!),
      greaterThanOrEqualTo(2),
    );
    expect(out.contains('(Item 59)'), isTrue);
  });
}
