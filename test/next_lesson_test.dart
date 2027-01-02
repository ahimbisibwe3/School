import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/utils/next_lesson.dart';

void main() {
  const monday = Lesson(
      weekday: 1, start: 480, end: 540, subjectId: 'a', name: 'Anatomy');
  const friday =
      Lesson(weekday: 5, start: 600, subjectId: 'b', name: 'Ethics');

  test('the lesson going on, else the next one', () {
    // 4 January 2027 is a Monday.
    final during = nextLesson([friday, monday], DateTime(2027, 1, 4, 8, 30));
    expect(during!.lesson.name, 'Anatomy');
    final after = nextLesson([friday, monday], DateTime(2027, 1, 4, 9));
    expect(after!.lesson.name, 'Ethics');
    expect(after.day, DateTime(2027, 1, 8));
  });

  test('a week on, and nothing when there are no lessons', () {
    final next = nextLesson([monday], DateTime(2027, 1, 4, 12));
    expect(next!.day, DateTime(2027, 1, 11));
    expect(nextLesson(const [], DateTime(2027, 1, 4)), isNull);
  });
}
