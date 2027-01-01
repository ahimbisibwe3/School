// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/core/constants/course_catalogue.dart';

void main() {
  const track = ProgramType.certificateNursing;
  test('a unit is recognised however it was added', () {
    final unit = standardUnits(track, 1, 2)[0]; // Anatomy II
    bool has(String id, String name) =>
        hasUnit(track, unit, [(id: id, name: name)]);
    expect(has('certificateNursing_CN121', 'Renamed'), isTrue);
    expect(has('abc', ' anatomy and physiology ii'), isTrue);
    expect(has('abc', 'CN121 Anatomy'), isTrue);
    expect(has('abc', 'Anatomy'), isFalse);
    final practical = standardUnits(track, 2, 1)[3];
    expect(
      hasUnit(track, practical, [(id: 'abc', name: 'Practicals')]),
      isFalse,
    );
  });
}
