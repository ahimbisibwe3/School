import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:configsch_mobile_app/data/models/school_bio.dart';
import 'package:configsch_mobile_app/widgets/common/accreditation_mark.dart';

void main() {
  test('the PDF line lists verified codes only', () {
    const bio = SchoolBio(codes: {
      'moes': SchoolCode(value: 'ME/1', verified: true),
      'unmc': SchoolCode(value: 'N1'),
      'uhpab': SchoolCode(value: 'U1', verified: true),
    });
    expect(
      bio.accreditationLine,
      'MoES registration: ME/1. UHPAB centre number: U1.',
    );
    expect(bio.isUhpabAccredited, isTrue);
    expect(const SchoolBio().accreditationLine, '');
    expect(const SchoolBio().isUhpabAccredited, isFalse);
  });

  Future<void> show(WidgetTester tester, bool verified) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: AccreditationMark(verified: Stream.value(verified)),
      ),
    ));
    await tester.pump();
  }

  testWidgets('the mark shows when UHPAB is verified', (tester) async {
    await show(tester, true);
    expect(find.text('UHPAB accredited'), findsOneWidget);
  });

  testWidgets('no mark otherwise', (tester) async {
    await show(tester, false);
    expect(find.text('UHPAB accredited'), findsNothing);
  });
}
