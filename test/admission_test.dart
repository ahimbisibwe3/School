import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/core/utils/result_pdf.dart';
import 'package:configsch_mobile_app/data/models/admission_copy.dart';
import 'package:configsch_mobile_app/screens/public/admission/admission_draft_store.dart';
import 'package:configsch_mobile_app/screens/public/admission/admission_form_data.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:configsch_mobile_app/data/models/admission.dart';
import 'package:configsch_mobile_app/data/models/admission_report.dart';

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

  test('staff see admitted once there is a student number', () {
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
        'studentNumber': 'ADM-JULY27-DNE-001',
        'semester': 'Semester 1, July 2027',
        'className': 'Year 1 Direct Nursing',
        'startDate': '2027-08-02',
        'subjects': ['Anatomy', 'Nursing fundamentals'],
        'requirements': 'Bring two passport photos.',
        'schoolInfo': 'Reporting time is 8am.',
      },
    });
    expect(admitted.interview!.passed, isTrue);
    expect(admitted.admission!.studentNumber, 'ADM-JULY27-DNE-001');
    expect(admitted.admission!.subjects, ['Anatomy', 'Nursing fundamentals']);

    final refused = ApplicationState.fromJson({
      'interview': {'result': 'not_admitted', 'note': 'Did not attend'},
    });
    expect(refused.interview!.passed, isFalse);
    expect(refused.interview!.note, 'Did not attend');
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

  group('keeping a half-filled form', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('an empty form is not worth keeping', () {
      final form = AdmissionFormData();
      expect(form.hasContent, isFalse);
      form.dispose();
    });

    test('what was typed comes back, but not the photo or consent', () {
      final form = AdmissionFormData()
        ..intake = 'JULY27'
        ..gender = 'female'
        ..dateOfBirth = DateTime(2005, 3, 14)
        ..programmes.add('certificateNursing')
        ..grades['Biology'] = 'A'
        ..consent = true
        ..photo = Uint8List.fromList([1, 2, 3]);
      form.fullName.text = 'Test Applicant';
      form.sponsorPhone.text = '0700000002';
      final saved = jsonDecode(jsonEncode(form.toDraft())) as Map<String, dynamic>;

      final back = AdmissionFormData()..restoreDraft(saved);
      expect(back.intake, 'JULY27');
      expect(back.gender, 'female');
      expect(isoDate(back.dateOfBirth!), '2005-03-14');
      expect(back.programmes, ['certificateNursing']);
      expect(back.grades['Biology'], 'A');
      expect(back.fullName.text, 'Test Applicant');
      expect(back.sponsorPhone.text, '0700000002');
      expect(back.photo, isNull);
      expect(back.consent, isFalse);
      form.dispose();
      back.dispose();
    });

    test('odd values in a saved draft are ignored', () {
      final form = AdmissionFormData()
        ..restoreDraft({
          'programmes': ['nonsense', 'certificateNursing', 3],
          'gender': 'other',
          'subjects': ['Art'],
          'grades': {'Biology': 'Z'},
          'payMethod': 'bitcoin',
          'text': {'fullName': 5},
        });
      expect(form.programmes, ['certificateNursing']);
      expect(form.gender, isNull);
      expect(form.subjects, kCoreSubjects);
      expect(form.grades, isEmpty);
      expect(form.payMethod, 'school');
      expect(form.fullName.text, '');
      form.dispose();
    });

    test('a saved draft is loaded, and cleared once sent', () async {
      await AdmissionDraftStore.save({'intake': 'JULY27'}, 2);
      final saved = await AdmissionDraftStore.load();
      expect(saved!.form['intake'], 'JULY27');
      expect(saved.step, 2);
      await AdmissionDraftStore.clear();
      expect(await AdmissionDraftStore.load(), isNull);
    });

    test('a draft older than 30 days is dropped', () async {
      SharedPreferences.setMockInitialValues({
        'admission_draft': jsonEncode({
          'form': {'intake': 'JULY27'},
          'step': 1,
          'savedAt': DateTime.now()
              .subtract(const Duration(days: 31))
              .toIso8601String(),
        }),
      });
      expect(await AdmissionDraftStore.load(), isNull);
    });
  });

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

  group('admission report', () {
    AdmissionRecord rec(String intake, {String pay = '', String num = '',
        String stage = '', String interview = '', List<String> prog = const ['A']}) =>
        AdmissionRecord({
          'intake': intake,
          'paymentStatus': pay,
          'admittedNumber': num,
          'stage': stage,
          'programmes': prog,
          if (interview.isNotEmpty) 'interview': {'result': interview},
        });

    test('counts each intake and a total', () {
      final rows = admissionReport([
        rec('Jan', pay: 'confirmed', num: 'N1', interview: 'passed'),
        rec('Jan', pay: 'awaiting', stage: 'rejected'),
        rec('Jan'),
        rec('May', pay: 'confirmed'),
      ]);
      expect(rows.map((r) => r.intake), ['Jan', 'May', 'All intakes']);
      final jan = rows.first;
      expect(jan.applied, 3);
      expect(jan.admitted, 1);
      expect(jan.rejected, 1);
      expect(jan.newlyArrived, 1);
      expect(jan.interviewed, 1);
      expect(jan.feesConfirmed, 1);
      expect(jan.feesWaiting, 1);
      expect(jan.feesCollected, 50000);
      expect(jan.admittedPercent, 33);
      expect(rows.last.feesCollected, 100000);
    });

    test('empty list and first choices', () {
      expect(admissionReport([]), isEmpty);
      final c = firstChoices([
        rec('Jan', prog: ['Nursing']),
        rec('Jan', prog: ['Midwifery', 'Nursing']),
        rec('Jan', prog: ['Nursing']),
        rec('Jan', prog: []),
      ]);
      expect(c.first, (programme: 'Nursing', count: 2));
      expect(c.length, 2);
    });
  });
}
