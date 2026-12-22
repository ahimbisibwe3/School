import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/circular_semester_dates.dart';
import 'package:school_app/data/models/semester_calendar.dart';

void main() {
  const calendar = SemesterCalendar(
    startsOn: '2026-09-01',
    endsOn: '2026-12-20',
    nextStartsOn: '2027-01-18',
    nextEndsOn: '2027-05-15',
  );

  test('this semester, until it has ended', () {
    final before = circularSemesterDates(calendar, DateTime(2026, 8, 1))!;
    expect(circularDay(before.start), '2026-09-01');
    final last = circularSemesterDates(calendar, DateTime(2026, 12, 20))!;
    expect(circularDay(last.end), '2026-12-20');
  });

  test('the next semester once this one has ended', () {
    final next = circularSemesterDates(calendar, DateTime(2026, 12, 22))!;
    expect(circularDay(next.start), '2027-01-18');
    expect(circularDay(next.end), '2027-05-15');
  });

  test('nothing when the calendar has no usable pair', () {
    expect(circularSemesterDates(const SemesterCalendar(), DateTime(2026, 9, 5)),
        isNull);
    expect(
      circularSemesterDates(
        const SemesterCalendar(startsOn: '2026-09-01', endsOn: '2026-12-20'),
        DateTime(2026, 12, 22),
      ),
      isNull,
    );
  });
}
