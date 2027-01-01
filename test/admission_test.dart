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
  test('phone numbers and transaction IDs are checked', () {
    expect(isValidPhone('0700 000001'), isTrue);
    expect(isValidPhone('+256700000001'), isTrue);
    expect(isValidPhone('07000000012'), isFalse);
    expect(isValidTransactionId('tx 1234567'), isTrue);
    expect(isValidTransactionId('12'), isFalse);
  });
  test('intake labels read as month and year', () {
    expect(intakeTitle('JULY27'), 'July 2027 intake');
    expect(intakeTitle('JAN27'), 'January 2027 intake');
    expect(intakeTitle('SPECIAL'), 'SPECIAL');
  });
  test('a claim to pay at school sends no transaction', () {
    expect(const PaymentClaim.atSchool().toJson(), {'method': 'school'});
  });
  test('a status answer without a receipt is read', () {
    final state = ApplicationState.fromJson({
      'paymentStatus': 'rejected',
      'paymentReason': 'Not received',
      'intake': 'JULY27',
      'programmes': ['certificateNursing'],
      'receipt': null,
    });
    expect(state.receipt, isNull);
    expect(state.paymentLabel, 'Payment not accepted');
  });
  test('the PDF holds the rows', () {
    final pdf = latin1.decode(buildAdmissionPdf(
      title: 'Application fee receipt',
      rows: [('Reference number', 'CONFIGSCH-2026-000001')],
    ));
    expect(pdf, startsWith('%PDF-1.4'));
    expect(pdf, contains('CONFIGSCH-2026-000001'));
  });
  test('a staff record reads its payment and can be searched', () {
    const record = AdmissionRecord({
      'fullName': 'Test Applicant',
      'reference': 'CONFIGSCH-2026-000001',
      'payment': {'method': 'mtn', 'transactionId': 'TX1234567'},
    });
    expect(record.method, 'mtn');
    expect(record.matches('tx123'), isTrue);
    expect(record.matches('nobody'), isFalse);
    expect(const AdmissionRecord({}).method, 'school');
  });
  test('mobile money needs a payment screenshot; paying at the school does not',
      () {
    final form = AdmissionFormData()
      ..consent = true
      ..payMethod = 'mtn';
    form.payerPhone.text = '0700000001';
    form.transactionId.text = 'TX1234567';
    expect(form.problem(3), 'Attach a screenshot of your payment message.');
    form.paymentProof = (name: 'payment.png', bytes: Uint8List.fromList([1]));
    expect(form.problem(3), isNull);
    form.paymentProof = null;
    form.payMethod = 'school';
    expect(form.problem(3), isNull);
    form.dispose();
  });
  test('the applicant is told where the application stands', () {
    final base = {'paymentStatus': 'confirmed', 'intake': 'x', 'programmes': []};
    expect(ApplicationState.fromJson(base).stage, 'new');
    final rejected = ApplicationState.fromJson(
        {...base, 'stage': 'rejected', 'reason': 'Incomplete documents'});
    expect(rejected.stage, 'rejected');
    expect(rejected.reason, 'Incomplete documents');
    final admitted = ApplicationState.fromJson(
        {...base, 'stage': 'admitted', 'admittedNumber': 'ADM-1'});
    expect(admitted.stage, 'admitted');
    expect(admitted.admittedNumber, 'ADM-1');
  });
}
