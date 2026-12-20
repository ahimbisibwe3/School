import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/data/models/notice.dart';
import 'package:configsch_mobile_app/data/models/student_question.dart';

void main() {
  test('a question is open until it has an answer', () {
    final open = StudentQuestion.fromMap('q', {'text': 'Why?'});
    expect(open.isOpen, isTrue);
    expect(open.removed, isFalse);
    final done = StudentQuestion.fromMap('q', {'answer': 'Because.'});
    expect(done.isOpen, isFalse);
  });

  test('the notice for a new question has its own label', () {
    expect(NoticeKind.labelFor('student_question'), 'Student question');
  });
}
