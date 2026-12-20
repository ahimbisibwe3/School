import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:configsch_mobile_app/data/services/entry_access.dart';
import 'package:configsch_mobile_app/screens/shared/role_select_screen.dart';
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

  group('EntryAccess.load', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    Future<List<bool>> run({
      bool? open,
      bool? recognised,
    }) async {
      final o = await EntryAccess.load(
        open: () async => open,
        recognised: () async => recognised,
      );
      return [o.showStaff, o.showStudent, o.showStaffAccessLink];
    }

    test('uses the live answers when it can check', () async {
      expect(await run(open: false, recognised: true), [true, false, false]);
    });

    test('offline on first launch: Student and "Staff access"', () async {
      expect(await run(open: null, recognised: null), [false, true, true]);
    });

    test('a recognised phone that goes offline keeps its Staff entry', () async {
      expect(await run(open: false, recognised: true), [true, false, false]);
      expect(await run(open: null, recognised: null), [true, false, false]);
    });

    test('losing recognition forgets the remembered answer', () async {
      await run(open: false, recognised: true);
      expect(await run(open: false, recognised: false), [false, true, true]);
      expect(await run(open: null, recognised: null), [false, true, true]);
    });

    test('one missing answer counts as unable to check', () async {
      expect(await run(open: true, recognised: null), [false, true, true]);
      expect(await run(open: null, recognised: true), [false, true, true]);
    });

    test('a thrown error counts as unable to check', () async {
      final o = await EntryAccess.load(
        open: () async => throw Exception('offline'),
        recognised: () async => true,
      );
      expect([o.showStaff, o.showStudent, o.showStaffAccessLink],
          [false, true, true]);
    });
  });

  group('the entry screen', () {
    testWidgets('always shows Staff, Student and Public, in that order',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(home: RoleSelectScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Staff'), findsOneWidget);
      expect(find.text('Student'), findsOneWidget);
      expect(find.text('Public'), findsOneWidget);
      expect(find.text('Continue without login'), findsNothing);
      expect(find.text('Staff access'), findsNothing);

      final staff = tester.getTopLeft(find.text('Staff')).dy;
      final student = tester.getTopLeft(find.text('Student')).dy;
      final public = tester.getTopLeft(find.text('Public')).dy;
      expect(staff < student && student < public, isTrue);
    });
  });
}
