import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/utils/admission_number.dart';
import 'package:school_app/core/utils/admission_number_suggester.dart';

void main() {
  test('any well-formed number is accepted; the rest are not', () {
    expect(AdmissionNumber.basicError(' jan21/u028/ccn/002 '), isNull);
    expect(AdmissionNumber.basicError('ADM-JULY26-DNE-024'), isNull);
    for (final bad in ['', 'AB', 'AB CD', 'A_12', '/123']) {
      expect(AdmissionNumber.basicError(bad), isNotNull, reason: bad);
    }
  });

  test('a class keeps the prefix its students already use', () {
    expect(AdmissionNumberSuggester.prefixOf('adm-july26-dne-024'),
        'ADM-JULY26-DNE-');
    expect(AdmissionNumberSuggester.classPrefix([]), isNull);
    expect(
      AdmissionNumberSuggester.classPrefix(
          ['X-1-001', 'ADM-JULY26-DNE-001', 'ADM-JULY26-DNE-002']),
      'ADM-JULY26-DNE-',
    );
    expect(
      AdmissionNumberSuggester.suggest('ADM-JULY26-DNE-',
          ['ADM-JULY26-DNE-001', 'ADM-JULY26-DNE-002']),
      'ADM-JULY26-DNE-003',
    );
  });

  test('bio ids cannot collide with payment codes', () {
    expect(AdmissionNumber.bioKey('A/B/1'), 'A_B_1');
    expect(AdmissionNumber.bioKey('PN12345'), 'N_PN12345');
  });
}
