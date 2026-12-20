import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/core/constants/position_suggestions.dart';

void main() {
  const all = ['Accountant', 'Cook', 'Lab Technician', 'Librarian', 'Matron'];

  test('an empty search keeps the whole list', () {
    expect(filterPositions(all, ''), all);
    expect(filterPositions(all, '   '), all);
  });

  test('matching ignores case', () {
    expect(filterPositions(all, 'COOK'), ['Cook']);
  });

  test('names that start with the search come before names that contain it',
      () {
    expect(filterPositions(all, 'a'),
        ['Accountant', 'Lab Technician', 'Librarian', 'Matron']);
  });

  test('no match gives an empty list', () {
    expect(filterPositions(all, 'zzz'), isEmpty);
  });
}
