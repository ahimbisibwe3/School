// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/core/utils/admission_number_suggester.dart';
import 'package:school_app/data/models/intake.dart';

void main() {
  group('AdmissionNumberSuggester', () {
    const prefix = 'ADM-JAN26-CN-';

    test('suggests the number after the highest under the prefix', () {
      expect(
        AdmissionNumberSuggester.suggest(prefix, ['ADM-JAN26-CN-009']),
        'ADM-JAN26-CN-010',
      );
      expect(
        AdmissionNumberSuggester.suggest(prefix, [
          'ADM-JAN26-CN-002',
          'ADM-JAN26-CN-009',
          'ADM-JAN26-CN-004',
        ]),
        'ADM-JAN26-CN-010',
      );
    });

    test('the first in a new intake or track is 001', () {
      expect(AdmissionNumberSuggester.suggest(prefix, const []), 'ADM-JAN26-CN-001');
      expect(
        AdmissionNumberSuggester.suggest(
          'ADM-JULY26-CN-',
          ['ADM-JAN26-CN-009', 'ADM-JULY26-DNE-030'],
        ),
        'ADM-JULY26-CN-001',
      );
    });

    test('ignores numbers whose end is not a running number', () {
      expect(
        AdmissionNumberSuggester.suggest(prefix, [
          'ADM-JAN26-CN-007',
          'ADM-JAN26-CN-X1',
          'ADM-JAN26-CN-',
        ]),
        'ADM-JAN26-CN-008',
      );
    });

    test('is not case sensitive and keeps the width of the numbers', () {
      expect(
        AdmissionNumberSuggester.suggest('adm-jan26-cn-', ['ADM-JAN26-CN-0099']),
        'ADM-JAN26-CN-0100',
      );
      expect(
        AdmissionNumberSuggester.suggest(prefix, ['ADM-JAN26-CN-999']),
        'ADM-JAN26-CN-1000',
      );
    });

    test('works with any prefix, since no part is fixed', () {
      expect(AdmissionNumberSuggester.suggest('X/2027/', ['X/2027/041']), 'X/2027/042');
    });

    test('builds the usual prefix from the intake and track', () {
      expect(
        AdmissionNumberSuggester.prefixFor(
          intake: 'JULY26',
          track: ProgramType.diplomaExtensionNursing,
        ),
        'ADM-JULY26-DNE-',
      );
      expect(
        AdmissionNumberSuggester.prefixFor(
          intake: 'july26',
          track: ProgramType.certificateMidwifery,
          lead: 'xyz',
        ),
        'XYZ-JULY26-CM-',
      );
    });

    test('every track has a code', () {
      for (final track in ProgramType.values) {
        expect(AdmissionNumberSuggester.trackCodes[track], isNotEmpty);
      }
    });
  });
}
