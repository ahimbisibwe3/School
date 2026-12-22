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

  test('the upcoming start is the first one not behind today', () {
    String? day(DateTime? d) => d == null ? null : circularDay(d);
    expect(day(upcomingSemesterStart(calendar, DateTime(2026, 8, 1))),
        '2026-09-01');
    expect(day(upcomingSemesterStart(calendar, DateTime(2026, 9, 1))),
        '2026-09-01');
    expect(day(upcomingSemesterStart(calendar, DateTime(2026, 10, 1))),
        '2027-01-18');
    expect(upcomingSemesterStart(calendar, DateTime(2027, 2, 1)), isNull);
  });

  test('the academic year starts in July or later', () {
    expect(academicYearFor(DateTime(2026, 9, 1)), '2026/27');
    expect(academicYearFor(DateTime(2027, 1, 18)), '2026/27');
    expect(academicYearFor(DateTime(2099, 8, 1)), '2099/00');
  });

  test('a new intake is labelled by the month and year it begins', () {
    expect(intakeLabelFor(DateTime(2026, 7, 6)), 'JULY26');
    expect(intakeLabelFor(DateTime(2027, 1, 18)), 'JANUARY27');
  });
}
