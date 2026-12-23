import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/core/utils/class_catalogue.dart';

void main() {
  const group = ClassGroup(
    programType: ProgramType.certificateNursing,
    setNumber: 34,
    year: 1,
    semester: 2,
    studentCount: 1,
  );

  test('a class reads the same in every list, whatever the sort', () {
    expect(group.rowTitle(ClassSort.byDefault), 'Certificate · Nursing · Set 34');
    expect(group.rowTitle(ClassSort.bySet), 'Nursing');
    expect(group.rowTitle(ClassSort.byCourse), 'Set 34 · Year 1 Semester 2');
    expect(group.rowSubtitle(ClassSort.byDefault, 1),
        'Year 1 Semester 2 · Set 34 · 1 subject · 1 student');
    expect(group.rowSubtitle(ClassSort.byCourse, 0),
        'Set 34 · 0 subjects · 1 student');
  });

  test('headings follow the sort', () {
    expect(group.headingFor(ClassSort.byDefault), isNull);
    expect(group.headingFor(ClassSort.bySet),
        'Certificate · Set 34 · Year 1 Semester 2');
    expect(group.headingFor(ClassSort.byCourse), 'Certificate');
  });

  test('only the chosen set is listed, with retake students beside it', () {
    expect(attendsWithSet(34, 34), isTrue);
    expect(attendsWithSet(33, 34), isFalse);
    expect(attendsWithSet(33.5, 34), isTrue);
    expect(attendsWithSet(null, 34), isFalse);
    expect(attendsWithSet(33, null), isTrue);
  });
}
