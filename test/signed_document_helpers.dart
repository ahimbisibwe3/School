// ignore_for_file: unused_import
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/utils/result_pdf.dart';
import 'package:school_app/data/models/result_document.dart';
import 'package:school_app/data/models/result_document_json.dart';
import 'package:school_app/data/models/signed_document.dart';

SignedDocument doc({
  String? signerUid,
  List<String> signedBy = const [],
  SignedDocumentStatus status = SignedDocumentStatus.draft,
}) =>
    SignedDocument(
      id: 'd1',
      kind: 'result_slip',
      admissionNumber: 'X',
      studentName: 'Student',
      title: 'Slip',
      content: '{}',
      status: status,
      createdBy: 'reg',
      signerUid: signerUid,
      signatures: [
        for (final uid in signedBy)
          DocumentSignature(uid: uid, name: uid, position: 'P'),
      ],
    );

ResultDocument sample() => ResultDocument(
      wording: {
        'schoolName': 'CONFIGSCH',
        'signatory1': 'Registrar',
        'signatory2': 'Principal',
        'footer': 'Not valid without stamp.',
      },
      title: 'Semester Result Slip',
      details: [ResultDetail('Name', 'Mary'), ResultDetail('Date issued', '1 Jan')],
      sections: [
        ResultSection(
          heading: 'Year 1, Semester 1',
          summary: 'GPA: 3.50',
          rows: [
            ResultRow(
              unit: 'Anatomy',
              coursework: '30',
              uhpab: '70',
              grade: 'A',
              points: '4.0',
            ),
          ],
        ),
      ],
    );
