// ignore_for_file: unused_import
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/utils/initials.dart';
import 'package:school_app/core/utils/result_pdf.dart';
import 'package:school_app/data/models/result_document.dart';
import 'package:school_app/data/models/signed_document.dart';

void main() {
  group('stamps', () {
    test('a preparer\'s stamp carries initials and the typed type', () {
      final stamp = DocumentStamp.mine(
        uid: 'u2',
        name: 'Grace Akello',
        position: 'Deputy Registrar',
      );
      final written = stamp.toWrite({'type': 'typed'});
      expect(written['initials'], 'GA');
      expect(written['type'], 'typed');
      expect(written.keys.toSet(), {
        'uid', 'name', 'position', 'initials', 'type', 'at',
      });
    });

    test('a boss\'s mark carries mark, not type', () {
      final written = DocumentStamp.mine(
        uid: 'u1',
        name: 'Reg Okello',
        position: 'Registrar',
      ).toWrite({'mark': 'verified'});
      expect(written['mark'], 'verified');
      expect(written.containsKey('type'), isFalse);
    });

    test('prints on one line, with the date when there is one', () {
      final stamp = DocumentStamp(
        uid: 'u2',
        name: 'Grace Akello',
        position: 'Deputy Registrar',
        initials: 'GA',
        at: DateTime(2026, 12, 8),
      );
      expect(stamp.line(), 'Grace Akello (GA), Deputy Registrar, 8 Dec 2026');
      expect(
        const DocumentStamp(
          uid: 'u',
          name: 'N',
          position: 'P',
          initials: 'N',
        ).line(),
        'N (N), P',
      );
    });

    test('a document kept before stamps has none', () {
      final d = SignedDocument.fromMap('d1', {'kind': 'result_slip'});
      expect(d.preparedBy, isNull);
      expect(d.verifiedBy, isNull);
      final stamped = SignedDocument.fromMap('d2', {
        'preparedBy': {
          'uid': 'u2',
          'name': 'Grace Akello',
          'position': 'Deputy Registrar',
          'initials': 'GA',
          'type': 'typed',
        },
      });
      expect(stamped.preparedBy!.initials, 'GA');
    });
  });
  group('the PDF', () {
    test('prints who prepared and verified it under the signatures', () {
      final text = latin1.decode(resultPdf(
        ResultDocument(
          wording: {'schoolName': 'CONFIGSCH', 'footer': 'Footer.'},
          title: 'Slip',
          details: [],
          sections: [],
        ),
        signatures: [
          (name: 'Reg Okello (RO)', position: 'Registrar', date: DateTime(2026, 12, 8)),
        ],
        marks: [
          'Prepared by: Grace Akello (GA), Deputy Registrar',
          'Verified by: Reg Okello (RO), Registrar',
        ],
      ));
      // The PDF escapes parentheses.
      expect(text, contains(r'Signed by: Reg Okello \(RO\)'));
      expect(text, contains(r'Prepared by: Grace Akello \(GA\)'));
      expect(text, contains(r'Verified by: Reg Okello \(RO\)'));
    });
  });
}
