import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/widgets/staff/staff_drawer.dart';

void main() {
  late List<String> taps;

  Widget host({String? initiallyOpen}) {
    taps = [];
    return MaterialApp(
      home: Scaffold(
        body: DrawerAccordion(
          initiallyOpen: initiallyOpen,
          onAct: (action) => action(),
          sections: [
            DrawerSection(
              icon: Icons.people,
              label: 'Students',
              entries: [
                DrawerEntry(
                  icon: Icons.person_add,
                  label: 'Register student',
                  onTap: () => taps.add('register'),
                ),
                DrawerEntry(
                  icon: Icons.payments,
                  label: 'Student fees',
                  onTap: () => taps.add('fees'),
                ),
              ],
            ),
            DrawerSection(
              icon: Icons.account_tree,
              label: 'Academic Structure',
              entries: [
                DrawerEntry(
                  icon: Icons.calendar_month,
                  label: 'Timetables',
                  onTap: () => taps.add('timetables'),
                ),
              ],
            ),
            DrawerSection(
              icon: Icons.campaign,
              label: 'Public Space',
              onTap: () => taps.add('public'),
            ),
          ],
        ),
      ),
    );
  }

  testWidgets('sections start closed and open when tapped', (tester) async {
    await tester.pumpWidget(host());
    expect(find.text('Register student'), findsNothing);

    await tester.tap(find.text('Students'));
    await tester.pumpAndSettle();
    expect(find.text('Register student'), findsOneWidget);
    expect(find.text('Student fees'), findsOneWidget);
  });

  testWidgets('tapping an open section closes it', (tester) async {
    await tester.pumpWidget(host());
    await tester.tap(find.text('Students'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Students'));
    await tester.pumpAndSettle();
    expect(find.text('Register student'), findsNothing);
  });

  testWidgets('opening another section closes the first', (tester) async {
    await tester.pumpWidget(host());
    await tester.tap(find.text('Students'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Academic Structure'));
    await tester.pumpAndSettle();
    expect(find.text('Register student'), findsNothing);
    expect(find.text('Timetables'), findsOneWidget);
  });

  testWidgets('a section can start open and its options run', (tester) async {
    await tester.pumpWidget(host(initiallyOpen: 'Students'));
    expect(find.text('Student fees'), findsOneWidget);
    await tester.tap(find.text('Student fees'));
    expect(taps, ['fees']);
  });

  testWidgets('a section with no options goes straight to its screen',
      (tester) async {
    await tester.pumpWidget(host());
    await tester.tap(find.text('Public Space'));
    expect(taps, ['public']);
  });

  test('a drawer action is handed to the screen exactly once', () {
    DrawerActions.request('addStaff');
    expect(DrawerActions.take('positions'), isFalse);
    expect(DrawerActions.take('addStaff'), isTrue);
    expect(DrawerActions.take('addStaff'), isFalse);
  });
}
