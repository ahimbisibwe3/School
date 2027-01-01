import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/placement.dart';

void main() {
  group('a placement cannot end before it starts', () {
    test('an end before the start is refused', () {
      expect(Placement.dateError('2027-03-10', '2027-03-09'), isNotNull);
      expect(Placement.dateError('2027-03-10', '2026-12-31'), isNotNull);
    });

    test('the same day, a later day or a missing date is fine', () {
      expect(Placement.dateError('2027-03-10', '2027-03-10'), isNull);
      expect(Placement.dateError('2027-03-10', '2027-05-01'), isNull);
      expect(Placement.dateError('', '2027-05-01'), isNull);
      expect(Placement.dateError('2027-03-10', ''), isNull);
    });
  });
}
