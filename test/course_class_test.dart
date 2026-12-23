import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/core/utils/class_catalogue.dart';
import 'package:school_app/core/utils/course_class.dart';

ClassGroup g(ProgramType type, num set, int year, int semester, int n) =>
    ClassGroup(
      programType: type,
      setNumber: set,
      year: year,
      semester: semester,
      studentCount: n,
    );

void main() {
  test('sets in the same year and semester become one class', () {
    final merged = courseClasses([
      g(ProgramType.certificateNursing, 21, 1, 1, 10),
      g(ProgramType.certificateNursing, 22, 1, 1, 12),
      g(ProgramType.certificateNursing, 22, 1, 2, 9),
    ]);
    expect(merged.length, 2);
    final first = merged.firstWhere((c) => c.semester == 1);
    expect(first.studentCount, 22);
    expect(first.sets, [22, 21]);
    expect(first.setsTitle, 'Sets 22, 21');
    expect(first.when, 'Year 1 Semester 1');
  });

  test('one set reads as Set 22 and the key ignores the set', () {
    final one = courseClasses([g(ProgramType.diplomaDirectNursing, 14, 2, 1, 5)]);
    expect(one.single.setsTitle, 'Set 14');
    expect(one.single.key, 'diplomaDirectNursing|2|1');
  });

  test('series come in the registrar order: extension, direct, certificate', () {
    final all = courseClasses([
      g(ProgramType.certificateNursing, 22, 1, 1, 1),
      g(ProgramType.diplomaExtensionNursing, 9, 1, 1, 1),
      g(ProgramType.diplomaDirectNursing, 14, 1, 1, 1),
    ]);
    expect([for (final c in all) c.series],
        [CourseSeries.extension, CourseSeries.direct, CourseSeries.certificate]);
  });
}
