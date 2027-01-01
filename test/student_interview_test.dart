import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/student_interview.dart';

void main() {
  test('reads a recorded pass and ignores anything else', () {
    final found = StudentInterview.fromMap(
        {'result': 'passed', 'score': 72.5, 'date': '2027-07-20'});
    expect(found?.score, 72.5);
    expect(found?.date, '2027-07-20');
    expect(StudentInterview.fromMap(null), isNull);
    expect(StudentInterview.fromMap({'result': 'passed'}), isNull);
    expect(StudentInterview.fromMap({'result': 'x', 'score': 5}), isNull);
  });

  test('accepts 0 to 100 with one decimal at most', () {
    expect(StudentInterview.validScore(0), isTrue);
    expect(StudentInterview.validScore(100), isTrue);
    expect(StudentInterview.validScore(72.5), isTrue);
    expect(StudentInterview.validScore(100.5), isFalse);
    expect(StudentInterview.validScore(-1), isFalse);
    expect(StudentInterview.validScore(72.25), isFalse);
  });

  test('writes the score without a trailing .0', () {
    expect(StudentInterview.scoreText(72), '72 out of 100');
    expect(StudentInterview.scoreText(72.5), '72.5 out of 100');
  });
}
