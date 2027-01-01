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
  test('every class is a column of one fee table', () {
    final out = text(circularPdf(circular, [dne(1, 2), dne(2, 1), dne(3, 1)]));
    for (final label in ['DNE/DME \\(1:2\\)', 'DNE/DME \\(2:1\\)', 'DNE/DME \\(3:1\\)']) {
      expect(out.contains(label), isTrue, reason: label);
    }
    expect(out.contains('All students are required'), isTrue);
    // A school with a long name wraps onto a second page, never more.
    final pages = int.parse(RegExp(r'/Count (\d+)').firstMatch(out)![1]!);
    expect(pages, lessThanOrEqualTo(2));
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
    final withBalance = flat(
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
    expect(withBalance.contains('Vim x 1'), isTrue);
    final blank = text(circularPdf(circular, [dne(1, 2)]));
    expect(blank.contains('Mary'), isFalse);
    expect(blank.contains('Balance from the Previous Semester'), isTrue);
  });
}
