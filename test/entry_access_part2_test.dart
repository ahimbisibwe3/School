// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:school_app/data/services/entry_access.dart';
import 'package:school_app/screens/shared/role_select_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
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
