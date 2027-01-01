import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/data/models/circular_class.dart';
import 'package:school_app/data/models/circular_plan.dart';
import 'package:school_app/data/models/circular_requirement.dart';
import 'package:school_app/data/models/fee_line.dart';
import 'package:school_app/data/models/student_draft.dart';
import 'package:school_app/screens/bursar/circular/student_draft_screen.dart';

StudentDraft draft() => StudentDraft(
  title: 'Semester one 2027',
  block: const CircularClass(
    programType: ProgramType.diplomaExtensionNursing,
    year: 1,
    semester: 2,
    label: 'DNE/DME (1:2)',
    lines: [FeeLine(name: 'Tuition', amount: 1000000)],
    plan: CircularPlan(startMinimum: 500000),
    requirements: [
      CircularRequirement(id: 'a', name: 'Gloves', quantity: '2 boxes'),
    ],
  ),
  bio: const [
    DraftBioRow(label: 'Name', value: 'Mary Akello'),
    DraftBioRow(label: 'Phone', value: '0700000000', on: false),
  ],
);

void main() {
  StudentDraft? result;

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 8000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    result = null;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await editStudentDraft(
              context,
              studentName: 'Mary Akello',
              semester: '20270105-0900-student-MaryAkello',
              paymentNumber: 'ABCD12',
              draft: draft(),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('an edit and a left-out part come back in the draft', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('About the student'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Class heading'),
      'Nursing year one',
    );
    // The Requirements switch is the one after the heading "Requirements".
    final switches = find.byType(Switch);
    // Bio rows come first (2), then one per part: before, fees, plan,
    // requirements, payment, reporting.
    await tester.tap(switches.at(2 + 3));
    await tester.pumpAndSettle();
    expect(find.text('Left out of this circular.'), findsOneWidget);
    await tester.tap(find.text('Use this'));
    await tester.pumpAndSettle();
    expect(result, isNotNull);
    expect(result!.block.label, 'Nursing year one');
    expect(result!.removed, {'requirements'});
    expect(result!.shownBio.map((r) => r.label), ['Name']);
  });

  testWidgets('a problem is shown and nothing is returned', (tester) async {
    await open(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Title'), '');
    await tester.tap(find.text('Use this circular'));
    await tester.pumpAndSettle();
    expect(find.text('Give the circular a title.'), findsOneWidget);
    expect(result, isNull);
  });
}
