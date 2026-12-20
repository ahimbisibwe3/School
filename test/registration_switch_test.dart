import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/data/repositories/registration_repository.dart';

void main() {
  group('registration switch', () {
    test('no record means open', () {
      expect(RegistrationRepository.isOpen(null), isTrue);
      expect(RegistrationRepository.isOpen({}), isTrue);
    });

    test('only an explicit false closes it', () {
      expect(RegistrationRepository.isOpen({'open': false}), isFalse);
      expect(RegistrationRepository.isOpen({'open': true}), isTrue);
    });
  });
}
