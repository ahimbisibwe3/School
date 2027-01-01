import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/widgets/common/action_stack.dart';

Widget _host(double width) => MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: ActionStack(
              children: [
                FilledButton(onPressed: () {}, child: const Text('One')),
                OutlinedButton(onPressed: () {}, child: const Text('Two')),
                OutlinedButton(onPressed: () {}, child: const Text('Three')),
              ],
            ),
          ),
        ),
      ),
    );

void main() {
  testWidgets('on a phone the buttons stack at full width with a gap',
      (tester) async {
    await tester.pumpWidget(_host(320));
    final one = tester.getRect(find.byType(FilledButton));
    final two = tester.getRect(find.widgetWithText(OutlinedButton, 'Two'));
    final three = tester.getRect(find.widgetWithText(OutlinedButton, 'Three'));
    expect(one.width, 320);
    expect(two.width, 320);
    expect(two.top - one.bottom, ActionStack.gapFor(320, 600));
    expect(three.top - two.bottom, ActionStack.gapFor(320, 600));
  });

  testWidgets('on a wide screen they sit side by side', (tester) async {
    await tester.pumpWidget(_host(900));
    final one = tester.getRect(find.byType(FilledButton));
    final two = tester.getRect(find.widgetWithText(OutlinedButton, 'Two'));
    expect(two.left, greaterThan(one.right));
    expect((two.center.dy - one.center.dy).abs(), lessThan(1));
  });

  test('the gap grows with the width', () {
    expect(ActionStack.gapFor(320, 600), lessThan(ActionStack.gapFor(450, 600)));
    expect(ActionStack.gapFor(450, 600), lessThan(ActionStack.gapFor(900, 600)));
  });

  testWidgets('bigger text makes taller buttons, not clipped ones',
      (tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
        child: _host(320),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(find.byType(FilledButton)).height,
      greaterThan(40),
    );
  });
}
