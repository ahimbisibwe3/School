// ignore_for_file: unused_import
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/utils/result_pdf.dart';
import 'package:school_app/data/models/admission_copy.dart';
import 'package:school_app/screens/public/admission/admission_draft_store.dart';
import 'package:school_app/screens/public/admission/admission_form_data.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:school_app/data/models/admission.dart';
import 'package:school_app/data/models/admission_report.dart';

void main() {
  test('the application can be rebuilt from what the Worker returns', () {
    final state = ApplicationState.fromJson({
      'paymentStatus': 'awaiting',
      'intake': 'JULY27',
      'programmes': ['certificateNursing'],
      'application': {
        'fullName': 'Test Applicant',
        'gender': 'female',
        'dateOfBirth': '2005-03-14',
        'phone': '+256700000001',
        'sponsorName': 'Test Sponsor',
        'sponsorPhone': '+256700000002',
        'previousSchool': 'Test School',
        'indexNumber': 'U0000/001',
        'grades': [
          {'subject': 'Biology', 'grade': 'A'},
        ],
        'documents': 2,
        'method': 'school',
        'transactionId': '',
      },
    });
    final c = state.copy!;
    final rows = applicationPdfRows(
      reference: 'CONFIGSCH-2026-000001',
      intake: state.intake,
      programmes: state.programmes,
      fullName: c.text('fullName'),
      gender: c.text('gender'),
      dateOfBirth: c.text('dateOfBirth'),
      phone: c.text('phone'),
      sponsorName: c.text('sponsorName'),
      sponsorPhone: c.text('sponsorPhone'),
      previousSchool: c.text('previousSchool'),
      indexNumber: c.text('indexNumber'),
      grades: c.grades,
      documents: c.documents,
      method: c.text('method'),
      note: notAReceipt,
    );
    expect(rows, contains(('Full name', 'Test Applicant')));
    expect(rows, contains(('Biology', 'A')));
    expect(rows, contains(('Documents attached', '2')));
    expect(rows.any((r) => r.$1 == 'Email'), isFalse);
  });
}
