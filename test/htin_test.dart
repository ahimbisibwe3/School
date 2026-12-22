import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/utils/htin.dart';

void main() {
  test('the intake becomes month and year', () {
    expect(htinIntake('JULY27'), 'JUL27');
    expect(htinIntake('JAN28'), 'JAN28');
    expect(htinIntake('january-28'), 'JAN28');
    expect(htinIntake('2027'), isNull);
    expect(htinIntake(null), isNull);
  });

  test('the prefix needs the intake, the school code and the programme code', () {
    expect(
      htinPrefix(intakeLabel: 'JULY27', schoolCode: 'u151', programmeCode: 'dne'),
      'JUL27/U151/DNE/',
    );
    expect(
      htinPrefix(intakeLabel: 'JULY27', schoolCode: '', programmeCode: 'DNE'),
      isNull,
    );
    expect(
      htinPrefix(intakeLabel: 'JULY27', schoolCode: 'U151', programmeCode: null),
      isNull,
    );
    expect(
      htinPrefix(intakeLabel: null, schoolCode: 'U151', programmeCode: 'DNE'),
      isNull,
    );
  });
}
