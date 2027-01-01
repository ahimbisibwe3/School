import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/data/models/notice_target.dart';

void main() {
  test('a target holds a name and class/set only', () {
    final t = NoticeTarget.fromJson({
      'id': 'a',
      'name': 'Ann',
      'programme': 'certificateNursing',
      'year': 2,
      'setNumber': 15.5,
    })!;
    expect(t.subtitle, contains('year 2'));
    expect(t.subtitle, contains('set 15.5'));
    expect(NoticeTarget.setLabel(15), '15');
  });

  test('a row the app does not understand is left out', () {
    expect(NoticeTarget.fromJson({'id': 'a', 'name': 'Ann'}), isNull);
    expect(
      NoticeTarget.fromJson(
          {'id': 'a', 'name': 'A', 'programme': 'nope', 'year': 1}),
      isNull,
    );
  });

  test('a scope is written the way the Worker reads it', () {
    expect(
      const NoticeScope.classOf(ProgramType.certificateNursing, 2).toJson(),
      {'kind': 'class', 'programme': 'certificateNursing', 'year': 2},
    );
    expect(const NoticeScope.setOf(ProgramType.certificateNursing, 15.5).toJson(),
        {'kind': 'set', 'programme': 'certificateNursing', 'setNumber': 15.5});
    expect(const NoticeScope.student('a').toJson(),
        {'kind': 'student', 'studentId': 'a'});
  });

  test('custom staff get classes and sets and no students', () {
    final t = NoticeTargets.fromJson({
      'classes': [
        {'programme': 'certificateNursing', 'year': 2},
        {'programme': 'nonsense', 'year': 1},
      ],
      'sets': [
        {'programme': 'certificateNursing', 'setNumber': 15.5},
      ],
    });
    expect(t.classes.length, 1);
    expect(t.classes.first.year, 2);
    expect(t.sets.single.set, 15.5);
    expect(t.students, isNull);
    expect(t.canPickStudent, isFalse);
  });

  test('the Registrar and the Bursar also get the students', () {
    final t = NoticeTargets.fromJson({
      'classes': [],
      'sets': [],
      'students': [
        {
          'id': 'a',
          'name': 'Ann',
          'programme': 'certificateNursing',
          'year': 2,
          'setNumber': 15,
        },
      ],
    });
    expect(t.canPickStudent, isTrue);
    expect(t.students!.single.name, 'Ann');
  });
}
