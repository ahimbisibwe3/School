import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/data/models/termination.dart';

void main() {
  test('only a terminated record has a termination', () {
    expect(Termination.fromRecord({'status': 'active'}), isNull);
    expect(Termination.fromRecord({'status': 'suspended'}), isNull);
  });

  test('reads the reason and note', () {
    final t = Termination.fromRecord({
      'status': 'terminated',
      'terminationReason': 'resigned',
      'terminationNote': 'Moved away',
    })!;
    expect(t.reason, TerminationReason.resigned);
    expect(t.note, 'Moved away');
  });

  test('a record ended without a reason still reads', () {
    expect(
      Termination.fromRecord({'status': 'terminated'})!.reason,
      TerminationReason.other,
    );
  });
}
