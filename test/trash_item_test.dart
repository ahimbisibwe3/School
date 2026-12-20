import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/data/models/semester_end.dart';
import 'package:configsch_mobile_app/data/models/trash_item.dart';
import 'package:configsch_mobile_app/data/repositories/trash_repository.dart';

void main() {
  TrashItem item({
    String id = 't1',
    String kind = 'subject',
    String label = 'Anatomy',
    String path = 'subjects/s1',
    Map<String, dynamic> snapshot = const {'name': 'Anatomy'},
    DateTime? at,
  }) =>
      TrashItem.fromMap(id, {
        'kind': kind,
        'label': label,
        'originalPath': path,
        'snapshot': snapshot,
        'deletedBy': 'reg1',
        'deletedAt': Timestamp.fromDate(at ?? DateTime(2026, 12, 1)),
      })!;

  group('TrashKind', () {
    test('wire names and collections match the rules', () {
      expect(TrashKind.disciplineReport.wire, 'discipline_report');
      expect(TrashKind.disciplineReport.collection, 'discipline_reports');
      expect(TrashKind.subject.collection, 'subjects');
      expect(TrashKind.tutorAssignment.collection, 'tutor_assignments');
      expect(TrashKind.timetable.collection, 'timetables');
    });

    test('students are never a kind', () {
      expect(TrashKind.parse('student'), isNull);
      expect(TrashKind.values.map((k) => k.collection), isNot(contains('students')));
    });
  });

  group('TrashItem', () {
    test('reads an item and its original id', () {
      final i = item();
      expect(i.kind, TrashKind.subject);
      expect(i.originalId, 's1');
      expect(i.snapshot['name'], 'Anatomy');
    });

    test('an unknown kind or a missing path is skipped', () {
      expect(TrashItem.fromMap('x', {'kind': 'student', 'originalPath': 'students/a'}), isNull);
      expect(TrashItem.fromMap('x', {'kind': 'subject'}), isNull);
    });

    test('is newest first', () {
      final older = item(id: 'a', at: DateTime(2026, 11, 1));
      final newer = item(id: 'b', at: DateTime(2026, 12, 1));
      expect(TrashItem.sorted([older, newer]).map((i) => i.id), ['b', 'a']);
    });

    test('search finds by name, type and date', () {
      final i = item(label: 'Anatomy 1', at: DateTime(2026, 12, 5));
      expect(i.matches(''), isTrue);
      expect(i.matches('anat'), isTrue);
      expect(i.matches('SUBJECT'), isTrue);
      expect(i.matches('2026-12'), isTrue);
      expect(i.matches('2026-11'), isFalse);
      expect(i.matches('physiology'), isFalse);
    });
  });

  group('TrashRestore', () {
    const marker = 'SERVER_TIME';

    test('a report returns to the inbox undecided', () {
      final i = item(
        kind: 'discipline_report',
        path: 'discipline_reports/r1',
        snapshot: {
          'offence': 'Late',
          'state': 'ignored',
          'outcome': 'Noted',
          'decidedBy': 'reg1',
          'decidedAt': 'x',
        },
      );
      final data = TrashRestore.prepare(i, uid: 'reg1', serverTime: marker);
      expect(data['state'], 'pending');
      expect(data['outcome'], '');
      expect(data['decidedBy'], isNull);
      expect(data['decidedAt'], isNull);
      expect(data['offence'], 'Late');
    });

    test('a timetable is stamped as newly created', () {
      final i = item(
        kind: 'timetable',
        path: 'timetables/tt1',
        snapshot: {'title': 'Exams', 'createdBy': 'old', 'createdAt': 'old'},
      );
      final data = TrashRestore.prepare(i, uid: 'reg1', serverTime: marker);
      expect(data['createdBy'], 'reg1');
      expect(data['updatedBy'], 'reg1');
      expect(data['createdAt'], marker);
      expect(data['updatedAt'], marker);
      expect(data['title'], 'Exams');
    });

    test('other kinds come back exactly as they were', () {
      for (final k in ['subject', 'tutor_assignment']) {
        final i = item(kind: k, snapshot: {'name': 'N', 'extra': 1});
        expect(
          TrashRestore.prepare(i, uid: 'reg1', serverTime: marker),
          {'name': 'N', 'extra': 1},
        );
      }
    });

    test('the item keeps its own copy of the data', () {
      final i = item(snapshot: {'name': 'N'});
      TrashRestore.prepare(i, uid: 'reg1', serverTime: marker)['name'] = 'Changed';
      expect(i.snapshot['name'], 'N');
    });
  });

  test('a label falls back from name to title to the id', () {
    expect(TrashRepository.labelOf({'name': 'A'}, 'id'), 'A');
    expect(TrashRepository.labelOf({'title': 'T'}, 'id'), 'T');
    expect(TrashRepository.labelOf({'name': ' '}, 'id'), 'id');
    expect(TrashRepository.labelOf({}, 'id'), 'id');
  });

  group('SemesterEnd', () {
    test('formats and parses YYYY-MM-DD', () {
      expect(SemesterEnd.format(DateTime(2026, 3, 9)), '2026-03-09');
      expect(SemesterEnd.parse('2026-03-09'), DateTime(2026, 3, 9));
    });

    test('refuses text that is not a real date', () {
      expect(SemesterEnd.parse(null), isNull);
      expect(SemesterEnd.parse('9 March'), isNull);
      expect(SemesterEnd.parse('2026-02-31'), isNull);
      expect(SemesterEnd.parse('2026-13-01'), isNull);
    });

    test('counts days to the end, negative once passed', () {
      const end = SemesterEnd('2026-12-20');
      expect(end.daysLeft(DateTime(2026, 12, 17, 15)), 3);
      expect(end.daysLeft(DateTime(2026, 12, 20)), 0);
      expect(end.daysLeft(DateTime(2026, 12, 21)), -1);
      expect(const SemesterEnd(null).daysLeft(DateTime(2026, 12, 1)), isNull);
    });
  });
}
