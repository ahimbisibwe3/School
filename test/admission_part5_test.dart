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
