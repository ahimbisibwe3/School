// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/data/models/circular.dart';
import 'package:school_app/data/models/circular_class.dart';
import 'package:school_app/data/models/circular_dates.dart';

import 'circular_fixtures.dart';

void main() {
  group('CircularDates', () {
    test('accepts a real day and a 24-hour time', () {
      const d = CircularDates(reportingDate: '2027-01-15', reportingTime: '17:00');
      expect(d.problems, isEmpty);
    });

    test('refuses 30 February, a bad time and a long note', () {
      expect(const CircularDates(reportingDate: '2027-02-30', reportingTime: '17:00')
          .problems.length, 1);
      expect(const CircularDates(reportingDate: '2027-01-15', reportingTime: '5pm')
          .problems.length, 1);
      expect(CircularDates(
        reportingDate: '2027-01-15',
        reportingTime: '24:00',
        note: 'x' * 301,
      ).problems.length, 2);
    });

    test('an empty note is not written', () {
      const d = CircularDates(reportingDate: '2027-01-15', reportingTime: '09:30');
      expect(d.toMap().containsKey('note'), isFalse);
    });
  });
  test('the default opening is plain, short and fits the 2000-letter limit', () {
    expect(Circular.defaultIntro.trim(), isNotEmpty);
    expect(Circular.defaultIntro.length, lessThan(2000));
  });
}
