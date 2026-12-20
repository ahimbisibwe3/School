import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/data/models/topic_progress.dart';

void main() {
  const a = TopicProgress(subjectId: 's', topic: 'A', percent: 100);
  const b = TopicProgress(subjectId: 's', topic: 'B', percent: 50);

  test('the total averages current topics, counting unmarked ones as 0', () {
    expect(subjectTotal(['A', 'B'], [a, b]), 75);
    expect(subjectTotal(['A', 'B', 'C'], [a, b]), 50);
    expect(subjectTotal(['B'], [a, b]), 50);
  });

  test('the total is 100 only when every topic is finished', () {
    const almost = TopicProgress(subjectId: 's', topic: 'B', percent: 99);
    expect(subjectTotal(['A', 'B'], [a, almost]), 99);
  });

  test('an undivided subject uses its single record', () {
    const whole = TopicProgress(subjectId: 's', percent: 40);
    expect(subjectTotal([], [whole, a]), 40);
    expect(subjectTotal([], []), 0);
  });

  test('labels', () {
    expect(progressLabel(0), 'Not started');
    expect(progressLabel(40), 'Unfinished · 40%');
    expect(progressLabel(100), 'Finished');
  });

  test('document IDs match the rules and never contain a slash', () {
    expect(TopicProgress.idFor('s1', null), 's1');
    expect(TopicProgress.idFor('s1', 'Bones / Joints'),
        's1__Bones %2F Joints');
    expect(TopicProgress.idFor('s1', 'a%2Fb'),
        isNot(TopicProgress.idFor('s1', 'a/b')));
  });
}
