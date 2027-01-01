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
  test('has the letterhead, the date, the Registrar and the motto', () {
    final out = text(
      circularPdf(
        Circular(
          semester: '20261218-0900-class-all',
          title: 'Semester one 2027',
          status: CircularStatus.published,
        ),
        [dne(1, 2)],
        school: const SchoolBio(
          name: 'Test School of Nursing',
          address: 'P.O Box 1, Town',
          phone: '0700 000 000',
          email: 'office@example.org',
          motto: 'We Serve For Better Health',
        ),
        registrar: (
          name: 'Jane Doe',
          position: 'Registrar',
          date: null,
        ),
      ),
    );
    for (final want in [
      'TEST SCHOOL OF NURSING',
      'P.O Box 1, Town',
      'Tel: 0700 000 000',
      'office@example.org',
      '(18) Tj',
      '(th) Tj',
      'DECEMBER, 2026',
      'JANE DOE',
      'Registrar',
      'We Serve For Better Health',
    ]) {
      expect(out.contains(want), isTrue, reason: want);
    }
  });
  test('the Registrar who set the dates signs, with the position saved', () {
    final out = text(
      circularPdf(
        Circular(
          semester: '20261218-0900-class-all',
          title: 'Semester one 2027',
          status: CircularStatus.published,
        ),
        [dne(1, 2)],
        dates: {
          dne(1, 2).classKey: const CircularDates(
            reportingDate: '2027-01-15',
            reportingTime: '17:00',
            signedName: 'Rose Namatovu',
            signedPosition: 'Academic Registrar',
          ),
        },
      ),
    );
    expect(out.contains('ROSE NAMATOVU'), isTrue);
    expect(out.contains('Academic Registrar'), isTrue);
  });
  test('a draft says so, and a class without dates says it is coming', () {
    final out = text(
      circularPdf(Circular(semester: '2027-01', title: 'Draft'), [dne(1, 2)]),
    );
    expect(out.contains('DRAFT - not yet published'), isTrue);
    expect(out.contains('The reporting date will be announced.'), isTrue);
  });
}
