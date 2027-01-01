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
}
