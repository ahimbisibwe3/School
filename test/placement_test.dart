import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/placement.dart';
import 'package:school_app/data/models/semester_calendar.dart';

void main() {
  const placement = Placement(
    id: 'a',
    hospital: 'Mulago',
    activities: 'Ward rounds',
    experience: 'Triage',
    startDate: '2026-12-01',
    endDate: '2026-12-14',
  );

  test('the stage follows the dates, both ends included', () {
    expect(placement.stage(DateTime(2026, 11, 30, 23)), 'Upcoming');
    expect(placement.stage(DateTime(2026, 12, 1)), 'Current');
    expect(placement.stage(DateTime(2026, 12, 14, 23)), 'Current');
    expect(placement.stage(DateTime(2026, 12, 15)), 'Completed');
  });

  test('a placement cannot end before it starts', () {
    expect(Placement.dateError('2026-12-02', '2026-12-01'), isNotNull);
    expect(Placement.dateError('2026-12-01', '2026-12-01'), isNull);
  });

  test('saved fields read back', () {
    final read = Placement.fromMap('a', placement.toMap());
    expect(read.toMap(), placement.toMap());
  });

  group('semesters', () {
    final calendar = SemesterCalendar.fromMap({
      'startsOn': '2026-08-03',
      'endsOn': '2026-12-18',
      'nextStartsOn': '2027-01-11',
      'nextEndsOn': '2027-05-28',
    });

    test('inside this semester or inside the next is fine, edges included', () {
      expect(Placement.windowProblem('2026-08-03', '2026-12-18', calendar), isNull);
      expect(Placement.windowProblem('2027-01-11', '2027-03-01', calendar), isNull);
    });

    test('before, after, across or between the semesters is refused', () {
      expect(Placement.windowProblem('2026-07-01', '2026-09-01', calendar),
          contains('starts before the semester'));
      expect(Placement.windowProblem('2026-12-01', '2026-12-30', calendar),
          contains('ends after this semester (ends 2026-12-18)'));
      expect(Placement.windowProblem('2026-12-20', '2027-01-05', calendar),
          contains('between two semesters'));
      expect(Placement.windowProblem('2027-12-01', '2027-12-10', calendar),
          contains('starts after'));
    });

    test('with no semester dates, nothing can be placed', () {
      expect(Placement.windowProblem('2026-09-01', '2026-10-01', SemesterCalendar.fromMap({})),
          contains('Set the semester dates'));
    });

    test('only complete, ordered dates make a window', () {
      expect(Placement.windowsOf(calendar).length, 2);
      expect(
        Placement.windowsOf(SemesterCalendar.fromMap({'startsOn': '2026-08-03'})),
        isEmpty,
      );
    });
  });

  group('overlap', () {
    Placement at(String id, String start, String end) => Placement(
          id: id,
          hospital: 'Mbarara',
          activities: 'a',
          experience: 'b',
          startDate: start,
          endDate: end,
        );

    test('placements that share a day collide, touching ends included', () {
      final others = [at('a', '2026-09-10', '2026-09-30')];
      expect(Placement.overlapProblem(at('b', '2026-09-01', '2026-09-10'), others), contains('Mbarara'));
      expect(Placement.overlapProblem(at('b', '2026-09-30', '2026-10-15'), others), isNotNull);
      expect(Placement.overlapProblem(at('b', '2026-09-12', '2026-09-15'), others), isNotNull);
    });

    test('a gap between them is free, and a placement never collides with itself', () {
      final others = [at('a', '2026-09-10', '2026-09-30')];
      expect(Placement.overlapProblem(at('b', '2026-10-01', '2026-10-15'), others), isNull);
      expect(Placement.overlapProblem(at('a', '2026-09-10', '2026-09-30'), others), isNull);
      expect(Placement.overlapProblem(at('b', '2026-09-01', '2026-09-30'), const []), isNull);
    });
  });
}
