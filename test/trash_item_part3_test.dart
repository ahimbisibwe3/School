// ignore_for_file: unused_import
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/semester_end.dart';
import 'package:school_app/data/models/trash_item.dart';
import 'package:school_app/data/repositories/trash_repository.dart';

void main() {
  group('SemesterEnd', () {
    test('formats and parses YYYY-MM-DD', () {
      expect(SemesterEnd.format(DateTime(2026, 3, 9)), '2026-03-09');
      expect(SemesterEnd.parse('2026-03-09'), DateTime(2026, 3, 9));
    });

    test('refuses text that is not a real date', () {
      expect(SemesterEnd.parse(null), isNull);
      expect(SemesterEnd.parse('9 March'), isNull);
      expect(SemesterEnd.parse('2026-02-31'), isNull);
      expect(SemesterEnd.parse('2026-13-01'), isNull);
    });

    test('counts days to the end, negative once passed', () {
      const end = SemesterEnd('2026-12-20');
      expect(end.daysLeft(DateTime(2026, 12, 17, 15)), 3);
      expect(end.daysLeft(DateTime(2026, 12, 20)), 0);
      expect(end.daysLeft(DateTime(2026, 12, 21)), -1);
      expect(const SemesterEnd(null).daysLeft(DateTime(2026, 12, 1)), isNull);
    });
  });
}
