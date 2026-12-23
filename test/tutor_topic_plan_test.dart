import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/core/utils/tutor_topic_plan.dart';
import 'package:school_app/data/models/subject.dart';
import 'package:school_app/data/models/tutor_assignment.dart';

TutorAssignment _a(String tutor, [List<String> topics = const []]) =>
    TutorAssignment(
      id: '${tutor}_x',
      tutorId: tutor,
      subjectId: 'x',
      assignedAt: DateTime(2026),
      topics: topics,
    );

Subject _s(String id, String name, int year, int semester,
        {ProgramType type = ProgramType.certificateNursing}) =>
    Subject(
      id: id,
      name: name,
      programType: type,
      year: year,
      semester: semester,
      createdAt: DateTime(2026),
    );

void main() {
  group('topics moved to a new tutor', () {
    test('the whole-subject holder keeps the rest', () {
      final moves = topicsLeftToWholeSubjectHolders(
        allTopics: ['a', 'b', 'c'],
        assignments: [_a('t1'), _a('t2', ['b'])],
        tutorId: 't2',
        picked: ['b'],
      );
      expect(moves, {'t1_x': ['a', 'c']});
    });

    test('nothing changes when none or all topics are picked', () {
      expect(
        topicsLeftToWholeSubjectHolders(
            allTopics: ['a'], assignments: [_a('t1')], tutorId: 't2', picked: []),
        isEmpty,
      );
      expect(
        topicsLeftToWholeSubjectHolders(
            allTopics: ['a', 'b'],
            assignments: [_a('t1')],
            tutorId: 't2',
            picked: ['a', 'b']),
        isEmpty,
      );
    });

    test('a tutor with chosen topics is not touched', () {
      expect(
        topicsLeftToWholeSubjectHolders(
          allTopics: ['a', 'b', 'c'],
          assignments: [_a('t1', ['a']), _a('t2')],
          tutorId: 't2',
          picked: ['b'],
        ),
        isEmpty,
      );
    });
  });

  group('the same subject one stage earlier', () {
    final all = [
      _s('1', 'Anatomy and Physiology 1', 1, 1),
      _s('2', 'Anatomy and Physiology 2', 1, 2),
      _s('3', 'Anatomy and Physiology I', 1, 1,
          type: ProgramType.certificateMidwifery),
      _s('4', 'Nursing Ethics', 1, 2),
    ];

    test('finds the earlier stage by name', () {
      expect(previousStageOf(all[1], all)?.id, '1');
    });

    test('a subject that does not repeat has none', () {
      expect(previousStageOf(all[3], all), isNull);
      expect(previousStageOf(all[0], all), isNull);
    });

    test('another programme is not matched', () {
      expect(previousStageOf(all[1], [all[1], all[2]]), isNull);
    });
  });
}
