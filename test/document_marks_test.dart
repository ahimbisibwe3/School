// ignore_for_file: unused_import
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/utils/initials.dart';
import 'package:school_app/core/utils/result_pdf.dart';
import 'package:school_app/data/models/result_document.dart';
import 'package:school_app/data/models/signed_document.dart';

void main() {
  group('initialsOf', () {
    test('first letter of each word, upper case', () {
      expect(initialsOf('Mary Ann Okello'), 'MAO');
      expect(initialsOf('  grace   akello '), 'GA');
      expect(initialsOf('Registrar'), 'R');
    });

    test('words that do not start with a letter add nothing', () {
      expect(initialsOf('(Dr.) Jane - Doe'), 'JD');
      expect(initialsOf(''), '');
      expect(initialsOf('   '), '');
    });

    test('at most five, and non-English letters count', () {
      expect(initialsOf('a b c d e f g'), 'ABCDE');
      expect(initialsOf('\u00c9dith \u00c9lise'), '\u00c9\u00c9');
    });
  });
  group('signatures', () {
    test('a new signature is typed and carries initials', () {
      final written = const DocumentSignature(
        uid: 'u1',
        name: 'Mary Ann Okello',
        position: 'Deputy Registrar',
      ).toWrite();
      expect(written['initials'], 'MAO');
      expect(written['type'], 'typed');
      expect(written.keys.toSet(), {
        'uid', 'name', 'position', 'initials', 'type', 'signedAt',
      });
    });

    test('an earlier signature is sent back with only the fields it had', () {
      final old = DocumentSignature.fromMap({
        'uid': 'u1',
        'name': 'Reg',
        'position': 'Registrar',
        'signedAt': null,
      });
      expect(old.initials, isNull);
      expect(old.type, isNull);
      expect(old.toKeep().keys.toSet(), {'uid', 'name', 'position', 'signedAt'});
      expect(old.printedName, 'Reg');

      final newer = DocumentSignature.fromMap({
        'uid': 'u1',
        'name': 'Reg Okello',
        'position': 'Registrar',
        'initials': 'RO',
        'type': 'typed',
        'signedAt': null,
      });
      expect(newer.type, SignatureType.typed);
      expect(newer.toKeep()['initials'], 'RO');
      expect(newer.toKeep()['type'], 'typed');
      expect(newer.printedName, 'Reg Okello (RO)');
    });

    test('an unknown type is not read as typed or drawn', () {
      expect(SignatureType.fromWire('scribble'), isNull);
      expect(SignatureType.fromWire('drawn'), SignatureType.drawn);
    });
  });
}
