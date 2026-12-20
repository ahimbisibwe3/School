import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/data/models/staff_position.dart';

void main() {
  test('built-in positions are listed by rank', () {
    expect(
      [for (final p in StaffPosition.defaults) p.title],
      ['Principal', 'Deputy Principal', 'Registrar', 'Bursar'],
    );
  });
}
