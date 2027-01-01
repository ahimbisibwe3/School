// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/semester_calendar.dart';

void main() {
  final today = DateTime(2026, 12, 2);
  group('SemesterCalendar.check', () {
    const calendar = SemesterCalendar(
      startsOn: '2026-08-03',
      endsOn: '2026-12-18',
      nextStartsOn: '2027-01-11',
      nextEndsOn: '2027-05-28',
    );

    test('accepts sensible dates', () {
      expect(
        calendar.check(CalendarDate.nextStartsOn, DateTime(2027, 1, 18), today),
        isNull,
      );
      expect(
        calendar.check(CalendarDate.endsOn, DateTime(2026, 12, 20), today),
        isNull,
      );
    });

    test('the next semester must start after today', () {
      expect(
        calendar.check(CalendarDate.nextStartsOn, today, today),
        isNotNull,
      );
      expect(
        const SemesterCalendar()
            .check(CalendarDate.nextStartsOn, DateTime(2026, 12, 1), today),
        isNotNull,
      );
      expect(
        const SemesterCalendar()
            .check(CalendarDate.nextStartsOn, DateTime(2026, 12, 3), today),
        isNull,
      );
    });

    test('the next semester must start after this one ends', () {
      expect(
        calendar.check(CalendarDate.nextStartsOn, DateTime(2026, 12, 18), today),
        isNotNull,
      );
      expect(
        calendar.check(CalendarDate.nextStartsOn, DateTime(2026, 12, 19), today),
        isNull,
      );
    });

    test('a start comes before its end, and an end after its start', () {
      expect(
        calendar.check(CalendarDate.startsOn, DateTime(2026, 12, 18), today),
        isNotNull,
      );
      expect(
        calendar.check(CalendarDate.endsOn, DateTime(2026, 8, 3), today),
        isNotNull,
      );
      expect(
        calendar.check(CalendarDate.nextEndsOn, DateTime(2027, 1, 11), today),
        isNotNull,
      );
      expect(
        calendar.check(CalendarDate.nextStartsOn, DateTime(2027, 5, 28), today),
        isNotNull,
      );
    });

    test('with nothing set yet, only the day itself is checked', () {
      const empty = SemesterCalendar();
      expect(empty.check(CalendarDate.endsOn, DateTime(2026, 12, 18), today),
          isNull);
      expect(empty.check(CalendarDate.nextEndsOn, DateTime(2027, 5, 28), today),
          isNull);
    });
  });
  group('CalendarDate', () {
    test('names match the stored fields', () {
      expect(
        CalendarDate.values.map((d) => d.name).toList(),
        ['startsOn', 'endsOn', 'nextStartsOn', 'nextEndsOn'],
      );
    });
  });
}
