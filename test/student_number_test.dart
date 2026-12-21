import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/utils/student_number.dart';
import 'package:school_app/core/utils/student_number_suggester.dart';

void main() {
  test('any well-formed number is accepted; the rest are not', () {
    expect(StudentNumber.basicError(' jan21/u028/ccn/002 '), isNull);
    expect(StudentNumber.basicError('ADM-JULY26-DNE-024'), isNull);
    for (final bad in ['', 'AB', 'AB CD', 'A_12', '/123']) {
      expect(StudentNumber.basicError(bad), isNotNull, reason: bad);
    }
  });

  test('a class keeps the prefix its students already use', () {
    expect(StudentNumberSuggester.prefixOf('adm-july26-dne-024'),
        'ADM-JULY26-DNE-');
    expect(StudentNumberSuggester.classPrefix([]), isNull);
    expect(
      StudentNumberSuggester.classPrefix(
          ['X-1-001', 'ADM-JULY26-DNE-001', 'ADM-JULY26-DNE-002']),
      'ADM-JULY26-DNE-',
    );
    expect(
      StudentNumberSuggester.suggest('ADM-JULY26-DNE-',
          ['ADM-JULY26-DNE-001', 'ADM-JULY26-DNE-002']),
      'ADM-JULY26-DNE-003',
    );
  });

  test('bio ids cannot collide with payment codes', () {
    expect(StudentNumber.bioKey('A/B/1'), 'A_B_1');
    expect(StudentNumber.bioKey('PN12345'), 'N_PN12345');
  });
}
