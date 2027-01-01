// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/semester_calendar.dart';

void main() {
  group('SemesterCalendar.fromMap', () {
    test('reads the four dates', () {
      final c = SemesterCalendar.fromMap({
        'startsOn': '2026-08-03',
        'endsOn': '2026-12-18',
        'nextStartsOn': '2027-01-11',
        'nextEndsOn': '2027-05-28',
        'reminderFor': '2026-12-18',
      });
      expect(c.startsOn, '2026-08-03');
      expect(c.endsOn, '2026-12-18');
      expect(c.nextStartsOn, '2027-01-11');
      expect(c.nextEndsOn, '2027-05-28');
      expect(c.nextIsSet, isTrue);
    });

    test('a missing, cleared or impossible date reads as unset', () {
      final c = SemesterCalendar.fromMap({
        'startsOn': null,
        'endsOn': '2026-02-31',
        'nextStartsOn': 20270111,
      });
      expect(c.startsOn, isNull);
      expect(c.endsOn, isNull);
      expect(c.nextStartsOn, isNull);
      expect(c.nextIsSet, isFalse);
      expect(SemesterCalendar.fromMap(null).endsOn, isNull);
    });

    test('the next semester is set only when both dates are', () {
      expect(
        const SemesterCalendar(nextStartsOn: '2027-01-11').nextIsSet,
        isFalse,
      );
    });
  });
}
