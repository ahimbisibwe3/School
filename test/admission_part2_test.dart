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
  test('staff see admitted once there is an admission number', () {
    expect(const AdmissionRecord({}).stage, 'new');
    expect(const AdmissionRecord({'stage': 'contacted'}).stage, 'contacted');
    expect(const AdmissionRecord({'stage': 'rejected'}).stage, 'rejected');
    expect(const AdmissionRecord({'stage': 'bogus'}).stage, 'new');
    expect(
      const AdmissionRecord({'stage': 'rejected', 'admittedNumber': 'ADM-1'})
          .stage,
      'admitted',
    );
    expect(stageLabel('rejected'), 'Not accepted');
    expect(stageLabel('new'), 'New');
  });
  test('the applicant sees the interview result and the admission letter', () {
    final waiting = ApplicationState.fromJson({'paymentStatus': 'confirmed'});
    expect(waiting.interview, isNull);
    expect(waiting.admission, isNull);

    final admitted = ApplicationState.fromJson({
      'paymentStatus': 'confirmed',
      'interview': {'result': 'passed', 'note': '', 'date': '2027-07-20'},
      'admission': {
        'admissionNumber': 'ADM-JULY27-DNE-001',
        'semester': 'Semester 1, July 2027',
        'className': 'Year 1 Direct Nursing',
        'startDate': '2027-08-02',
        'subjects': ['Anatomy', 'Nursing fundamentals'],
        'requirements': 'Bring two passport photos.',
        'schoolInfo': 'Reporting time is 8am.',
      },
    });
    expect(admitted.interview!.passed, isTrue);
    expect(admitted.admission!.admissionNumber, 'ADM-JULY27-DNE-001');
    expect(admitted.admission!.subjects, ['Anatomy', 'Nursing fundamentals']);

    final refused = ApplicationState.fromJson({
      'interview': {'result': 'not_admitted', 'note': 'Did not attend'},
    });
    expect(refused.interview!.passed, isFalse);
    expect(refused.interview!.note, 'Did not attend');
  });
  test('a letter from the letter stages carries tuition and items to bring', () {
    final state = ApplicationState.fromJson({
      'admission': {
        'admissionNumber': 'ADM-1',
        'requirements': 'Gloves, 2 boxes',
        'requirementItems': [
          {'id': 'r1', 'name': 'Gloves', 'quantity': '2 boxes'},
        ],
        'tuition': {
          'total': 900000,
          'lines': [
            {'name': 'Tuition', 'amount': 800000},
            {'name': 'Lab', 'amount': 100000},
          ],
        },
      },
    });
    final letter = state.admission!;
    expect(letter.tuitionTotal, 900000);
    expect(letter.shownTuitionLines.map((l) => l.name), ['Tuition', 'Lab']);
    expect(letter.requirementItems.single.quantity, '2 boxes');

    // An older letter has none of these and still reads.
    final old = ApplicationState.fromJson({
      'admission': {'admissionNumber': 'ADM-2', 'requirements': 'Photos'},
    }).admission!;
    expect(old.tuitionTotal, isNull);
    expect(old.shownTuitionLines, isEmpty);
    expect(old.requirementItems, isEmpty);
  });
  test('staff see the recorded interview on the application', () {
    const none = AdmissionRecord({});
    expect(none.interviewResult, '');
    const passed = AdmissionRecord({
      'interview': {'result': 'passed', 'note': 'Good', 'date': '2027-07-20'},
    });
    expect(passed.interviewResult, 'passed');
    expect(passed.interviewNote, 'Good');
    expect(passed.interviewDate, '2027-07-20');
  });
}
