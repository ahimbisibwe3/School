import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/coursework.dart';
import 'package:school_app/data/models/coursework_settings.dart';

void main() {
  const full = <String, double>{
    'practical': 5,
    'assignments': 2.5,
    'tests': 2.5,
    'clinical': 5,
    'recordBook': 5,
  };

  test('the original parts add up to 40 and pass at half', () {
    expect(const CourseworkMarks().max, 40);
    expect(const CourseworkMarks().passPercent, 50);
  });

  test('a complete total below the pass mark is a retake', () {
    expect(const CourseworkMarks(full).total, 20);
    expect(const CourseworkMarks(full).isRetake, isFalse);
    final below = CourseworkMarks({...full, 'tests': 2.4});
    expect(below.total, 19.9);
    expect(below.isRetake, isTrue);
  });

  test('adding decimals does not turn a pass into a retake', () {
    const marks = CourseworkMarks({
      'practical': 4.1,
      'assignments': 2.2,
      'tests': 3.4,
      'clinical': 5.6,
      'recordBook': 4.7,
    });
    expect(marks.total, 20);
    expect(marks.isRetake, isFalse);
  });

  test('unfinished marks are never a retake', () {
    const marks = CourseworkMarks({'tests': 1});
    expect(marks.isComplete, isFalse);
    expect(marks.isRetake, isFalse);
  });

  test('typed marks are checked against the weight', () {
    final tests = kCourseworkParts.firstWhere((p) => p.key == 'tests');
    for (final ok in ['', '0', '5', '4.5']) {
      expect(CourseworkMarks.errorFor(tests, ok), isNull, reason: ok);
    }
    for (final bad in ['6', '5.1', '-1', '4.55', 'a', '4,5']) {
      expect(CourseworkMarks.errorFor(tests, bad), isNotNull, reason: bad);
    }
  });

  test('only the marks of the entry\'s own parts are read', () {
    final marks = CourseworkMarks.fromMap({'tests': 4, 'exam': 50});
    expect(marks.values, {'tests': 4.0});
  });

  test('the Registrar\'s own parts and pass mark decide a retake', () {
    const parts = [
      CourseworkComponent('a', 'A', 30),
      CourseworkComponent('b', 'B', 70),
    ];
    const pass = CourseworkMarks({'a': 20, 'b': 30}, parts, 60);
    expect(pass.max, 100);
    expect(pass.percent, 50);
    expect(pass.isRetake, isTrue);
    expect(pass.withValues({'a': 30, 'b': 40}).isRetake, isFalse);
  });

  test('an entry without stored parts reads as the original five', () {
    final entry = CourseworkEntry.fromMap({
      'admissionNumber': 'X/1',
      'subjectId': 's',
      'subjectName': 'S',
      'programType': 'certificateNursing',
      'year': 1,
      'semester': 1,
      'marks': {'tests': 3},
    });
    expect(entry.marks.parts.length, 5);
    final own = CourseworkEntry.fromMap({
      ...entry.toMap(),
      'components': [
        {'key': 'only', 'label': 'Only', 'max': 100},
      ],
      'marks': {'only': 70},
      'passPercent': 55,
      'grade': 'B',
    });
    expect(own.marks.parts.single.key, 'only');
    expect(own.marks.percent, 70);
    expect(own.grade, 'B');
    expect(own.toMap()['passPercent'], 55);
  });
}
