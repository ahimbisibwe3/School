import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/circular_requirement.dart';

CircularRequirement item(String name) =>
    CircularRequirement(id: 'a', name: name, quantity: '3');

void main() {
  test('reams are recognised however they are written', () {
    expect(item('Reams').isReams, isTrue);
    expect(item('ream').isReams, isTrue);
    expect(item('Reams (White moon)').isReams, isTrue);
    expect(item('Brooms').isReams, isFalse);
  });

  test('the chosen kind is read from the name', () {
    expect(item('Reams').paperKind, isNull);
    expect(item(CircularRequirement.reamsNamed('White moon')).paperKind,
        'White moon');
    expect(item(CircularRequirement.reamsNamed('Ruled paper')).paperKind,
        'Ruled paper');
    expect(item('Brooms').paperKind, isNull);
  });

  test('changing the kind keeps it the same item across semesters', () {
    expect(item(CircularRequirement.reamsNamed('White moon')).key,
        item(CircularRequirement.reamsNamed('Ruled paper')).key);
    expect(item(CircularRequirement.reamsNamed('Ruled paper')).key,
        CircularRequirement.matchKey('Reams'));
  });
}
