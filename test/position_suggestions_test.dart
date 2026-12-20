import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/core/constants/position_suggestions.dart';
import 'package:configsch_mobile_app/data/models/staff_application.dart';
import 'package:configsch_mobile_app/data/models/staff_position.dart';

void main() {
  test('suggestions are valid, unique and never a built-in position', () {
    final reserved = {
      for (final p in StaffPosition.defaults) p.title.toLowerCase(),
    };
    final seen = <String>{};
    for (final title in suggestedPositions) {
      expect(title.trim(), title);
      expect(title.length, inInclusiveRange(2, 60));
      expect(reserved.contains(title.toLowerCase()), isFalse, reason: title);
      expect(seen.add(title.toLowerCase()), isTrue, reason: 'duplicate $title');
    }
  });

  group('Tutor in the Create account list', () {
    test('Tutor is not a suggestion and not a senior title', () {
      expect(suggestedPositions.map((t) => t.toLowerCase()),
          isNot(contains('tutor')));
      expect(StaffApplication.isSeniorTitle(tutorPosition), isFalse);
    });

    test('"tutor" typed under Other is treated as Tutor, in any case', () {
      expect(isTutorTitle('tutor'), isTrue);
      expect(isTutorTitle('  TUTOR '), isTrue);
      expect(isTutorTitle('Tutor'), isTrue);
    });

    test('other titles are not Tutor', () {
      expect(isTutorTitle('Tutor assistant'), isFalse);
      expect(isTutorTitle('Librarian'), isFalse);
      expect(isTutorTitle(''), isFalse);
    });
  });
}
