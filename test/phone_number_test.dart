import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/core/utils/phone_number.dart';

void main() {
  group('validatePhone', () {
    test('accepts a normal number, spaces trimmed', () {
      expect(validatePhone('0700000000'), isNull);
      expect(validatePhone('  +256700000000 '), isNull);
    });

    test('rejects empty, null and too short', () {
      expect(validatePhone(null), isNotNull);
      expect(validatePhone(''), isNotNull);
      expect(validatePhone('   '), isNotNull);
      expect(validatePhone('1234'), isNotNull);
    });

    test('the limits match the rules: 5 to 15 characters', () {
      expect(validatePhone('1' * 5), isNull);
      expect(validatePhone('1' * 15), isNull);
      expect(validatePhone('1' * 16), isNotNull);
    });
  });
}
