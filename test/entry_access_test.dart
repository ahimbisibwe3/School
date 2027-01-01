// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:school_app/data/services/entry_access.dart';
import 'package:school_app/screens/shared/role_select_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('EntryOptions.decide (the plan\'s four cases)', () {
    test('recognised phone, registration open: Staff and Student', () {
      final o = EntryOptions.decide(open: true, recognised: true);
      expect([o.showStaff, o.showStudent, o.showStaffAccessLink],
          [true, true, false]);
    });

    test('recognised phone, registration closed: Staff only', () {
      final o = EntryOptions.decide(open: false, recognised: true);
      expect([o.showStaff, o.showStudent, o.showStaffAccessLink],
          [true, false, false]);
    });

    test('other phone, registration open: Staff and Student', () {
      final o = EntryOptions.decide(open: true, recognised: false);
      expect([o.showStaff, o.showStudent, o.showStaffAccessLink],
          [true, true, false]);
    });

    test('other phone, registration closed: Student and "Staff access"', () {
      final o = EntryOptions.decide(open: false, recognised: false);
      expect([o.showStaff, o.showStudent, o.showStaffAccessLink],
          [false, true, true]);
    });
  });
  group('remembering the last answer', () {
    test('encodes and decodes', () {
      const o = EntryOptions(
          showStaff: true, showStudent: false, showStaffAccessLink: true);
      expect(o.encode(), '101');
      final back = EntryOptions.decode('101')!;
      expect([back.showStaff, back.showStudent, back.showStaffAccessLink],
          [true, false, true]);
    });

    test('ignores anything that is not three 0/1 characters', () {
      expect(EntryOptions.decode(null), isNull);
      expect(EntryOptions.decode(''), isNull);
      expect(EntryOptions.decode('10'), isNull);
      expect(EntryOptions.decode('1012'), isNull);
      expect(EntryOptions.decode('abc'), isNull);
    });

    test('a recognised phone keeps its answer when it cannot check', () {
      final o = EntryAccess.fallback('110');
      expect([o.showStaff, o.showStudent, o.showStaffAccessLink],
          [true, true, false]);
    });

    test('any other phone that cannot check gets Student and "Staff access"', () {
      final o = EntryAccess.fallback(null);
      expect([o.showStaff, o.showStudent, o.showStaffAccessLink],
          [false, true, true]);
    });
  });
}
