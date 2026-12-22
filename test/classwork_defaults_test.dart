import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/screens/classwork/classwork_defaults.dart';

void main() {
  test('nothing to start from when there is no classwork yet', () {
    expect(nextClassworkDefaults([]), (title: '', outOf: ''));
  });

  test('the next name and the same marks follow the latest classwork', () {
    final d = nextClassworkDefaults([
      {'title': 'Test 2', 'outOf': 20},
      {'title': 'Test 1', 'outOf': 10},
    ]);
    expect(d.title, 'Test 3');
    expect(d.outOf, '20');
  });

  test('a name without a number is not guessed', () {
    final d = nextClassworkDefaults([
      {'title': 'Midterm essay', 'outOf': 0},
    ]);
    expect(d.title, '');
    expect(d.outOf, '');
  });
}
