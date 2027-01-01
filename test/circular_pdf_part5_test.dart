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
    expect(out.contains('District:'), isTrue);
    expect(out.contains('0700000000'), isFalse);
    expect(out.contains('SCHOOL FEES STRUCTURE'), isFalse);
    expect(out.contains('Centenary Bank'), isFalse);
    expect(out.contains('Surgical gloves'), isTrue);
    // The parts left out leave no gap in the numbering.
    expect(out.contains('2. PAYMENT GUIDELINES'), isTrue);
    expect(out.contains('3. STUDENT REQUIREMENTS'), isTrue);
  });
}
