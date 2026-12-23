import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/position_welcome.dart';
import 'package:school_app/core/constants/position_suggestions.dart';

void main() {
  test('a chaplain and an askari each get their own line', () {
    expect(positionWelcome('Chaplain'), contains('chapel'));
    expect(positionWelcome('askari'), contains('gate'));
    expect(positionWelcome('Security guard'), contains('gate'));
    expect(positionWelcome('Assistant Cook'), contains('meal'));
  });

  test('any other title, or none, gets the general line', () {
    expect(positionWelcome('Beekeeper'), positionWelcome(null));
    expect(positionWelcome(''), contains('Public Space'));
  });

  test('every suggested position has a line, even if it is the general one', () {
    for (final p in suggestedPositions) {
      expect(positionWelcome(p), isNotEmpty, reason: p);
    }
  });
}
