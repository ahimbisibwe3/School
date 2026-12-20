import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/widgets/staff/phone_prompt.dart';

Widget _host({required bool needed, required Future<void> Function(String) onSave}) =>
    MaterialApp(
      home: Scaffold(
        body: PhonePromptBar(
          needed: needed,
          onSave: onSave,
          child: const Center(child: Text('Home')),
        ),
      ),
    );

void main() {
  testWidgets('shows nothing when a phone is already on file', (tester) async {
    await tester.pumpWidget(_host(needed: false, onSave: (_) async {}));
    expect(find.textContaining('phone number'), findsNothing);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('asks when there is no phone, and saves a valid number',
      (tester) async {
    final saved = <String>[];
    await tester.pumpWidget(_host(needed: true, onSave: (p) async => saved.add(p)));
    expect(find.textContaining('phone number'), findsOneWidget);

    await tester.enterText(find.byType(TextField), ' 0700000000 ');
    await tester.tap(find.text('Save'));
    await tester.pump();

    expect(saved, ['0700000000']);
  });

  testWidgets('refuses a number that is too short and saves nothing',
      (tester) async {
    final saved = <String>[];
    await tester.pumpWidget(_host(needed: true, onSave: (p) async => saved.add(p)));

    await tester.enterText(find.byType(TextField), '12');
    await tester.tap(find.text('Save'));
    await tester.pump();

    expect(saved, isEmpty);
    expect(find.text('Enter a phone number'), findsOneWidget);
  });

  testWidgets('"Not now" hides it until the number is no longer needed',
      (tester) async {
    await tester.pumpWidget(_host(needed: true, onSave: (_) async {}));
    await tester.tap(find.text('Not now'));
    await tester.pump();
    expect(find.textContaining('phone number'), findsNothing);

    // Saved (or signed out), then needed again at the next sign-in.
    await tester.pumpWidget(_host(needed: false, onSave: (_) async {}));
    await tester.pumpWidget(_host(needed: true, onSave: (_) async {}));
    expect(find.textContaining('phone number'), findsOneWidget);
  });

  testWidgets('the screen underneath keeps its state when the bar appears',
      (tester) async {
    Widget host(bool needed) => MaterialApp(
          home: Scaffold(
            body: PhonePromptBar(
              needed: needed,
              onSave: (_) async {},
              child: const _Counter(),
            ),
          ),
        );
    await tester.pumpWidget(host(false));
    await tester.tap(find.byType(_Counter));
    await tester.pump();
    expect(find.text('taps: 1'), findsOneWidget);

    await tester.pumpWidget(host(true));
    expect(find.text('taps: 1'), findsOneWidget);
  });
}

class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int taps = 0;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => setState(() => taps++),
        child: Center(child: Text('taps: $taps')),
      );
}
