// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/core/utils/admission_number_suggester.dart';
import 'package:school_app/data/models/intake.dart';

void main() {
  group('Intake', () {
    test('nursing and midwifery share the certificate series', () {
      expect(SetSeries.of(ProgramType.certificateNursing), SetSeries.certificate);
      expect(SetSeries.of(ProgramType.certificateMidwifery), SetSeries.certificate);
      expect(SetSeries.of(ProgramType.diplomaDirectNursing), SetSeries.diplomaDirect);
      expect(SetSeries.of(ProgramType.diplomaDirectMidwifery), SetSeries.diplomaDirect);
      expect(SetSeries.of(ProgramType.diplomaExtensionNursing), SetSeries.diplomaExtension);
      expect(SetSeries.of(ProgramType.diplomaExtensionMidwifery), SetSeries.diplomaExtension);
    });

    test('reads the set for a track from the series', () {
      final intake = Intake.fromMap('JULY26', {
        'label': 'JULY26',
        'admissionOpen': true,
        'uhpabVerified': false,
        'sets': {'certificate': 15, 'diplomaDirect': 7},
      });
      expect(intake.setFor(ProgramType.certificateNursing), 15);
      expect(intake.setFor(ProgramType.certificateMidwifery), 15);
      expect(intake.setFor(ProgramType.diplomaDirectNursing), 7);
      expect(intake.setFor(ProgramType.diplomaExtensionNursing), isNull);
    });

    test('a verified intake is closed for good', () {
      final open = Intake.fromMap('A', {'admissionOpen': true, 'uhpabVerified': false});
      final closed = Intake.fromMap('B', {'admissionOpen': false, 'uhpabVerified': false});
      final verified = Intake.fromMap('C', {'admissionOpen': false, 'uhpabVerified': true});
      expect(open.isAdmitting, isTrue);
      expect(closed.isAdmitting, isFalse);
      expect(closed.canReopen, isTrue);
      expect(verified.isAdmitting, isFalse);
      expect(verified.canReopen, isFalse);
    });

    test('labels are upper case with no spaces, 2 to 20 characters', () {
      expect(Intake.normalizeLabel(' july 26 '), 'JULY26');
      expect(Intake.normalizeLabel('Jan-27'), 'JAN-27');
      expect(Intake.normalizeLabel('A'), isNull);
      expect(Intake.normalizeLabel('-JAN'), isNull);
      expect(Intake.normalizeLabel('JAN/27'), isNull);
      expect(Intake.normalizeLabel('A' * 21), isNull);
    });

    test('shows a set as a whole number or x.5', () {
      expect(Intake.formatSet(15), '15');
      expect(Intake.formatSet(15.0), '15');
      expect(Intake.formatSet(15.5), '15.5');
    });
  });
}
