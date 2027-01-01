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
  test('prints the six parts with amounts and the total', () {
    final pdf = circularPdf(
      circular,
      [dne(1, 2)],
      dates: const {
        'diplomaExtensionNursing_Y1S2': CircularDates(
          reportingDate: '2027-01-15',
          reportingTime: '17:00',
          note: 'Two weeks at Butabika.',
        ),
      },
    );
    final out = text(pdf);
    final words = flat(pdf);
    expect(out.startsWith('%PDF-1.4'), isTrue);
    expect(out.contains('/BaseFont /Times-Roman'), isTrue);
    for (final want in [
      'RE: COMMUNICATION FROM THE ACCOUNTS OFFICE.',
      'Dear Parents, Guardians and Students,',
      '1. STUDENT DETAILS',
      '2. SCHOOL FEES STRUCTURE',
      '3. PAYMENT GUIDELINES',
      '4. STUDENT REQUIREMENTS',
      '5. MODE OF PAYMENT',
      '6. REPORTING DATE',
      'FUNCTIONAL FEES',
      'Clinicals / Domiciliary',
      'GRAND TOTAL',
      '2,130,000',
      'DNE/DME \\(1:2\\) students are required',
      '1,250,000',
      '1st March 2027',
      'Surgical gloves',
      '2 boxes',
      'QUANTITY REQUIRED',
      'PLEASE NOTE THAT CASH PAYMENTS',
      'Centenary Bank',
      '15th January 2027',
      'Two weeks at Butabika.',
      'Thank you.',
    ]) {
      expect(words.contains(want), isTrue, reason: want);
    }
    expect(out.contains('DRAFT'), isFalse);
  });
}
