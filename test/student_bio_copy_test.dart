import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/data/repositories/student_bio_repository.dart';

void main() {
  group('the bio data a re-entry copies', () {
    test('copies the saved text fields and nothing else', () {
      final copy = StudentBioRepository.copyable({
        'dateOfBirth': '2001-03-27',
        'district': 'Gulu',
        'village': 'Layibi',
        'primarySchool': 'Layibi P/S',
        'secondarySchool': 'Gulu High',
        'updatedBy': 'someone',
        'updatedAt': 'stamp',
      });
      expect(copy, {
        'dateOfBirth': '2001-03-27',
        'district': 'Gulu',
        'village': 'Layibi',
        'primarySchool': 'Layibi P/S',
        'secondarySchool': 'Gulu High',
      });
    });

    test('a field that was never saved is left out', () {
      expect(
        StudentBioRepository.copyable(
            {'dateOfBirth': '2001-03-27', 'district': 'Gulu'}),
        {'dateOfBirth': '2001-03-27', 'district': 'Gulu'},
      );
    });

    test('no record, or no usable date of birth, copies nothing', () {
      expect(StudentBioRepository.copyable(null), isNull);
      expect(StudentBioRepository.copyable({'district': 'Gulu'}), isNull);
      expect(StudentBioRepository.copyable({'dateOfBirth': ''}), isNull);
      expect(StudentBioRepository.copyable({'dateOfBirth': '27/03/2001'}),
          isNull);
    });
  });
}
